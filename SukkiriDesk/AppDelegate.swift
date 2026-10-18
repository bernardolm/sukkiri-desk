import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panelController: DockPanelController?
    private let runningApplications = RunningApplications()
    private var watcher: ConfigurationWatcher?

    func applicationDidFinishLaunching(_ notification: Notification) {
        do {
            let url = try ConfigurationLoader.installDefaultConfigurationIfNeeded()
            let configuration = try ConfigurationLoader.load(from: url)
            panelController = DockPanelController(configuration: configuration, configurationURL: url, runningApplications: runningApplications)
            watcher = ConfigurationWatcher(url: url) { [weak self] in self?.reloadConfiguration(from: url) }
        } catch {
            presentConfigurationError(error)
        }
        registerForLoginItem()
    }

    /// Recarrega a barra quando o YAML muda fora do app. Gravações do próprio app (arrastar a barra, trocar app de grupo) não recarregam. Se o YAML ficar inválido, a barra continua como estava.
    private func reloadConfiguration(from url: URL) {
        guard let text = try? String(contentsOf: url, encoding: .utf8), text != ConfigurationLoader.lastKnownText else { return }
        do {
            let configuration = try ConfigurationLoader.load(from: url)
            panelController?.close()
            panelController = DockPanelController(configuration: configuration, configurationURL: url, runningApplications: runningApplications)
        } catch {
            NSLog("Configuração inválida, mantida a anterior: %@", error.localizedDescription)
        }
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
