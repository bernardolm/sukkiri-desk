import AppKit
import IOKit

/// Conteúdo de uma célula do visor: texto (até 10 caracteres cabem na fonte do O3C++) sobre um fundo, com a cor do texto escolhida pelo contraste.
struct DisplayCell: Equatable {
    var text = ""
    /// Cor de fundo, em escala de tela; nil é preto.
    var background: LightColor?

    /// Branco sempre que ele tiver contraste de pelo menos 3:1 com o fundo (o mínimo do WCAG para texto grande); senão, preto. Antes valia o de maior contraste, e o cinza do 1Password ficava com texto preto; o Bernardo pediu branco.
    var foreground: LightColor {
        guard let background else { return LightColor(red: 255, green: 255, blue: 255) }
        func linear(_ component: UInt8) -> Double {
            let value = Double(component) / 255
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        let luminance = 0.2126 * linear(background.red) + 0.7152 * linear(background.green) + 0.0722 * linear(background.blue)
        // Contraste com o branco: 1,05 / (L + 0,05).
        return 1.05 / (luminance + 0.05) >= 3 ? LightColor(red: 255, green: 255, blue: 255) : LightColor(red: 0, green: 0, blue: 0)
    }
}

/// O que os dispositivos mostram: as células do visor (já com texto e cores) e as luzes dos botões. Não depende de nenhum modelo de dispositivo.
struct DeskStatus: Equatable {
    /// Célula do visor (`a1`...`b4`) e o que ela mostra.
    var cells: [String: DisplayCell] = [:]
    /// Luz de cada botão (já convertida para o LED, com o brilho); botão fora da lista fica apagado.
    var buttonLights: [DeskCommand: LightColor] = [:]
}

/// Dispositivo de controle (por enquanto, só o SayoDevice O3C++). Cada modelo configura as próprias teclas com os atalhos de `controls` e traduz o estado para o que o visor dele consegue mostrar.
@MainActor
protocol DeskDevice: AnyObject {
    func show(_ status: DeskStatus)
    func configure(_ controls: ControlsConfiguration)
    /// Para de falar com o dispositivo.
    func close()
}

/// Junta o estado do app e do sistema, monta os widgets do visor e entrega tudo aos dispositivos sempre que muda.
@MainActor
final class DeskStatusCenter {
    static let shared = DeskStatusCenter()

    private var status = DeskStatus() {
        didSet { if status != oldValue { devices.forEach { $0.show(status) } } }
    }
    private var devices: [DeskDevice] = []
    private var controls = ControlsConfiguration()
    private var display = DeskConfiguration.defaultDisplay
    private var appObservers: [NSObjectProtocol] = []
    private var lightTimer: Timer?
    private var microphoneObserver: MicrophoneObserver?
    private var usageTimer: Timer?
    private var usage = SystemUsage()

    // Dados dos widgets.
    private var frontApp: NSRunningApplication?
    private var cpu: Int?
    private var memory: Int?
    private var gpu: Int?
    private var microphoneMuted: Bool?
    private var vpnRunning = false

    /// Intervalo entre as leituras de uso de CPU, memória e GPU (e da hora).
    private static let usageInterval: TimeInterval = 2

    func start() {
        frontApp = NSWorkspace.shared.frontmostApplication
        microphoneMuted = Microphone.isMuted()
        // App da frente e luzes dos botões. Minimizar não gera aviso do NSWorkspace, então as luzes também são conferidas a cada segundo.
        let center = NSWorkspace.shared.notificationCenter
        appObservers = [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didHideApplicationNotification, NSWorkspace.didUnhideApplicationNotification, NSWorkspace.didActivateApplicationNotification].map {
            center.addObserver(forName: $0, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated {
                    let desk = DeskStatusCenter.shared
                    desk.frontApp = NSWorkspace.shared.frontmostApplication
                    desk.updateLights()
                    desk.updateCells()
                }
            }
        }
        lightTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in MainActor.assumeIsolated { DeskStatusCenter.shared.updateLights() } }
        microphoneObserver = MicrophoneObserver {
            let desk = DeskStatusCenter.shared
            desk.microphoneMuted = Microphone.isMuted()
            desk.updateCells()
        }
        _ = usage.sample()
        usageTimer = Timer.scheduledTimer(withTimeInterval: Self.usageInterval, repeats: true) { _ in
            MainActor.assumeIsolated {
                let desk = DeskStatusCenter.shared
                (desk.cpu, desk.memory, desk.gpu) = desk.usage.sample()
                desk.vpnRunning = Self.isProcessRunning("openvpn")
                desk.updateCells()
            }
        }
        updateLights()
        updateCells()
        let sayo = SayoO3CDevice()
        devices = [sayo]
        sayo.show(status)
        sayo.configure(controls)
    }

