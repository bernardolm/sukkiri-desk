import AppKit

@MainActor
final class RunningApplications: ObservableObject {
    /// Todos os processos com bundle identifier, inclusive apps de barra de menu.
    @Published private(set) var bundleIdentifiers = Set<String>()
    /// Último app aberto ou ativado pela barra, para distinguir essa ativação de uma troca de foco feita fora dela.
    private(set) var lastRequest: (bundleIdentifier: String, date: Date)?
    private var observers: [NSObjectProtocol] = []

    init() {
        refresh()
        let center = NSWorkspace.shared.notificationCenter
        for notification in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            observers.append(center.addObserver(forName: notification, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in self?.refresh() }
            })
        }
    }

    func isRunning(_ app: DeskApp) -> Bool { bundleIdentifiers.contains(app.bundleIdentifier) }

    func icon(for app: DeskApp) -> NSImage {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) else {
            return NSImage(systemSymbolName: "app.dashed", accessibilityDescription: app.name) ?? NSImage()
        }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    /// Clique no ícone: abre o app fechado; traz para frente o app aberto (restaurando as janelas se todas estiverem minimizadas); minimiza as janelas do app que já está na frente.
    func openOrActivate(_ app: DeskApp) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) else { return }
        if let running = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleIdentifier).first {
            let isFrontmost = NSWorkspace.shared.frontmostApplication?.processIdentifier == running.processIdentifier
            guard WindowControl.isTrusted else {
                WindowControl.requestPermissionOnce()
                // Sem Acessibilidade não dá para minimizar janelas de outro app; ocultar (Cmd+H) é o mais próximo.
                if isFrontmost { running.hide(); return }
                activate(app, at: url)
                return
            }
            let windows = WindowControl.windows(of: running.processIdentifier)
            let visible = windows.filter { !WindowControl.isMinimized($0) }
            if isFrontmost && !running.isHidden && !visible.isEmpty {
                visible.forEach { WindowControl.setMinimized($0, true) }
                return
            }
            if visible.isEmpty { windows.forEach { WindowControl.setMinimized($0, false) } }
        }
        activate(app, at: url)
    }

    /// Abre ou traz para frente pelo Launch Services, que ativa mesmo partindo de um painel não ativável e reabre uma janela se o app estiver sem nenhuma.
    private func activate(_ app: DeskApp, at url: URL) {
        lastRequest = (app.bundleIdentifier, Date())
        launch(url, name: app.name)
    }

    private func launch(_ url: URL, name: String) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { running, error in
            if let error {
                NSLog("Não foi possível abrir %@: %@", name, error.localizedDescription)
                return
            }
            running?.activate(options: [.activateAllWindows])
        }
    }

    /// Exibe e esconde o app, em alternância: abre se estiver fechado; traz para frente se estiver em segundo plano ou oculto (reabrindo uma janela se não houver nenhuma); oculta, como o Cmd+H, se já estiver na frente.
    func toggle(_ bundleIdentifier: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            NSLog("App não instalado: %@", bundleIdentifier)
            return
        }
        if let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier).first,
           NSWorkspace.shared.frontmostApplication?.processIdentifier == running.processIdentifier, !running.isHidden {
            running.hide()
            return
        }
        launch(url, name: bundleIdentifier)
    }

    /// Pede para o app encerrar, como "Encerrar" no Dock: o app pode perguntar sobre documentos não salvos.
    func quit(_ app: DeskApp) {
        NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleIdentifier).forEach { $0.terminate() }
    }

    private func refresh() {
        bundleIdentifiers = Set(NSWorkspace.shared.runningApplications.filter { !$0.isTerminated }.compactMap(\.bundleIdentifier))
    }
}

/// Janelas de outros apps pela API de Acessibilidade (pública). Exige a permissão em Ajustes do Sistema > Privacidade e Segurança > Acessibilidade.
@MainActor
enum WindowControl {
    private static var didRequestPermission = false

    static var isTrusted: Bool { AXIsProcessTrusted() }

