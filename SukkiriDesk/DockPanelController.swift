import AppKit
import SwiftUI

@MainActor
final class DockPanelController {
    private let panel: NSPanel
    private let behavior: BarBehavior
    private let configurationURL: URL
    private let state: BarState
    private var placement: BarPlacement
    private var isShown = false
    private var isAdjustingFrame = false
    private var hideTask: Task<Void, Never>?
    private var saveTask: Task<Void, Never>?
    private var monitors: [Any] = []
    private var moveObserver: NSObjectProtocol?
    private var screenObserver: NSObjectProtocol?
    private var workspaceObservers: [NSObjectProtocol] = []
    private var menuObservers: [NSObjectProtocol] = []
    private var exitWatcher: MouseExitWatcher?
    private var isMenuOpen = false
    private let runningApplications: RunningApplications
    private let configuredWidth: Double
    private let gap: Double

    /// Duração curta: a animação só orienta o olhar.
    private static let animationDuration = 0.12
    private static let slideDistance: CGFloat = 12
    /// Até essa distância da borda em que está, a barra solta continua nela, sem trocar de borda.
    private static let edgeStickiness: CGFloat = 24
    /// Folgas da placa de vidro do Dock dentro da faixa que ele tira da área útil, medidas no macOS 27: 5 pontos até a borda da tela e 1 até as janelas.
    private static let dockOuterGap: CGFloat = 5
    private static let dockInnerGap: CGFloat = 1

