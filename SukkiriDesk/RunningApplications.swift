import AppKit

@MainActor
final class RunningApplications: ObservableObject {
    /// Todos os processos com bundle identifier, inclusive apps de barra de menu.
    @Published private(set) var bundleIdentifiers = Set<String>()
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

    /// Abre o app ou, se já estiver aberto, traz para frente como o Dock: pelo Launch Services, que ativa mesmo partindo de um painel não ativável e reabre uma janela se o app estiver sem nenhuma.
    func openOrActivate(_ app: DeskApp) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) else { return }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: configuration) { running, error in
            if let error {
                NSLog("Não foi possível abrir %@: %@", app.name, error.localizedDescription)
                return
            }
            running?.activate(options: [.activateAllWindows])
        }
    }

    private func refresh() {
        bundleIdentifiers = Set(NSWorkspace.shared.runningApplications.filter { !$0.isTerminated }.compactMap(\.bundleIdentifier))
    }
}
