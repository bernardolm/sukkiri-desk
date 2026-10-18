import AppKit

@MainActor
final class RunningApplications: ObservableObject {
    /// Todos os processos com bundle identifier, inclusive apps de barra de menu.
    @Published private(set) var bundleIdentifiers = Set<String>()
    /// Só os apps comuns (que aparecem no Dock), na ordem em que foram abertos.
    @Published private(set) var regularApplications: [DeskApp] = []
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

    func openOrActivate(_ app: DeskApp) {
        if let running = NSRunningApplication.runningApplications(withBundleIdentifier: app.bundleIdentifier).first {
            running.activate(options: [.activateAllWindows])
            return
        }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: .init()) { _, error in
            if let error { NSLog("Não foi possível abrir %@: %@", app.name, error.localizedDescription) }
        }
    }

    private func refresh() {
        let running = NSWorkspace.shared.runningApplications.filter { !$0.isTerminated }
        bundleIdentifiers = Set(running.compactMap(\.bundleIdentifier))
        regularApplications = running.compactMap { application in
            guard application.activationPolicy == .regular,
                  let identifier = application.bundleIdentifier,
                  identifier != Bundle.main.bundleIdentifier else { return nil }
            return DeskApp(name: application.localizedName ?? identifier, bundleIdentifier: identifier)
        }
    }
}
