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
    /// As 4 teclas do O3C++, da esquerda para a direita.
    case button1 = "button-1"
    case button2 = "button-2"
    case button3 = "button-3"
    case button4 = "button-4"
    /// Liga e desliga o mudo do microfone padrão (apertar o potenciômetro).
    case muteMicrophone = "mute-microphone"

    var isButton: Bool { [.button1, .button2, .button3, .button4].contains(self) }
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
    /// Cor da luz de cada botão do dispositivo, acesa enquanto o app de `toggle-app` dele está visível.
    var lightColors: [DeskCommand: LightColor] = [:]
    /// Brilho das luzes, de 0 a 1 (o padrão do dispositivo, 1, é forte demais).
    var lightBrightness = 0.3
}

/// Cor RGB de uma luz, escrita no YAML como `"#7e56c2"`.
struct LightColor: Equatable, Sendable {
    var red: UInt8
    var green: UInt8
    var blue: UInt8

    static let off = LightColor(red: 0, green: 0, blue: 0)

    init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    init?(hex: String) {
        let digits = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#\"' "))
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.init(red: UInt8(value >> 16 & 0xFF), green: UInt8(value >> 8 & 0xFF), blue: UInt8(value & 0xFF))
    }

    func scaled(by factor: Double) -> LightColor {
        func scale(_ component: UInt8) -> UInt8 { UInt8((Double(component) * min(max(factor, 0), 1)).rounded()) }
        return LightColor(red: scale(red), green: scale(green), blue: scale(blue))
    }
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
