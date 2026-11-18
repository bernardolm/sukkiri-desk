import AppKit
import SwiftUI

@MainActor
final class BarState: ObservableObject {
    @Published var selectedGroupID: String?
    @Published var position: BarPosition
    @Published private(set) var groups: [AppGroup]
    /// Medidas do trilho: mudam quando a barra cola ao lado do Dock, que impõe a espessura dele.
    @Published var metrics: BarMetrics
    /// Áreas visíveis do trilho e da faixa aberta (com o vão), nas coordenadas da janela, com origem no topo. Sem `@Published`: só o painel as lê, para saber se o mouse está sobre a barra.
    var railRect: CGRect?
    var stripRect: CGRect?

    init(position: BarPosition, groups: [AppGroup], metrics: BarMetrics) {
        self.position = position
        self.groups = groups
        self.metrics = metrics
    }

    /// Tira o app da barra (de qualquer grupo). Retorna false se ele não estava em nenhum.
    func remove(_ bundleIdentifier: String) -> Bool {
        guard let group = groups.firstIndex(where: { $0.apps.contains { $0.bundleIdentifier == bundleIdentifier } }) else { return false }
        groups[group].apps.removeAll { $0.bundleIdentifier == bundleIdentifier }
        if selectedGroupID == groups[group].id && groups[group].apps.isEmpty { selectedGroupID = nil }
        return true
    }

    /// Tira o app do grupo atual e o põe no fim do grupo de destino. Retorna false se nada mudou.
    func move(_ bundleIdentifier: String, to groupID: String) -> Bool {
        guard let source = groups.firstIndex(where: { $0.apps.contains { $0.bundleIdentifier == bundleIdentifier } }),
              let target = groups.firstIndex(where: { $0.id == groupID }),
              source != target,
              let index = groups[source].apps.firstIndex(where: { $0.bundleIdentifier == bundleIdentifier }) else { return false }
        let app = groups[source].apps.remove(at: index)
        groups[target].apps.append(app)
        return true
    }
}

/// Troca um app de grupo (bundle identifier, id do grupo de destino) ou o remove da barra, gravando no YAML. Sempre igual para o SwiftUI, porque as ações não mudam durante a vida da barra.
struct MoveAppAction: Equatable {
    var perform: @MainActor (String, String) -> Void = { _, _ in }
    var remove: @MainActor (String) -> Void = { _ in }
    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

extension EnvironmentValues {
    @Entry var moveApp = MoveAppAction()
    @Entry var barMetrics = BarMetrics(width: 40, gap: 0)
}

/// Medidas da barra derivadas da largura do trilho (`width` no YAML): o ícone do app ocupa o espaço que sobra dentro do trilho e do contorno do grupo, e o ícone do grupo tem cerca de metade do tamanho dele.
struct BarMetrics: Equatable {
    let railPadding: CGFloat = 4
    /// Folga do contorno do grupo na largura do trilho, que entra na conta do tamanho do ícone.
    let contourPadding: CGFloat = 2
    /// Folga do contorno do grupo nas pontas (antes do ícone do grupo e depois do último app), ao longo do trilho; não muda o tamanho dos ícones.
    let contourEndPadding: CGFloat = 6
    let appFrame: CGFloat
    /// Ícones da faixa do grupo aberto: 4 vezes o ícone do trilho.
    let stripAppFrame: CGFloat
    let groupFrame: CGFloat
    let groupFont: CGFloat
    /// Vão entre o trilho e a faixa (`gap` no YAML).
    let stripGap: CGFloat

    init(width: Double, gap: Double) {
        stripGap = CGFloat(gap)
        appFrame = CGFloat(width) - 2 * railPadding - 2 * contourPadding
        stripAppFrame = appFrame * 4
        groupFrame = (appFrame * 0.55).rounded()
        groupFont = (appFrame * 0.34).rounded()
    }
}

struct BarView: View {
    @ObservedObject var runningApplications: RunningApplications
    @ObservedObject var state: BarState
    let onMoveApp: @MainActor (_ bundleIdentifier: String, _ groupID: String) -> Void
    let onRemoveApp: @MainActor (_ bundleIdentifier: String) -> Void
    let onLayoutChange: @MainActor @Sendable () -> Void
    @State private var groupCenters: [String: CGFloat] = [:]
    @State private var railLength: CGFloat = 0
    @State private var stripLength: CGFloat = 0