    func stop() {
        appObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        appObservers = []
        microphoneObserver?.close()
        usageTimer?.invalidate()
        lightTimer?.invalidate()
        devices.forEach { $0.close() }
        devices = []
    }

    /// Configuração do YAML: atalhos de `controls`, que os dispositivos gravam nas próprias teclas (só na memória temporária deles), e widgets de `display`.
    func configure(_ configuration: DeskConfiguration) {
        controls = configuration.controls
        display = configuration.display
        devices.forEach { $0.configure(controls) }
        updateLights()
        updateCells()
    }

    private func updateLights() {
        var lights: [DeskCommand: LightColor] = [:]
        if let front = NSWorkspace.shared.frontmostApplication, !front.isHidden, Self.hasWindowOnScreen(front.processIdentifier) {
            for (command, color) in controls.lightColors where controls.toggleApps[command] == front.bundleIdentifier {
                lights[command] = color.ledColor(brightness: controls.lightBrightness)
            }
        }
        status.buttonLights = lights
    }

    /// Alguma janela comum (camada 0) do app na tela; janelas minimizadas não contam.
    private static func hasWindowOnScreen(_ pid: pid_t) -> Bool {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        return windows.contains { ($0[kCGWindowOwnerPID as String] as? pid_t) == pid && ($0[kCGWindowLayer as String] as? Int) == 0 }
    }

    // MARK: - Widgets

    private func updateCells() {
        status.cells = display.mapValues(cell)
    }

    private func cell(_ widget: DisplayWidget) -> DisplayCell {
        switch widget {
        case .app:
            // Fundo na cor do app, se ele for o de algum botão (`toggle-app` e `light`).
            let bundle = frontApp?.bundleIdentifier
            let command = controls.toggleApps.first { $0.value == bundle }?.key
            let name = bundle.flatMap { Self.appNames[$0] } ?? Self.shortName(frontApp?.localizedName ?? "")
            return DisplayCell(text: name, background: command.flatMap { controls.lightColors[$0] })
        case .cpu: return usageCell("Cpu", cpu)
        case .mem: return usageCell("Mem", memory)
        case .gpu: return usageCell("Gpu", gpu)
        case .mic:
            switch microphoneMuted {
            case true?: return DisplayCell(text: "Mic Mudo", background: Self.red)
            case false?: return DisplayCell(text: "Mic On", background: Self.green)
            case nil: return DisplayCell(text: "Sem Mic", background: LightColor(red: 0x55, green: 0x55, blue: 0x55))
            }
        case .vpn: return vpnRunning ? DisplayCell(text: "Vpn On", background: Self.mint) : DisplayCell(text: "Vpn Off", background: LightColor(red: 0x55, green: 0x55, blue: 0x55))
        case .time: return DisplayCell(text: Self.format("HH:mm"))
        case .weekday: return DisplayCell(text: Self.format("EEEE").replacingOccurrences(of: "-feira", with: "").capitalized, background: Self.teal)
        case .date: return DisplayCell(text: Self.format("dd MMM").replacingOccurrences(of: ".", with: "").capitalized, background: Self.pink)
        }
    }

    /// Uso em porcentagem, com o fundo azul (até 25%), verde (até 50%), amarelo (até 75%) ou vermelho.
    private func usageCell(_ label: String, _ value: Int?) -> DisplayCell {
        guard let value else { return DisplayCell(text: "\(label) --") }
        let color = value < 25 ? Self.blue : value < 50 ? Self.green : value < 75 ? Self.yellow : Self.red
        return DisplayCell(text: "\(label) \(value)%", background: color)
    }

