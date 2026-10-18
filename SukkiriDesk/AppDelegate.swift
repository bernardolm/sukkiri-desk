import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panelController: DockPanelController?
    private let runningApplications = RunningApplications()

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let url = try ConfigurationLoader.installDefaultConfigurationIfNeeded()
            let configuration = try ConfigurationLoader.load(from: url)
            panelController = DockPanelController(configuration: configuration, configurationURL: url, runningApplications: runningApplications)
        } catch {
            presentConfigurationError(error)
        }
        registerForLoginItem()
    }

    private func registerForLoginItem() {
        guard SMAppService.mainApp.status == .notRegistered else { return }
        do { try SMAppService.mainApp.register() }
        catch { NSLog("Não foi possível registrar início com sessão: %@", error.localizedDescription) }
    }

    private func presentConfigurationError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.messageText = "Não foi possível carregar a configuração"
        alert.runModal()
    }
}