    private var isVertical: Bool { state.position == .left || state.position == .right }
    private var metrics: BarMetrics { state.metrics }

    /// Lado da faixa que fica virado para o trilho.
    private var gapEdge: Edge.Set {
        switch state.position { case .left: .leading; case .right: .trailing; case .top: .top; case .bottom: .bottom }
    }

    private var edgeAlignment: Alignment {
        switch state.position { case .left: .leading; case .right: .trailing; case .top: .top; case .bottom: .bottom }
    }

    /// Canto da janela que fica parado quando o tamanho muda: o da borda da tela e o do início da barra (o topo, numa barra vertical; a esquerda, numa horizontal), de onde se mede `offset`.
    private var screenAnchor: Alignment {
        switch state.position { case .left: .topLeading; case .right: .topTrailing; case .top: .topLeading; case .bottom: .bottomLeading }
    }

    /// Só os apps do YAML aparecem; grupos sem apps ficam fora do trilho. Ordem: primeiro os grupos com algum app aberto, depois os outros; em cada parte, pelo nome em ordem alfabética.
    private var groups: [AppGroup] {
        state.groups.filter { !$0.apps.isEmpty }.sorted { a, b in
            let openA = a.apps.contains(where: runningApplications.isRunning), openB = b.apps.contains(where: runningApplications.isRunning)
            if openA != openB { return openA }
            return a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }

    var body: some View {
        // O vão entre o trilho e a faixa (`gap`) é feito pela própria faixa, com um fundo quase invisível: área totalmente transparente deixaria o mouse "sair" da barra no caminho do ícone do grupo até a faixa, e a faixa se fecharia.
        GlassEffectContainer(spacing: 0) {
            stack(spacing: 0, crossAlignment: .leading) {
                if state.position == .right || state.position == .bottom { strip }
                rail
                if state.position == .left || state.position == .top { strip }
            }
        }
        .fixedSize()
        // Presa ao canto da borda da tela: entre a mudança do conteúdo (faixa abrindo ou fechando) e o ajuste da janela, que vem logo depois, o trilho não sai do lugar.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: screenAnchor)
        .environmentObject(state)
        .environment(\.moveApp, MoveAppAction(perform: onMoveApp, remove: onRemoveApp))
        .environment(\.barMetrics, metrics)
        .onChange(of: runningApplications.bundleIdentifiers) { _, _ in requestLayout() }
        .onChange(of: state.selectedGroupID) { _, _ in requestLayout() }
        .onChange(of: state.position) { _, _ in requestLayout() }
        .onChange(of: state.metrics) { _, _ in requestLayout() }
        .onChange(of: state.groups.map(\.apps.count)) { _, _ in requestLayout() }
        .onChange(of: railLength) { _, _ in requestLayout() }
        .onChange(of: stripLength) { _, _ in requestLayout() }
    }

    /// Trilho com os ícones dos grupos e, abaixo de cada um, os apps abertos do grupo.
    private var rail: some View {
        // Alinhado à borda da tela: quando um ícone cresce, ele avança para dentro da tela e os outros não saem do lugar.
        stack(spacing: 10, crossAlignment: edgeAlignment, along: true) {
            ForEach(groups) { group in
                GroupRailView(group: group, isSelected: state.selectedGroupID == group.id, isVertical: isVertical, runningApplications: runningApplications) {
                    state.selectedGroupID = state.selectedGroupID == group.id ? nil : group.id
                } open: {
                    state.selectedGroupID = group.id
                } onCenterChange: { groupCenters[group.id] = $0 } onDrop: { onMoveApp($0, group.id) }
            }
        }
        .padding(metrics.railPadding)
        .background(WindowDragArea())
        .glassEffect(barGlass, in: .rect(cornerRadius: 14))
        .coordinateSpace(.named("rail"))
        .onGeometryChange(for: CGFloat.self) { [isVertical] in isVertical ? $0.size.height : $0.size.width } action: { railLength = $0 }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { state.railRect = $0 }
    }

    /// Faixa perpendicular ao trilho com os apps ainda fechados do grupo selecionado.
    @ViewBuilder private var strip: some View {
        if let group = groups.first(where: { $0.id == state.selectedGroupID }) {
            ClosedAppsView(group: group, isVertical: !isVertical, runningApplications: runningApplications)
                .padding(metrics.railPadding)
                .background(WindowDragArea())
                .glassEffect(barGlass, in: .rect(cornerRadius: 14))
                .onGeometryChange(for: CGFloat.self) { [isVertical] in isVertical ? $0.size.height : $0.size.width } action: { stripLength = $0 }
                .padding(gapEdge, metrics.stripGap)
                .background(Color.black.opacity(metrics.stripGap > 0 ? 0.01 : 0))
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { state.stripRect = $0 }
                .onDisappear { state.stripRect = nil }
                .padding(isVertical ? .top : .leading, stripOffset(for: group))
        }
    }

    private func stripOffset(for group: AppGroup) -> CGFloat {
        let center = groupCenters[group.id] ?? 0
        return max(0, min(center - stripLength / 2, railLength - stripLength))
    }

    /// Empilha na direção do trilho (along) ou na direção perpendicular a ele.
    @ViewBuilder private func stack<Content: View>(spacing: CGFloat, crossAlignment: Alignment, along: Bool = false, @ViewBuilder content: () -> Content) -> some View {
        if isVertical == along {
            VStack(alignment: crossAlignment.horizontal, spacing: spacing, content: content)
        } else {
            HStack(alignment: crossAlignment == .bottom ? .bottom : crossAlignment == .center ? .center : .top, spacing: spacing, content: content)
        }
    }

    private func requestLayout() {
        let action = onLayoutChange
        Task { @MainActor in action() }
    }
}

private struct GroupRailView: View {
    let group: AppGroup
    let isSelected: Bool
    let isVertical: Bool
    @ObservedObject var runningApplications: RunningApplications
    let select: () -> Void
    let open: () -> Void
    let onCenterChange: (CGFloat) -> Void
    let onDrop: (String) -> Void
    @State private var isDropTarget = false
    @Environment(\.barMetrics) private var metrics
    @EnvironmentObject private var state: BarState