    /// Mostra o pedido de permissão do sistema uma vez por execução.
    static func requestPermissionOnce() {
        guard !didRequestPermission else { return }
        didRequestPermission = true
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    /// Só as janelas comuns (sem painéis, menus e afins).
    static func windows(of pid: pid_t) -> [AXUIElement] {
        let application = AXUIElementCreateApplication(pid)
        // Um app travado não segura a barra nem o giro das janelas por mais que um instante.
        AXUIElementSetMessagingTimeout(application, 0.25)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(application, kAXWindowsAttribute as CFString, &value) == .success,
              let windows = value as? [AXUIElement] else { return [] }
        return windows.filter { string(kAXSubroleAttribute, of: $0) == kAXStandardWindowSubrole as String }
    }

    static func isMinimized(_ window: AXUIElement) -> Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXMinimizedAttribute as CFString, &value) == .success else { return false }
        return (value as? Bool) ?? false
    }

    static func setMinimized(_ window: AXUIElement, _ minimized: Bool) {
        AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, minimized as CFBoolean)
    }

    /// Janelas comuns de todos os apps, da usada mais recentemente para a mais antiga: primeiro as que estão na tela, na ordem de empilhamento; depois as minimizadas e as de apps ocultos, na ordem em que os apps foram ativados. Janelas de outros Spaces ficam de fora.
    static func recentWindows(appOrder: [pid_t]) -> [DeskWindow] {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let applications = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != ownPID }
        // Empilhamento das janelas na tela, da frente para trás. Dono e posição não exigem a permissão de Gravação de Tela.
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let stack: [(pid: pid_t, frame: CGRect)] = info.compactMap { entry in
            guard entry[kCGWindowLayer as String] as? Int == 0,
                  let pid = entry[kCGWindowOwnerPID as String] as? pid_t,
                  let bounds = entry[kCGWindowBounds as String],
                  let frame = CGRect(dictionaryRepresentation: bounds as! CFDictionary) else { return nil }
            return (pid, frame)
        }
        var matched = Set<Int>()
        var onScreen: [(rank: Int, window: DeskWindow)] = []
        var offScreen: [(rank: Int, window: DeskWindow)] = []
        for application in applications {
            let pid = application.processIdentifier
            let appRank = appOrder.firstIndex(of: pid) ?? appOrder.count
            for (order, element) in windows(of: pid).enumerated() {
                let window = DeskWindow(element: element, application: application, title: string(kAXTitleAttribute, of: element) ?? "", isMinimized: isMinimized(element), isHidden: application.isHidden)
                if window.isMinimized || window.isHidden {
                    offScreen.append((appRank * 1000 + order, window))
                } else if let frame = frame(of: element),
                          let rank = stack.indices.first(where: { !matched.contains($0) && stack[$0].pid == pid && isSame(stack[$0].frame, frame) }) {
                    // A Acessibilidade e o empilhamento não compartilham um identificador público de janela: o par é feito pelo dono, pela posição e pelo tamanho.
                    matched.insert(rank)
                    onScreen.append((rank, window))
                }
            }
        }
        return (onScreen.sorted { $0.rank < $1.rank } + offScreen.sorted { $0.rank < $1.rank }).map(\.window)
    }

    /// Traz a janela para a frente: reexibe o app oculto, desminimiza a janela, a torna principal e ativa o app.
    static func focus(_ window: DeskWindow) {
        if window.application.isHidden { window.application.unhide() }
        if isMinimized(window.element) { setMinimized(window.element, false) }
        AXUIElementSetAttributeValue(window.element, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementSetAttributeValue(AXUIElementCreateApplication(window.application.processIdentifier), kAXFrontmostAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(window.element, kAXRaiseAction as CFString)
    }

    /// Posição e tamanho da janela, em coordenadas de tela com origem no topo, as mesmas do `CGWindowListCopyWindowInfo`.
    private static func frame(of window: AXUIElement) -> CGRect? {
        var positionValue: CFTypeRef?, sizeValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success,
              let positionValue, let sizeValue,
              CFGetTypeID(positionValue) == AXValueGetTypeID(), CFGetTypeID(sizeValue) == AXValueGetTypeID() else { return nil }
        var position = CGPoint.zero, size = CGSize.zero
        guard AXValueGetValue(positionValue as! AXValue, .cgPoint, &position), AXValueGetValue(sizeValue as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: position, size: size)
    }

    private static func isSame(_ a: CGRect, _ b: CGRect) -> Bool {
        abs(a.minX - b.minX) < 1 && abs(a.minY - b.minY) < 1 && abs(a.width - b.width) < 1 && abs(a.height - b.height) < 1
    }

    private static func string(_ attribute: String, of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }
}