    private static let blue = LightColor(red: 0x2F, green: 0x6F, blue: 0xDF)
    private static let green = LightColor(red: 0x2E, green: 0xA0, blue: 0x43)
    private static let yellow = LightColor(red: 0xF2, green: 0xC7, blue: 0x44)
    private static let red = LightColor(red: 0xE5, green: 0x48, blue: 0x4D)
    /// Cores só do dia da semana e da data, diferentes das de uso, microfone, VPN e apps.
    private static let teal = LightColor(red: 0x1A, green: 0x9E, blue: 0x9E)
    private static let pink = LightColor(red: 0xC2, green: 0x41, blue: 0x8B)
    /// VPN ativa: entre ciano e verde-limão (pedido do Bernardo).
    private static let mint = LightColor(red: 0x3B, green: 0xE8, blue: 0xB0)

    // Textos em title case (pedido do Bernardo); nomes de apps ficam como o app os escreve.

    /// Nomes escolhidos pelo Bernardo para apps cujo nome no sistema não serve (o VS Code se chama só "Code").
    private static let appNames = ["com.microsoft.VSCode": "VSCode"]

    /// Nome curto para caber na célula: sem o nome da empresa na frente ("Google Chrome" vira "Chrome", pedido do Bernardo).
    private static func shortName(_ name: String) -> String {
        for prefix in ["Google ", "Microsoft ", "Apple "] where name.hasPrefix(prefix) { return String(name.dropFirst(prefix.count)) }
        return name
    }

    /// Algum processo com esse nome, de qualquer usuário (o OpenVPN costuma rodar como root), pela lista de processos do `sysctl` (API pública, sem permissão).
    private static func isProcessRunning(_ name: String) -> Bool {
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0]
        var size = 0
        guard sysctl(&mib, 4, nil, &size, nil, 0) == 0 else { return false }
        var processes = [kinfo_proc](repeating: kinfo_proc(), count: size / MemoryLayout<kinfo_proc>.stride + 16)
        size = processes.count * MemoryLayout<kinfo_proc>.stride
        guard sysctl(&mib, 4, &processes, &size, nil, 0) == 0 else { return false }
        return processes.prefix(size / MemoryLayout<kinfo_proc>.stride).contains { process in
            var command = process.kp_proc.p_comm
            return withUnsafeBytes(of: &command) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) } == name
        }
    }

    private static func format(_ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pt_BR")
        formatter.dateFormat = pattern
        return formatter.string(from: Date())
    }
}

/// Uso de CPU (desde a leitura anterior), de memória (como o "Memória usada" do Monitor de Atividade: memória de apps, fixa e comprimida), pelas estatísticas do Mach, e de GPU, pelo IORegistry.
struct SystemUsage {
    private var lastTicks: [UInt32]?

    mutating func sample() -> (cpu: Int?, memory: Int?, gpu: Int?) {
        (cpu(), memory(), gpu())
    }

    private mutating func cpu() -> Int? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count) }
        }
        guard result == KERN_SUCCESS else { return nil }
        let ticks = [info.cpu_ticks.0, info.cpu_ticks.1, info.cpu_ticks.2, info.cpu_ticks.3] // user, system, idle, nice
        defer { lastTicks = ticks }
        guard let lastTicks else { return nil }
        let delta = zip(ticks, lastTicks).map { Double($0 &- $1) }
        let total = delta.reduce(0, +)
        guard total > 0 else { return nil }
        return Int(((total - delta[2]) / total * 100).rounded())
    }

    private func memory() -> Int? {
        var info = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count) }
        }
        guard result == KERN_SUCCESS else { return nil }
        let pages = Double(info.internal_page_count) - Double(info.purgeable_count) + Double(info.wire_count) + Double(info.compressor_page_count)
        let used = pages * Double(getpagesize())
        return Int((used / Double(ProcessInfo.processInfo.physicalMemory) * 100).rounded())
    }

    /// Uso da GPU pela chave "Device Utilization %" das estatísticas do acelerador no IORegistry (API pública do IOKit; a chave não é documentada pela Apple).
    private func gpu() -> Int? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer { IOObjectRelease(service); service = IOIteratorNext(iterator) }
            let statistics = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [String: Any]
            if let value = statistics?["Device Utilization %"] as? Int { return value }
        }
        return nil
    }
}