    var body: some View {
        // Alinhado à borda da tela, para o ícone que cresce avançar só para dentro da tela.
        let layout = switch state.position {
        case .left: AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
        case .right: AnyLayout(VStackLayout(alignment: .trailing, spacing: 2))
        case .top: AnyLayout(HStackLayout(alignment: .top, spacing: 2))
        case .bottom: AnyLayout(HStackLayout(alignment: .bottom, spacing: 2))
        }
        let running = group.apps.filter(runningApplications.isRunning)
        let hasContour = !running.isEmpty || isDropTarget
        layout {
            Button(action: select) {
                Image(systemName: symbol)
                    // Cerca de metade do ícone do app, para o destaque ficar nos apps.
                    .font(.system(size: metrics.groupFont, weight: .medium))
                    .frame(width: metrics.groupFrame, height: metrics.groupFrame)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .background(isSelected ? Color.accentColor.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 5))
            .onGeometryChange(for: CGFloat.self) { proxy in
                let frame = proxy.frame(in: .named("rail"))
                return isVertical ? frame.midY : frame.midX
            } action: { onCenterChange($0) }
            // Centralizado na coluna dos ícones de app.
            .frame(width: isVertical ? metrics.appFrame : nil, height: isVertical ? nil : metrics.appFrame)

            ForEach(running) { app in
                AppIconButton(app: app, inStrip: false, runningApplications: runningApplications)
            }
        }
        // Fundo comum ao ícone do grupo e aos seus apps abertos, para deixar claro a qual grupo cada app pertence.
        .padding(isVertical ? .horizontal : .vertical, hasContour ? metrics.contourPadding : 0)
        .padding(isVertical ? .vertical : .horizontal, hasContour ? metrics.contourEndPadding : 0)
        .background {
            if isDropTarget {
                RoundedRectangle(cornerRadius: 10).fill(Color.accentColor.opacity(0.25)).allowsHitTesting(false)
            } else if hasContour {
                // Tom leve da cor do grupo sobre o fundo neutro, para diferenciar os grupos na barra.
                GroupTint(color: group.color, cornerRadius: 10)
            }
        }
        // Passar o mouse em qualquer lugar do contorno do grupo (ícone do grupo ou apps abertos) abre a faixa dele, sem atraso.
        .background(HoverTracker(text: "", inStrip: false) { hovering in
            if hovering { open() }
        })
        // Soltar o ícone de um app sobre o grupo (ícone ou contorno) troca o app de grupo.
        .dropDestination(for: String.self) { items, _ in
            guard let bundleIdentifier = items.first, !group.apps.contains(where: { $0.bundleIdentifier == bundleIdentifier }) else { return false }
            onDrop(bundleIdentifier)
            return true
        } isTargeted: { isDropTarget = $0 }
    }

