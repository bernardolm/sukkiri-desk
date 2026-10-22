import AppKit

/// Liga os atalhos da seção `controls` do YAML aos comandos do app. O dispositivo (por enquanto o SayoDevice O3C++) só precisa enviar essas teclas, configuradas no driver dele; nada aqui depende do modelo.
@MainActor
final class CommandController {
    private let switcher = WindowSwitcher()
    private let runningApplications: RunningApplications
    /// Chamado antes de cada comando: o Sukkiri perde o foco, então a faixa do grupo aberto se fecha.
    private let willPerform: () -> Void

    init(bindings: [ControlBinding], runningApplications: RunningApplications, willPerform: @escaping () -> Void) {
        self.runningApplications = runningApplications
        self.willPerform = willPerform
        for binding in bindings {
            let command = binding.command
            if !HotKeyCenter.shared.register(binding.shortcut, action: { [weak self] in self?.perform(command) }) {
                NSLog("Não foi possível registrar o atalho do comando %@ (já usado por outro app?)", String(describing: command))
            }
        }
        // Passar pelas janelas exige a permissão de Acessibilidade; pedir logo ao abrir evita que o primeiro giro não faça nada.
        if bindings.contains(where: { $0.command == .previousWindow || $0.command == .nextWindow }) && !WindowControl.isTrusted {
            WindowControl.requestPermissionOnce()
        }
    }

    func close() {
        HotKeyCenter.shared.unregisterAll()
        switcher.close()
    }

    private func perform(_ command: DeskCommand) {
        willPerform()
        switch command {
        case .previousWindow: switcher.step(-1)
        case .nextWindow: switcher.step(1)
        case .toggleApp(let bundleIdentifier): runningApplications.toggle(bundleIdentifier)
        }
    }
}
