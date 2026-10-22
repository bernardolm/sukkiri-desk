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

    /// Apps abertos com pelo menos uma janela comum, do usado mais recentemente para o mais antigo: primeiro o app da frente, depois os que têm janela na tela, na ordem de empilhamento, e por fim os que só têm janelas minimizadas, ocultas ou em outros Spaces, na ordem em que foram ativados.
    static func recentApplications(appOrder: [pid_t]) -> [ListedApp] {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let applications = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular && !$0.isTerminated && $0.processIdentifier != ownPID }
        // Empilhamento das janelas na tela, da frente para trás. O dono da janela não exige a permissão de Gravação de Tela.
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        var rank: [pid_t: Int] = [:]
        for entry in info where entry[kCGWindowLayer as String] as? Int == 0 {
            if let pid = entry[kCGWindowOwnerPID as String] as? pid_t, rank[pid] == nil { rank[pid] = rank.count }
        }
        if let front = NSWorkspace.shared.frontmostApplication { rank[front.processIdentifier] = -1 }
        func order(_ pid: pid_t) -> Int { rank[pid] ?? 10_000 + (appOrder.firstIndex(of: pid) ?? appOrder.count) }
        return applications
            .compactMap { application in
                let count = windows(of: application.processIdentifier).count
                return count > 0 ? ListedApp(application: application, windowCount: count) : nil
            }
            .sorted { order($0.application.processIdentifier) < order($1.application.processIdentifier) }
    }

    /// Traz a janela para a frente: reexibe o app oculto, desminimiza a janela, a torna principal e ativa o app.
    static func focus(_ window: AXUIElement, of application: NSRunningApplication) {
        if application.isHidden { application.unhide() }
        if isMinimized(window) { setMinimized(window, false) }
        AXUIElementSetAttributeValue(window, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementSetAttributeValue(AXUIElementCreateApplication(application.processIdentifier), kAXFrontmostAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(window, kAXRaiseAction as CFString)
    }

    /// Traz o app para a frente: reexibe se estiver oculto, restaura uma janela se todas estiverem minimizadas e o ativa.
    static func activate(_ application: NSRunningApplication) {
        if application.isHidden { application.unhide() }
        let windows = windows(of: application.processIdentifier)
        if let first = windows.first, windows.allSatisfy(isMinimized) { setMinimized(first, false) }
        AXUIElementSetAttributeValue(AXUIElementCreateApplication(application.processIdentifier), kAXFrontmostAttribute as CFString, kCFBooleanTrue)
    }

    private static func string(_ attribute: String, of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }
}