    private var symbol: String { group.symbol }
}

extension AppGroup {
    /// O SF Symbol do YAML, ou um genérico se o nome não existir.
    var symbol: String { NSImage(systemSymbolName: icon, accessibilityDescription: nil) == nil ? "square.grid.2x2" : icon }
}

extension GroupColor {
    var swiftUIColor: Color {
        switch self {
        case .blue: .blue; case .orange: .orange; case .green: .green; case .purple: .purple
        case .pink: .pink; case .teal: .teal; case .yellow: .yellow; case .indigo: .indigo
        case .mint: .mint; case .brown: .brown; case .red: .red; case .cyan: .cyan
        }
    }
}

/// Vidro do trilho e da faixa: a variante `.clear` sozinha some sobre o fundo, e a `.regular` fica quase opaca; um tom leve da cor de fundo de janela dá corpo ao vidro sem tirar a transparência.
private let barGlass = Glass.clear.tint(Color(nsColor: .windowBackgroundColor).opacity(0.3))

/// Fundo do contorno do grupo: tom leve da cor do grupo sobre o fundo neutro, para diferenciar os grupos.
private struct GroupTint: View {
    let color: GroupColor
    let cornerRadius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius).fill(.quaternary)
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).fill(color.swiftUIColor.opacity(0.22)))
            .allowsHitTesting(false)
    }
}

/// Faixa do grupo aberto: os apps abertos primeiro, agrupados sobre a cor do grupo, e depois os fechados.
private struct ClosedAppsView: View {
    let group: AppGroup
    let isVertical: Bool
    @ObservedObject var runningApplications: RunningApplications
    @Environment(\.barMetrics) private var metrics

    var body: some View {
        let running = group.apps.filter(runningApplications.isRunning)
        let closed = group.apps.filter { !runningApplications.isRunning($0) }
        let layout = isVertical ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        // O nome do grupo fica no topo da faixa, em vez de um rótulo flutuante, que cairia em cima dela.
        VStack(alignment: .leading, spacing: 6) {
            Label(group.name, systemImage: group.symbol)
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6)
                .padding(.top, 2)
            apps(running: running, closed: closed, layout: layout)
        }
    }

    @ViewBuilder private func apps(running: [DeskApp], closed: [DeskApp], layout: AnyLayout) -> some View {
        layout {
            if !running.isEmpty {
                layout {
                    ForEach(running) { app in
                        AppIconButton(app: app, inStrip: true, runningApplications: runningApplications)
                    }
                }
                .padding(4)
                .background(GroupTint(color: group.color, cornerRadius: 16))
            }
            ForEach(closed) { app in
                AppIconButton(app: app, inStrip: true, runningApplications: runningApplications)
            }
        }
    }
}

private struct AppIconButton: View {
    let app: DeskApp
    let inStrip: Bool
    @ObservedObject var runningApplications: RunningApplications
    @EnvironmentObject private var state: BarState
    @Environment(\.moveApp) private var moveApp
    @Environment(\.barMetrics) private var metrics
    @State private var isHovered = false

    private var side: CGFloat { inStrip ? metrics.stripAppFrame : metrics.appFrame }

    /// Todos os grupos do YAML, inclusive os vazios que não aparecem no trilho, menos o grupo atual do app.
    private var otherGroups: [AppGroup] {
        state.groups.filter { group in !group.apps.contains { $0.bundleIdentifier == app.bundleIdentifier } }
    }

    var body: some View {
        let bundleIdentifier = app.bundleIdentifier
        let move = moveApp
        let icon = runningApplications.icon(for: app)
        let control = AppIconControl(
            image: icon,
            bundleIdentifier: bundleIdentifier,
            isEnabled: NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) != nil,
            moveTargets: otherGroups.map { ($0.id, $0.name, $0.icon) },
            open: { [runningApplications, app] in runningApplications.openOrActivate(app) },
            move: { move.perform(bundleIdentifier, $0) },
            remove: { move.remove(bundleIdentifier) },
            quitTitle: "Encerrar \(app.name)",
            quit: runningApplications.isRunning(app) ? { [runningApplications, app] in runningApplications.quit(app) } : nil
        )
        .frame(width: side, height: side)

