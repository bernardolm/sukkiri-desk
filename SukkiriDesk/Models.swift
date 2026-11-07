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
    /// Seção `display` do YAML: o widget de cada célula do visor.
    var display = DeskConfiguration.defaultDisplay

    /// Células do visor do O3C++: duas colunas (`a` à esquerda, `b` à direita) e quatro linhas (1 no topo), de 80 x 20 pixels.
    static let displayCells = ["a1", "a2", "a3", "a4", "b1", "b2", "b3", "b4"]
    /// Disposição sugerida, usada quando o YAML não tem a seção `display`.
    static let defaultDisplay: [String: DisplayWidget] = [
        "a1": .app, "b1": .mic,
        "a2": .cpu, "b2": .vpn,
        "a3": .gpu, "b3": .date,
        "a4": .mem, "b4": .weekday,
    ]
}

/// Widget de uma célula do visor. O valor bruto é o nome no YAML.
enum DisplayWidget: String, CaseIterable, Sendable {
    /// Nome do app da frente, com o fundo na cor dele se ele for o app de algum botão.
    case app
    /// Uso de CPU, memória e GPU, com o fundo azul, verde, amarelo ou vermelho conforme o uso.
    case cpu, mem, gpu
    /// Microfone ligado (verde), mudo (vermelho) ou ausente.
    case mic
    /// Algum processo do OpenVPN rodando ("Vpn On", verde) ou não ("Vpn Off", cinza).
    case vpn
    /// Hora (24 h), dia da semana e data (dia e mês com 3 letras, sem o ano: "05 Nov").
    case time, weekday, date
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
    /// Comandos que podem enviar um atalho de teclado ao app escolhido, definível por app. Nas janelas, o atalho só existe quando o app o define em `apps` (ex.: abas de janela nativas do VS Code); sem ele, as janelas são trocadas pela Acessibilidade.
    var sendsShortcut: Bool { isButton || [.previousTab, .nextTab, .previousWindow, .nextWindow].contains(self) }
}

struct ControlsConfiguration: Sendable {
    /// Tecla global que aciona cada comando.
    var shortcuts: [DeskCommand: KeyShortcut] = [:]
    /// Por bundle identifier: o atalho que cada botão (e, se o app não usar o padrão, cada troca de aba ou de janela) envia ao app.
    var apps: [String: [DeskCommand: KeyShortcut]] = [:]
    /// App que cada botão traz para a frente quando o app escolhido não tem atalho para ele.
    var toggleApps: [DeskCommand: String] = [:]
    /// Cor da luz de cada botão do dispositivo, acesa enquanto o app de `toggle-app` dele está na frente.
    var lightColors: [DeskCommand: LightColor] = [:]
    /// Brilho das luzes, de 0 a 1: o canal mais forte do LED vai a esse tanto do máximo, mantendo o tom (como o V do HSV). O de fábrica, 1, é forte demais.
    var lightBrightness = 0.2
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

    /// Valores para o LED RGB do dispositivo, que mostrariam a cor da tela bem diferente (o #7e56c2 aparecia azul-acinzentado, quase branco): converte da escala de tela (sRGB) para a intensidade linear do LED, corrige o equilíbrio dos canais e escala para o brilho pedido, com o canal mais forte em `brightness` x 255 e o tom mantido. Os ganhos vêm de calibrar o #7e56c2 a olho no O3C++ (ficou parecido com 130, 10, 140); outras cores podem pedir ajuste.
    func ledColor(brightness: Double) -> LightColor {
        func linear(_ component: UInt8) -> Double {
            let value = Double(component) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let channels = [linear(red) * Self.ledGains.red, linear(green) * Self.ledGains.green, linear(blue) * Self.ledGains.blue]
        guard let strongest = channels.max(), strongest > 0 else { return .off }
        let scale = 255 * min(max(brightness, 0), 1) / strongest
        let values = channels.map { UInt8(min(255, ($0 * scale).rounded())) }
        return LightColor(red: values[0], green: values[1], blue: values[2])
    }

    /// Ganho de cada canal do LED (o verde aparece muito mais forte que o vermelho).
    private static let ledGains = (red: 2.44, green: 0.41, blue: 1.0)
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
