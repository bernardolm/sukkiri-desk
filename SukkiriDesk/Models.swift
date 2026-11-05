import Foundation

enum BarPosition: String, Sendable {
    case left, right, top, bottom
}

enum BarBehavior: String, Sendable {
    case autohide, floating, normal
}

struct BarPlacement: Equatable, Sendable {
    var position: BarPosition
    var margin: Double
    /// Distância do topo (left/right) ou da esquerda (top/bottom) da área visível; nil centraliza.
    var offset: Double?
}

struct DeskConfiguration: Sendable {
    var placement: BarPlacement
    var behavior: BarBehavior
    /// Largura do trilho, em pontos; os ícones se ajustam a ela.
    var width: Double
    /// Distância, em pontos, entre o trilho e a faixa do grupo aberto.
    var gap: Double
    var groups: [AppGroup]
    /// Seção `controls` do YAML.
    var controls = ControlsConfiguration()
}

/// Comando do app acionado por um atalho global (enviado, por exemplo, por um controle do SayoDevice). O valor bruto é a chave do YAML.
enum DeskCommand: String, CaseIterable, Sendable {
    /// Sobe na lista de apps abertos (direcional para cima).
    case previousApp = "previous-app"
    /// Desce na lista de apps abertos (direcional para baixo).
    case nextApp = "next-app"
    /// Janela anterior do app escolhido (direcional para a esquerda).
    case previousWindow = "previous-window"
    /// Próxima janela do app escolhido (direcional para a direita).
    case nextWindow = "next-window"
    /// Aba anterior do app escolhido (potenciômetro para a esquerda).
    case previousTab = "previous-tab"
    /// Próxima aba do app escolhido (potenciômetro para a direita).
    case nextTab = "next-tab"
    case button1 = "button-1"
    case button2 = "button-2"
    /// Liga e desliga o mudo do microfone padrão (apertar o potenciômetro).
    case muteMicrophone = "mute-microphone"

    var isButton: Bool { self == .button1 || self == .button2 }
    /// Comandos que enviam um atalho de teclado ao app escolhido, definível por app.
    var sendsShortcut: Bool { isButton || self == .previousTab || self == .nextTab }
}

struct ControlsConfiguration: Sendable {
    /// Tecla global que aciona cada comando.
    var shortcuts: [DeskCommand: KeyShortcut] = [:]
    /// Por bundle identifier: o atalho que cada botão (e, se o app não usar o padrão, cada troca de aba) envia ao app.
    var apps: [String: [DeskCommand: KeyShortcut]] = [:]
    /// App que cada botão exibe e esconde quando o app escolhido não tem atalho para ele.
    var toggleApps: [DeskCommand: String] = [:]
}

struct AppGroup: Identifiable, Sendable {
    let id: String
    let name: String
    let icon: String
    /// Cor de sistema que tinge levemente o contorno do grupo quando ele tem apps abertos.
    let color: GroupColor
    var apps: [DeskApp]
}

/// Cores de sistema do macOS aceitas na chave `color` de um grupo.
enum GroupColor: String, CaseIterable, Sendable {
    case blue, orange, green, purple, pink, teal, yellow, indigo, mint, brown, red, cyan
}

struct DeskApp: Identifiable, Sendable {
    let name: String
    let bundleIdentifier: String
    var id: String { bundleIdentifier }
}