        if inStrip {
            // Na faixa do grupo, o nome fica escrito logo abaixo do ícone (então não há rótulo flutuante), e só o ícone sob o mouse ganha um fundo branco, sem animação.
            VStack(spacing: 2) {
                control
                    .background {
                        if isHovered {
                            RoundedRectangle(cornerRadius: side * 0.22).fill(.white.opacity(0.45)).allowsHitTesting(false)
                        }
                    }
                    .background(HoverTracker(text: "", inStrip: true) { isHovered = $0 })
                // Ponto de app aberto, como no Dock; nos fechados o espaço fica reservado, para os nomes ficarem alinhados.
                Circle()
                    .fill(.primary)
                    .frame(width: 5, height: 5)
                    .opacity(runningApplications.isRunning(app) ? 0.8 : 0)
                Text(app.name)
                    .font(.system(size: 12))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(width: side, height: 32, alignment: .top)
            }
            .padding(.bottom, 4)
        } else {
            // No trilho, sem rótulo ao passar o mouse: passar o mouse no contorno do grupo já abre a faixa, que mostra os nomes.
            control
        }
    }
}

// MARK: - Ícone de app em AppKit

/// O ícone do app é uma view do AppKit porque o painel nunca fica ativo: ela aceita o primeiro clique, inicia o arraste de troca de grupo e mostra o menu do botão direito sem depender do foco da janela, o que os gestos do SwiftUI não fazem nesse painel.
private struct AppIconControl: NSViewRepresentable {
    let image: NSImage
    let bundleIdentifier: String
    let isEnabled: Bool
    let moveTargets: [(id: String, name: String, icon: String)]
    let open: () -> Void
    let move: (String) -> Void
    let remove: () -> Void
    let quitTitle: String
    /// Só existe quando o app está aberto.
    let quit: (() -> Void)?

    func makeNSView(context: Context) -> AppIconView { AppIconView() }

    func updateNSView(_ view: AppIconView, context: Context) {
        view.image = image
        view.bundleIdentifier = bundleIdentifier
        view.isEnabled = isEnabled
        view.moveTargets = moveTargets
        view.open = open
        view.move = move
        view.remove = remove
        view.quitTitle = quitTitle
        view.quit = quit
        view.needsDisplay = true
    }
}

private final class AppIconView: NSView, NSDraggingSource {
    var image = NSImage()
    var bundleIdentifier = ""
    var isEnabled = true
    var moveTargets: [(id: String, name: String, icon: String)] = []
    var open: () -> Void = {}
    var move: (String) -> Void = { _ in }
    var remove: () -> Void = {}
    var quitTitle = ""
    var quit: (() -> Void)?
    private var mouseDownEvent: NSEvent?
    private var isPressed = false