    init(configuration: DeskConfiguration, configurationURL: URL, runningApplications: RunningApplications) {
        behavior = configuration.behavior
        placement = configuration.placement
        self.configurationURL = configurationURL
        self.runningApplications = runningApplications
        configuredWidth = configuration.width
        gap = configuration.gap
        state = BarState(position: configuration.placement.position, groups: configuration.groups, metrics: BarMetrics(width: configuration.width, gap: configuration.gap))
        panel = NSPanel(
            contentRect: .zero,
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        let host = NSHostingView(rootView: BarView(
            runningApplications: runningApplications,
            state: state,
            onMoveApp: { [weak self] in self?.moveApp($0, to: $1) },
            onRemoveApp: { [weak self] in self?.removeApp($0) }
        ) { [weak self] in self?.updateFrame() })
        // Só o tamanho ideal, sem os limites mínimo e máximo: com eles, o próprio AppKit redimensionava a janela a cada mudança do conteúdo, mantendo o canto inferior esquerdo, e a barra colada à direita era empurrada para fora da tela até `updateFrame` corrigir, sacudindo. Agora só `updateFrame` mexe na janela.
        host.sizingOptions = [.intrinsicContentSize]
        panel.contentView = host
        panel.isFloatingPanel = behavior != .normal
        panel.level = behavior == .normal ? .normal : .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        // Sem sombra de janela: ela desenhava um contorno em volta do painel inteiro; o Liquid Glass já dá a profundidade.
        panel.hasShadow = false
        panel.isMovableByWindowBackground = true
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        moveObserver = NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.panelDidMove() }
        }
        // O Dock muda de tamanho ou de lado: a área útil muda junto, e a barra colada ao lado dele acompanha.
        screenObserver = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateMetrics()
                self?.updateFrame()
            }
        }

        HoverLabel.shared.position = placement.position
        updateMetrics()
        startClosingStripOnFocusLoss()
        startClosingStripOnMouseExit()
        updateFrame()
        startMonitoringMouse()
        if behavior != .autohide {
            isShown = true
            panel.orderFrontRegardless()
        }
    }

    /// Desmonta a barra antes de ela ser recriada pelo recarregamento da configuração.
    func close() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors.removeAll()
        [moveObserver, screenObserver].compactMap { $0 }.forEach(NotificationCenter.default.removeObserver)
        menuObservers.forEach(NotificationCenter.default.removeObserver)
        workspaceObservers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        hideTask?.cancel()
        saveTask?.cancel()
        HoverLabel.shared.hide()
        panel.orderOut(nil)
        panel.close()
    }

    // MARK: - Posição

    private var screen: NSScreen? { NSScreen.screens.first }

    /// Área em que a barra encosta: a tela inteira menos o menu. Do lado do Dock, a barra fica colada na borda da tela, ao lado dele, e não acima dele.
    private var edgeArea: NSRect {
        guard let screen else { return .zero }
        let frame = screen.frame
        return NSRect(x: frame.minX, y: frame.minY, width: frame.width, height: screen.visibleFrame.maxY - frame.minY)
    }

    /// Espessura do Dock na borda da barra; 0 se o Dock não está nela ou se esconde sozinho. No topo fica o menu, nunca o Dock.
    private var dockThickness: CGFloat {
        guard let screen else { return 0 }
        let frame = screen.frame, visible = screen.visibleFrame
        return switch placement.position {
        case .left: visible.minX - frame.minX
        case .right: frame.maxX - visible.maxX
        case .bottom: visible.minY - frame.minY
        case .top: 0
        }
    }

    /// Com margem 0 na borda em que está o Dock, a barra fica ao lado dele.
    private var isBesideDock: Bool { placement.margin == 0 && dockThickness > 0 }

    /// Ao lado do Dock, a barra tem a espessura da placa dele e se alinha a ela, para não cobrir as janelas que ocupam a área útil inteira; fora disso, vale `width` do YAML.
    private func updateMetrics() {
        let width = isBesideDock ? max(24, Double(dockThickness - Self.dockOuterGap - Self.dockInnerGap)) : configuredWidth
        let metrics = BarMetrics(width: width, gap: gap)
        if state.metrics != metrics { state.metrics = metrics }
    }

    private func updateFrame() {
        guard let content = panel.contentView else { return }
        let frame = targetFrame(for: content.fittingSize)
        setFrame(isShown ? frame : hiddenFrame(for: frame))
    }

    private func setFrame(_ frame: NSRect, animated: Bool = false) {
        isAdjustingFrame = true
        if animated { panel.animator().setFrame(frame, display: true) } else { panel.setFrame(frame, display: true) }
        isAdjustingFrame = false
    }

    private func targetFrame(for size: NSSize) -> NSRect {
        let area = edgeArea
        let margin = isBesideDock ? Self.dockOuterGap : placement.margin
        func along(_ length: CGFloat, in total: CGFloat) -> CGFloat {
            let start = placement.offset ?? (total - length) / 2
            return min(max(0, start), max(0, total - length))
        }
        let origin: NSPoint = switch placement.position {
        case .left: .init(x: area.minX + margin, y: area.maxY - along(size.height, in: area.height) - size.height)
        case .right: .init(x: area.maxX - size.width - margin, y: area.maxY - along(size.height, in: area.height) - size.height)
        case .top: .init(x: area.minX + along(size.width, in: area.width), y: area.maxY - size.height - margin)
        case .bottom: .init(x: area.minX + along(size.width, in: area.width), y: area.minY + margin)
        }
        return NSRect(origin: origin, size: size)
    }

    private func hiddenFrame(for frame: NSRect) -> NSRect {
        let distance = Self.slideDistance
        return switch placement.position {
        case .left: frame.offsetBy(dx: -distance, dy: 0)
        case .right: frame.offsetBy(dx: distance, dy: 0)
        case .top: frame.offsetBy(dx: 0, dy: distance)
        case .bottom: frame.offsetBy(dx: 0, dy: -distance)
        }
    }

    // MARK: - Arrastar e salvar

    private func panelDidMove() {
        guard !isAdjustingFrame, NSEvent.pressedMouseButtons & 1 != 0 else { return }
        HoverLabel.shared.hide()
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            while NSEvent.pressedMouseButtons & 1 != 0 {
                try? await Task.sleep(for: .milliseconds(50))
            }
            guard !Task.isCancelled else { return }
            self?.finishDrag()
        }
    }

    /// Ao soltar, a barra continua na borda em que estava se ainda estiver encostada nela; assim dá para levá-la a um canto sem que ela vire. Senão, encosta na borda para onde o mouse foi empurrado ou, sem isso, na borda mais próxima da janela. Por fim, grava a posição no YAML.
    /// O sistema não deixa a janela passar do menu nem do Dock: uma barra vertical arrastada para cima ou para baixo para rente à área útil e empata com a borda lateral em que já estava. Por isso o mouse, que passa desses limites, vale antes da janela.
    /// Pelo mesmo limite, a barra arrastada até o Dock para acima dele; solta ali, ela desce e fica colada na borda da tela, ao lado do Dock (margem 0). Fora disso, a margem é medida da borda da tela.
    private func finishDrag() {
        guard let area = screen?.visibleFrame else { return }
        let frame = panel.frame
        let mouse = NSEvent.mouseLocation
        let distances: [(BarPosition, CGFloat)] = [
            (.left, frame.minX - area.minX),
            (.right, area.maxX - frame.maxX),
            (.top, area.maxY - frame.maxY),
            (.bottom, frame.minY - area.minY),
        ]
        // Quanto o mouse passou de cada borda da área útil; 1 ponto de folga porque, na borda da tela, o mouse para a menos de 1 ponto dela.
        let overshoots: [(BarPosition, CGFloat)] = [
            (.left, area.minX - mouse.x),
            (.right, mouse.x - area.maxX),
            (.top, mouse.y - area.maxY),
            (.bottom, area.minY - mouse.y),
        ]
        let pushed = overshoots.filter { $0.1 >= -1 }.max { $0.1 < $1.1 }?.0
        let stays = distances.first { $0.0 == placement.position }!.1 <= Self.edgeStickiness
        let position = stays ? placement.position : pushed ?? distances.min { $0.1 < $1.1 }!.0
        let edges = edgeArea
        let edgeDistance: CGFloat = switch position {
        case .left: frame.minX - edges.minX
        case .right: edges.maxX - frame.maxX
        case .top: edges.maxY - frame.maxY
        case .bottom: frame.minY - edges.minY
        }
        let margin = distances.first { $0.0 == position }!.1 <= 1 ? 0 : edgeDistance
        let offset = position == .left || position == .right ? edges.maxY - frame.maxY : frame.minX - edges.minX
        placement = BarPlacement(position: position, margin: max(0, margin), offset: max(0, offset))
        state.position = position
        HoverLabel.shared.position = position
        state.selectedGroupID = nil
        updateMetrics()
        updateFrame()
        do { try ConfigurationLoader.save(placement, to: configurationURL) }
        catch { NSLog("Não foi possível salvar a posição: %@", error.localizedDescription) }
    }

    // MARK: - Trocar app de grupo

    private func moveApp(_ bundleIdentifier: String, to groupID: String) {
        guard state.move(bundleIdentifier, to: groupID) else { return }
        HoverLabel.shared.hide()
        do { try ConfigurationLoader.moveApp(bundleIdentifier, toGroup: groupID, in: configurationURL) }
        catch { NSLog("Não foi possível gravar a troca de grupo: %@", error.localizedDescription) }
    }

    private func removeApp(_ bundleIdentifier: String) {
        guard state.remove(bundleIdentifier) else { return }
        HoverLabel.shared.hide()
        do { try ConfigurationLoader.removeApp(bundleIdentifier, in: configurationURL) }
        catch { NSLog("Não foi possível gravar a remoção do app: %@", error.localizedDescription) }
    }

    // MARK: - Fechar a faixa ao perder o foco

    /// Fecha a faixa do grupo aberto. Chamado também pelos atalhos globais (potenciômetro e botões do dispositivo).
    func closeStrip() {
        state.selectedGroupID = nil
    }

    /// Fecha a faixa em qualquer perda de foco da barra: clique fora dela, outro app ativado sem ser pela barra (Cmd+Tab, Dock, clique numa janela, atalhos globais), troca de Space, tela desligada ou sessão bloqueada. Abrir apps pela própria faixa, com o mouse ainda sobre ela, não a fecha, para dar para abrir vários apps do grupo em sequência.
    private func startClosingStripOnFocusLoss() {
        if let monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.closeStripIfOutside(NSEvent.mouseLocation) }
        }) { monitors.append(monitor) }
        let center = NSWorkspace.shared.notificationCenter
        workspaceObservers.append(center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            let identifier = (notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
            MainActor.assumeIsolated { self?.applicationDidActivate(identifier) }
        })
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.screensDidSleepNotification, NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.willSleepNotification] {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.closeStrip() }
            })
        }
    }

    /// O mouse está sobre o trilho ou sobre a faixa aberta. O painel é maior que eles: em volta da faixa sobra área transparente, que não conta como "dentro".
    private func isOverBar(_ location: NSPoint) -> Bool {
        let frame = panel.frame
        let rects = [state.railRect, state.stripRect].compactMap { $0 }
        guard !rects.isEmpty else { return frame.contains(location) }
        return rects.contains { rect in
            NSRect(x: frame.minX + rect.minX, y: frame.maxY - rect.maxY, width: rect.width, height: rect.height).contains(location)
        }
    }

    /// Fecha a faixa assim que o mouse sai da barra (trilho e faixa), sem atraso. Não fecha com o botão pressionado (arrastando a barra ou um app) nem com um menu aberto, que o mouse precisa alcançar.
    private func startClosingStripOnMouseExit() {
        guard let content = panel.contentView else { return }
        let watcher = MouseExitWatcher { [weak self] in self?.mouseLeftBar() }
        content.addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: watcher))
        exitWatcher = watcher
        let center = NotificationCenter.default
        menuObservers.append(center.addObserver(forName: NSMenu.didBeginTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.isMenuOpen = true }
        })
        menuObservers.append(center.addObserver(forName: NSMenu.didEndTrackingNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.isMenuOpen = false
                if !self.panel.frame.contains(NSEvent.mouseLocation) { self.mouseLeftBar() }
            }
        })
    }

    private func mouseLeftBar() {
        guard !isMenuOpen, NSEvent.pressedMouseButtons & 1 == 0 else { return }
        state.selectedGroupID = nil
    }

    private func closeStripIfOutside(_ location: NSPoint) {
        guard state.selectedGroupID != nil, !isOverBar(location) else { return }
        state.selectedGroupID = nil
    }

    private func applicationDidActivate(_ bundleIdentifier: String?) {
        guard state.selectedGroupID != nil else { return }
        if let request = runningApplications.lastRequest, request.bundleIdentifier == bundleIdentifier, Date().timeIntervalSince(request.date) < 5, isOverBar(NSEvent.mouseLocation) { return }
        state.selectedGroupID = nil
    }

    // MARK: - Movimento do mouse

    /// Acompanha o mouse em qualquer comportamento da barra: fecha a faixa quando ele não está sobre o trilho nem sobre a faixa (a saída da área de rastreamento às vezes não chega, ou chega com o botão pressionado) e, na ocultação automática, mostra e esconde a barra.
    private func startMonitoringMouse() {
        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged, .leftMouseUp]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: events, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.mouseMoved() }
        }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: events, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.mouseMoved() }
            return event
        }) { monitors.append(local) }
    }

    private func mouseMoved() {
        let location = NSEvent.mouseLocation
        if state.selectedGroupID != nil && !isOverBar(location) { mouseLeftBar() }
        guard behavior == .autohide else { return }
        if isShown {
            // Com o botão pressionado (arrastando a barra ou um app), a barra não se esconde.
            if panel.frame.insetBy(dx: -Self.slideDistance, dy: -Self.slideDistance).contains(location) || NSEvent.pressedMouseButtons & 1 != 0 {
                hideTask?.cancel()
                hideTask = nil
            } else if hideTask == nil {
                hideTask = Task { [weak self] in
                    try? await Task.sleep(for: .milliseconds(350))
                    guard !Task.isCancelled else { return }
                    self?.hideTask = nil
                    self?.hide()
                }
            }
        } else if touchesEdge(location) {
            show()
        }
    }

    private func touchesEdge(_ location: NSPoint) -> Bool {
        guard let frame = screen?.frame, frame.insetBy(dx: -1, dy: -1).contains(location) else { return false }
        return switch placement.position {
        case .left: location.x <= frame.minX + 1
        case .right: location.x >= frame.maxX - 1
        case .top: location.y >= frame.maxY - 1
        case .bottom: location.y <= frame.minY + 1
        }
    }

    private func show() {
        guard !isShown, let content = panel.contentView else { return }
        isShown = true
        let frame = targetFrame(for: content.fittingSize)
        setFrame(hiddenFrame(for: frame))
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.animationDuration
            setFrame(frame, animated: true)
            panel.animator().alphaValue = 1
        }
    }

    private func hide() {
        guard isShown else { return }
        isShown = false
        HoverLabel.shared.hide()
        state.selectedGroupID = nil
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.animationDuration
            setFrame(hiddenFrame(for: panel.frame), animated: true)
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.isShown else { return }
                self.panel.orderOut(nil)
            }
        }
    }
}

/// Recebe a saída do mouse da área de rastreamento da barra.
private final class MouseExitWatcher: NSResponder {
    private let onExit: () -> Void

    init(onExit: @escaping () -> Void) {
        self.onExit = onExit
        super.init()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) não é usado") }

    override func mouseExited(with event: NSEvent) { onExit() }
}
