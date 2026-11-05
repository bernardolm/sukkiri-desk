import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panelController: DockPanelController?
    private let runningApplications = RunningApplications()
    private var watcher: ConfigurationWatcher?
    private var statusItem: NSStatusItem?
    private var commandController: CommandController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        installStatusItem()
        do {
            let url = try ConfigurationLoader.installDefaultConfigurationIfNeeded()
            let configuration = try ConfigurationLoader.load(from: url)
            panelController = DockPanelController(configuration: configuration, configurationURL: url, runningApplications: runningApplications)
            startCommands(configuration)
            watcher = ConfigurationWatcher(url: url) { [weak self] in self?.reloadConfiguration(from: url) }
        } catch {
            presentConfigurationError(error)
        }
        registerForLoginItem()
        // Visor do dispositivo (por enquanto, o do SayoDevice O3C++): app da frente, lista do direcional, uso do sistema e microfone.
        DeskStatusCenter.shared.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        DeskStatusCenter.shared.stop()
    }

    /// Recarrega a barra quando o YAML muda fora do app. Gravações do próprio app (arrastar a barra, trocar app de grupo) não recarregam. Se o YAML ficar inválido, a barra continua como estava.
    private func reloadConfiguration(from url: URL) {
        guard let text = try? String(contentsOf: url, encoding: .utf8), text != ConfigurationLoader.lastKnownText else { return }
        do {
            let configuration = try ConfigurationLoader.load(from: url)
            panelController?.close()
            panelController = DockPanelController(configuration: configuration, configurationURL: url, runningApplications: runningApplications)
            commandController?.close()
            startCommands(configuration)
        } catch {
            NSLog("Configuração inválida, mantida a anterior: %@", error.localizedDescription)
        }
    }

    /// Atalhos globais da seção `controls` (enviados, por exemplo, pelo direcional, pelo potenciômetro e pelos botões do SayoDevice). Acionar um deles fecha a faixa do grupo aberto.
    private func startCommands(_ configuration: DeskConfiguration) {
        DeskStatusCenter.shared.configure(configuration)
        commandController = CommandController(controls: configuration.controls, runningApplications: runningApplications) { [weak self] in
            self?.panelController?.closeStrip()
        }
    }

    /// Ícone na barra de status, que mostra que o app está ativo (ele não aparece no Dock). Provisório até haver um logo.
    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "tray.full", accessibilityDescription: "SukkiriDesk")
        item.button?.toolTip = "SukkiriDesk"
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Encerrar SukkiriDesk", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }

    /// Registra o app para abrir com a sessão. Se o app mudou de lugar ou de nome (como de `Sukkiri Desk.app` para `SukkiriDesk.app`), o registro antigo aponta para o caminho velho; nesse caso ele é refeito.
    private func registerForLoginItem() {
        let key = "loginItemPath"
        let path = Bundle.main.bundlePath
        let moved = UserDefaults.standard.string(forKey: key) != path
        guard SMAppService.mainApp.status == .notRegistered || moved else { return }
        if moved { try? SMAppService.mainApp.unregister() }
        do {
            try SMAppService.mainApp.register()
            UserDefaults.standard.set(path, forKey: key)
        } catch { NSLog("Não foi possível registrar início com sessão: %@", error.localizedDescription) }
    }

    private func presentConfigurationError(_ error: Error) {
        let alert = NSAlert(error: error)
        alert.messageText = "Não foi possível carregar a configuração"
        alert.runModal()
    }
}
