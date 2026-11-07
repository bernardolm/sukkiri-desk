import AppKit

/// Liga as teclas da seção `controls` do YAML aos comandos do app. O dispositivo (por enquanto o SayoDevice O3C++) só precisa enviar essas teclas, configuradas no driver dele; nada aqui depende do modelo.
@MainActor
final class CommandController {
    private let switcher = AppSwitcher()
    private let controls: ControlsConfiguration
    private let runningApplications: RunningApplications
    /// Chamado antes de cada comando: o Sukkiri perde o foco, então a faixa do grupo aberto se fecha.
    private let willPerform: () -> Void

    /// Troca de aba padrão, que vale para a maioria dos apps com abas (navegadores, terminais, Finder).
    private static let defaultShortcuts: [DeskCommand: KeyShortcut] = [
        .previousTab: KeyShortcut("ctrl+shift+tab")!,
        .nextTab: KeyShortcut("ctrl+tab")!,
    ]

    init(controls: ControlsConfiguration, runningApplications: RunningApplications, willPerform: @escaping () -> Void) {
        self.controls = controls
        self.runningApplications = runningApplications
        self.willPerform = willPerform
        for command in DeskCommand.allCases {
            guard let shortcut = controls.shortcuts[command] else { continue }
            if !HotKeyCenter.shared.register(shortcut, action: { [weak self] in self?.perform(command) }) {
                NSLog("Não foi possível registrar o atalho de %@ (já usado por outro app?)", command.rawValue)
            }
        }
        // A lista de apps, as janelas e o envio de atalhos exigem a permissão de Acessibilidade; pedir logo ao abrir evita que o primeiro uso não faça nada.
        if !controls.shortcuts.isEmpty && !WindowControl.isTrusted { WindowControl.requestPermissionOnce() }
    }

    func close() {
        HotKeyCenter.shared.unregisterAll()
        switcher.close()
    }

    private func perform(_ command: DeskCommand) {
        willPerform()
        // O mudo do microfone não depende do app escolhido nem da permissão de Acessibilidade.
        if command == .muteMicrophone {
            Microphone.toggleMute()
            return
        }
        guard WindowControl.isTrusted else {
            WindowControl.requestPermissionOnce()
            // Sem a permissão, só os botões que trazem um app para a frente funcionam.
            if let bundleIdentifier = controls.toggleApps[command] { runningApplications.bringToFront(bundleIdentifier) }
            return
        }
        switch command {
        case .previousApp: switcher.moveSelection(-1)
        case .nextApp: switcher.moveSelection(1)
        case .previousWindow, .nextWindow:
            guard let app = switcher.takeTarget() else { return }
            // Um app pode trocar as janelas por atalho próprio, como o VS Code com abas de janela nativas, que a Acessibilidade não lista.
            if let shortcut = app.bundleIdentifier.flatMap({ controls.apps[$0]?[command] }) {
                send(shortcut, to: app)
            } else {
                switcher.stepWindow(command == .nextWindow ? 1 : -1, of: app)
            }
        case .previousTab, .nextTab, .button1, .button2, .button3, .button4:
            let app = switcher.takeTarget()
            if let app, let shortcut = app.bundleIdentifier.flatMap({ controls.apps[$0]?[command] }) ?? Self.defaultShortcuts[command] {
                send(shortcut, to: app)
            } else if let bundleIdentifier = controls.toggleApps[command] {
                runningApplications.bringToFront(bundleIdentifier)
            }
        case .muteMicrophone: break // tratado antes da permissão
        }
    }

    /// Traz o app para a frente, se preciso, e só então envia o atalho, para ele cair na janela certa.
    private func send(_ shortcut: KeyShortcut, to app: NSRunningApplication) {
        let pid = app.processIdentifier
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier != pid || app.isHidden else {
            shortcut.send(to: pid)
            return
        }
        WindowControl.activate(app)
        Task {
            // Espera a ativação por até meio segundo.
            for _ in 0..<25 {
                if NSWorkspace.shared.frontmostApplication?.processIdentifier == pid { break }
                try? await Task.sleep(for: .milliseconds(20))
            }
            shortcut.send(to: pid)
        }
    }
}
