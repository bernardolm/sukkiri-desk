import AppKit

/// O que os visores de dispositivos mostram: app da frente, lista do direcional, uso do sistema e estado do microfone. Não depende de nenhum modelo de dispositivo.
struct DeskStatus: Equatable {
    struct SwitcherItem: Equatable {
        let title: String
        let isSelected: Bool
    }

    var frontApp = ""
    /// Lista do direcional, enquanto ela está na tela (a mesma do HUD).
    var switcher: [SwitcherItem]?
    /// Uso de CPU e de memória, em porcentagem.
    var cpu: Int?
    var memory: Int?
    /// nil quando não há microfone.
    var microphoneMuted: Bool?
    /// Luz de cada botão (já com o brilho aplicado); botão fora da lista fica apagado.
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

/// Junta o estado do app e do sistema e o entrega aos visores sempre que muda.
@MainActor
final class DeskStatusCenter {
    static let shared = DeskStatusCenter()

    private var status = DeskStatus() {
        didSet { if status != oldValue { devices.forEach { $0.show(status) } } }
    }
    private var devices: [DeskDevice] = []
    private var controls = ControlsConfiguration()
    private var activationObserver: NSObjectProtocol?
    private var appObservers: [NSObjectProtocol] = []
    private var lightTimer: Timer?
    private var microphoneObserver: MicrophoneObserver?
    private var usageTimer: Timer?
    private var usage = SystemUsage()

    /// Intervalo entre as leituras de uso de CPU e memória.
    private static let usageInterval: TimeInterval = 2

    func start() {
        status.frontApp = NSWorkspace.shared.frontmostApplication?.localizedName ?? ""
        status.microphoneMuted = Microphone.isMuted()
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { notification in
            let name = (notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.localizedName ?? ""
            MainActor.assumeIsolated { DeskStatusCenter.shared.status.frontApp = name }
        }
        // Luzes dos botões: acesas enquanto o app de `toggle-app` de cada um está na frente, com alguma janela na tela. Minimizar não gera aviso do NSWorkspace, então também há uma conferência a cada segundo.
        let center = NSWorkspace.shared.notificationCenter
        appObservers = [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didHideApplicationNotification, NSWorkspace.didUnhideApplicationNotification, NSWorkspace.didActivateApplicationNotification].map {
            center.addObserver(forName: $0, object: nil, queue: .main) { _ in MainActor.assumeIsolated { DeskStatusCenter.shared.updateLights() } }
        }
        updateLights()
        lightTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in MainActor.assumeIsolated { DeskStatusCenter.shared.updateLights() } }
        microphoneObserver = MicrophoneObserver { DeskStatusCenter.shared.status.microphoneMuted = Microphone.isMuted() }
        _ = usage.sample()
        usageTimer = Timer.scheduledTimer(withTimeInterval: Self.usageInterval, repeats: true) { _ in
            MainActor.assumeIsolated {
                let center = DeskStatusCenter.shared
                let (cpu, memory) = center.usage.sample()
                center.status.cpu = cpu
                center.status.memory = memory
            }
        }
        let sayo = SayoO3CDevice()
        devices = [sayo]
        sayo.show(status)
        sayo.configure(controls)
    }

    func stop() {
        if let activationObserver { NSWorkspace.shared.notificationCenter.removeObserver(activationObserver) }
        appObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        appObservers = []
        microphoneObserver?.close()
        usageTimer?.invalidate()
        lightTimer?.invalidate()
        devices.forEach { $0.close() }
        devices = []
    }

    /// Atalhos da seção `controls`, que os dispositivos gravam nas próprias teclas (só na memória temporária deles).
    func configure(_ controls: ControlsConfiguration) {
        self.controls = controls
        devices.forEach { $0.configure(controls) }
        updateLights()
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

    /// Chamado pela lista do direcional: as linhas do HUD, ou nil quando ela some.
    func showSwitcher(_ rows: [SwitcherRow]?) {
        status.switcher = rows?.map { DeskStatus.SwitcherItem(title: $0.title, isSelected: $0.isSelected) }
    }
}

/// Uso de CPU (desde a leitura anterior) e de memória (como o "Memória usada" do Monitor de Atividade: memória de apps, fixa e comprimida), pelas estatísticas do Mach.
struct SystemUsage {
    private var lastTicks: [UInt32]?

    mutating func sample() -> (cpu: Int?, memory: Int?) {
        (cpu(), memory())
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
}