    /// O desenho do ícone ocupa 85% da área, deixando um respiro em volta.
    private var iconRect: NSRect {
        let side = min(bounds.width, bounds.height) * 0.85
        return NSRect(x: (bounds.width - side) / 2, y: (bounds.height - side) / 2, width: side, height: side)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        image.draw(in: iconRect, from: .zero, operation: .sourceOver, fraction: !isEnabled ? 0.35 : isPressed ? 0.6 : 1)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownEvent = event
        isPressed = true
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard let down = mouseDownEvent else { return }
        let start = down.locationInWindow, current = event.locationInWindow
        guard hypot(current.x - start.x, current.y - start.y) > 4 else { return }
        mouseDownEvent = nil
        isPressed = false
        needsDisplay = true
        HoverLabel.shared.hide()
        let item = NSDraggingItem(pasteboardWriter: bundleIdentifier as NSString)
        item.setDraggingFrame(iconRect, contents: image)
        beginDraggingSession(with: [item], event: down, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        defer { mouseDownEvent = nil; isPressed = false; needsDisplay = true }
        guard mouseDownEvent != nil, isEnabled, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        open()
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        HoverLabel.shared.hide()
        let submenu = NSMenu()
        for target in moveTargets {
            let item = NSMenuItem(title: target.name, action: #selector(moveToGroup(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = target.id
            item.image = NSImage(systemSymbolName: target.icon, accessibilityDescription: nil)
            submenu.addItem(item)
        }
        let menu = NSMenu()
        let parent = NSMenuItem(title: "Mover para", action: nil, keyEquivalent: "")
        parent.submenu = submenu
        menu.addItem(parent)
        menu.addItem(.separator())
        let removeItem = NSMenuItem(title: "Remover da barra", action: #selector(removeFromBar), keyEquivalent: "")
        removeItem.target = self
        menu.addItem(removeItem)
        if quit != nil {
            menu.addItem(.separator())
            let quitItem = NSMenuItem(title: quitTitle, action: #selector(quitApp), keyEquivalent: "")
            quitItem.target = self
            menu.addItem(quitItem)
        }
        return menu
    }

    @objc private func removeFromBar() { remove() }

    @objc private func quitApp() { quit?() }

    @objc private func moveToGroup(_ sender: NSMenuItem) {
        if let groupID = sender.representedObject as? String { move(groupID) }
    }
}

/// Fundo do trilho e da faixa: arrastar por ele move a barra, mesmo com o painel inativo.
private struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> WindowDragView { WindowDragView() }
    func updateNSView(_ view: WindowDragView, context: Context) {}
}

private final class WindowDragView: NSView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }

    /// Botão direito no fundo da barra: menu com a opção de encerrar o app.
    override func menu(for event: NSEvent) -> NSMenu? {
        HoverLabel.shared.hide()
        let menu = NSMenu()
        let quit = NSMenuItem(title: "Encerrar SukkiriDesk", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        return menu
    }
}

// MARK: - Rótulo ao passar o mouse

/// O tooltip padrão (`.help`) não aparece enquanto outro app está ativo, e a barra nunca fica ativa. Por isso o rótulo é uma janela própria, acionada por uma área de rastreamento que funciona sempre.
@MainActor
final class HoverLabel {
    static let shared = HoverLabel()
    var position: BarPosition = .left
    private let panel: NSPanel
    private let host = NSHostingView(rootView: HoverLabelView(text: ""))

    private init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
        panel.contentView = host
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    /// Itens do trilho ganham o rótulo do lado oposto à borda; itens da faixa, acima (faixa horizontal) ou à direita (faixa vertical).
    func show(_ text: String, for anchor: NSRect, inStrip: Bool) {
        host.rootView = HoverLabelView(text: text)
        let size = host.fittingSize
        let gap: CGFloat = 6
        let side: BarPosition = if inStrip {
            position == .left || position == .right ? .top : .right
        } else {
            switch position { case .left: .right; case .right: .left; case .top: .bottom; case .bottom: .top }
        }
        let origin: NSPoint = switch side {
        case .right: .init(x: anchor.maxX + gap, y: anchor.midY - size.height / 2)
        case .left: .init(x: anchor.minX - gap - size.width, y: anchor.midY - size.height / 2)
        case .top: .init(x: anchor.midX - size.width / 2, y: anchor.maxY + gap)
        case .bottom: .init(x: anchor.midX - size.width / 2, y: anchor.minY - gap - size.height)
        }
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
    }

    func hide() { panel.orderOut(nil) }
}

private struct HoverLabelView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.callout)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .glassEffect(.regular, in: .capsule)
            .fixedSize()
    }
}

private struct HoverTracker: NSViewRepresentable {
    let text: String
    let inStrip: Bool
    var onHover: (Bool) -> Void = { _ in }

    func makeNSView(context: Context) -> TrackingView { TrackingView() }

    func updateNSView(_ view: TrackingView, context: Context) {
        view.text = text
        view.inStrip = inStrip
        view.onHover = onHover
    }

    static func dismantleNSView(_ view: TrackingView, coordinator: ()) {
        if view.isHovered { HoverLabel.shared.hide() }
    }
}

private final class TrackingView: NSView {
    var text = ""
    var inStrip = false
    var onHover: (Bool) -> Void = { _ in }
    private(set) var isHovered = false

    /// Não intercepta cliques: só observa a entrada e a saída do mouse.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        if !text.isEmpty { showLabel() }
        onHover(true)
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        if !text.isEmpty { HoverLabel.shared.hide() }
        onHover(false)
    }

    /// Quando o ícone cresce, o rótulo acompanha a nova borda dele.
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        if isHovered && !text.isEmpty { showLabel() }
    }

    private func showLabel() {
        guard let window else { return }
        HoverLabel.shared.show(text, for: window.convertToScreen(convert(bounds, to: nil)), inStrip: inStrip)
    }
}
