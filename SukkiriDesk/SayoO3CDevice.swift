import Foundation
import IOKit.hid

/// SayoDevice O3C++ (VID 0x8089, PID 0x0009) pelo protocolo HID do fabricante, descoberto por engenharia reversa (ver `docs/visao.md`). Enquanto o app está aberto, configura as 11 teclas com os atalhos da seção `controls` e desenha o visor (160 x 80), sempre só na RAM do dispositivo, sem o comando de salvar: reconectado, ele volta ao que está gravado na flash. Ao encerrar, o app não devolve nada; só para de falar com ele. Abrir o dispositivo exige a permissão de Monitoramento de Entrada, porque a interface do fabricante também declara um teclado.
@MainActor
final class SayoO3CDevice: DeskDevice {
    private let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    private var device: IOHIDDevice?
    private let inputBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: SayoO3CDevice.packetSize)
    /// Última versão de cada camada enviada ao dispositivo, para só reenviar as que mudaram.
    private var sent: [[UInt8]?] = Array(repeating: nil, count: SayoO3CDevice.layerCount)
    private var status = DeskStatus()
    private var controls = ControlsConfiguration()
    /// Teclas que ainda faltam configurar, e a que espera a leitura (cada tecla é lida antes de escrita, para manter os ajustes físicos dela).
    private var pendingKeys: [Int] = []
    private var readingKey: Int?
    private var keyTimeout: Task<Void, Never>?
    private var retriedKeys = false
    /// Ajustes físicos de cada tecla (bytes 0 a 15, os mesmos na tecla e na luz dela), lidos ao configurar as teclas.
    private var keyPrefix: [Int: [UInt8]] = [:]
    /// Última cor enviada à luz de cada uma das 4 teclas.
    private var sentLights: [Int: LightColor] = [:]

    private static let packetSize = 1024
    private static let reportID: UInt8 = 0x22
    private static let layerCount = 16
    /// Tela principal (as outras são `0x21`, inicial, e `0x23`, repouso).
    private static let mainScreen: UInt8 = 0x22
    /// Tela de repouso, que o dispositivo mostra depois de um tempo sem uso (a de fábrica é uma animação do Nyan Cat). Recebe o mesmo desenho da principal, para o repouso não esconder os widgets.
    private static let sleepScreen: UInt8 = 0x23
    /// Comando das teclas.
    private static let keyCommand: UInt8 = 0x10
    /// Comando das luzes das 4 teclas.
    private static let lightCommand: UInt8 = 0x11
    /// Controles do O3C++ (índice do comando de teclas) e o comando do Sukkiri de cada um.
    private static let keyCommands: [DeskCommand] = [
        .button1, .button2, .button3, .button4, // 4 teclas, da esquerda para a direita
        .previousApp, .previousWindow, .nextWindow, .nextApp, // direcional: cima, esquerda, direita, baixo
        .nextTab, .previousTab, .muteMicrophone, // potenciômetro: direita, esquerda, apertar (pela fábrica, o 8 seria abaixar o volume; na prática, o 8 é o giro para a direita)
    ]

    init() {
        IOHIDManagerSetDeviceMatching(manager, [kIOHIDVendorIDKey: 0x8089, kIOHIDProductIDKey: 0x0009, kIOHIDPrimaryUsagePageKey: 0xFF00] as CFDictionary)
        guard IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted else {
            // Só pede a permissão a quem tem o dispositivo conectado.
            if let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>, !devices.isEmpty {
                NSLog("SayoDevice: falta a permissão de Monitoramento de Entrada")
                IOHIDRequestAccess(kIOHIDRequestTypeListenEvent)
            }
            return
        }
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { context, _, _, device in
            let sayo = Unmanaged<SayoO3CDevice>.fromOpaque(context!).takeUnretainedValue()
            MainActor.assumeIsolated { sayo.attach(device) }
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(manager, { context, _, _, device in
            let sayo = Unmanaged<SayoO3CDevice>.fromOpaque(context!).takeUnretainedValue()
            MainActor.assumeIsolated { if sayo.device == device { sayo.detach() } }
        }, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
    }

    func show(_ status: DeskStatus) {
        self.status = status
        // Enquanto as teclas são lidas, nada mais é enviado: as respostas das escritas lotam a fila de entrada e a leitura se perde.
        guard device != nil, readingKey == nil else { return }
        for (index, layer) in Self.layers(for: status).enumerated() where sent[index] != layer {
            send(layer)
            var sleepLayer = layer
            sleepLayer[2] = Self.sleepScreen
            send(sleepLayer)
            sent[index] = layer
        }
        updateLights()
    }

    func configure(_ controls: ControlsConfiguration) {
        self.controls = controls
        if device != nil { configureKeys() }
    }

    /// Só para de falar com o dispositivo: teclas e visor ficam como estão até ele ser desconectado, quando voltam ao que está gravado na flash.
    func close() {
        keyTimeout?.cancel()
        IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        device = nil
    }

    private func attach(_ device: IOHIDDevice) {
        guard IOHIDDeviceOpen(device, IOOptionBits(kIOHIDOptionsTypeNone)) == kIOReturnSuccess else {
            NSLog("SayoDevice: não foi possível abrir o dispositivo")
            return
        }
        self.device = device
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(device, inputBuffer, Self.packetSize, { context, _, _, _, _, report, length in
            let sayo = Unmanaged<SayoO3CDevice>.fromOpaque(context!).takeUnretainedValue()
            let bytes = Array(UnsafeBufferPointer(start: report, count: length))
            MainActor.assumeIsolated { sayo.received(bytes) }
        }, context)
        sent = Array(repeating: nil, count: SayoO3CDevice.layerCount)
        // Primeiro as teclas; o visor e as luzes vêm quando elas terminam.
        configureKeys()
    }

    private func detach() {
        keyTimeout?.cancel()
        keyPrefix = [:]
        sentLights = [:]
        readingKey = nil
        pendingKeys = []
        device = nil
    }

    // MARK: - Teclas

    /// Lê e reescreve as 11 teclas, uma por vez (com vários pedidos seguidos, a fila de relatórios de entrada perde respostas).
    private func configureKeys() {
        keyPrefix = [:]
        pendingKeys = Array(Self.keyCommands.indices)
        retriedKeys = false
        readNextKey()
    }

    private func readNextKey() {
        keyTimeout?.cancel()
        if pendingKeys.isEmpty, !retriedKeys {
            // Uma segunda tentativa para as teclas que ficaram sem resposta.
            retriedKeys = true
            pendingKeys = Self.keyCommands.indices.filter { keyPrefix[$0] == nil }
        }
        guard !pendingKeys.isEmpty else {
            readingKey = nil
            sentLights = [:]
            show(status)
            return
        }
        let index = pendingKeys.removeFirst()
        readingKey = index
        send([4, 0, Self.keyCommand, UInt8(index)])
        keyTimeout = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled, let self, self.readingKey == index else { return }
            NSLog("SayoDevice: sem resposta da tecla %d", index)
            self.readNextKey()
        }
    }

    private func received(_ report: [UInt8]) {
        // Resposta de leitura: ID, eco, soma (2), tamanho 60 (2), comando, índice e 56 bytes de dados.
        guard report.count >= 64, report[0] == Self.reportID, report[4] == 60, report[6] == Self.keyCommand,
              let index = readingKey, Int(report[7]) == index else { return }
        var data = Array(report[8..<64])
        keyPrefix[index] = Array(data[0..<16])
        // Função principal da tecla, nos bytes 16 a 23: modo (0 = tecla simples, 1 = com modificadores), três zeros, modificadores e tecla. Os ajustes físicos (0 a 15) e a segunda função (24 a 31) ficam como estão.
        let shortcut = controls.shortcuts[Self.keyCommands[index]]
        let modifiers = shortcut?.hidModifiers ?? 0
        data.replaceSubrange(16..<24, with: [modifiers == 0 ? 0 : 1, 0, 0, 0, modifiers, shortcut?.hidUsage ?? 0, 0, 0])
        send([60, 0, Self.keyCommand, UInt8(index)] + data)
        readNextKey()
    }

    // MARK: - Luzes

    /// Acende as luzes das 4 teclas com a cor do estado (apagada fora dele). Efeito estático (0), cor única, e a cor RGB nos bytes 20 a 22; depende dos ajustes físicos lidos com as teclas.
    private func updateLights() {
        guard device != nil, readingKey == nil else { return }
        for (index, command) in Self.keyCommands.prefix(4).enumerated() {
            guard let prefix = keyPrefix[index] else { continue }
            let color = status.buttonLights[command] ?? .off
            guard sentLights[index] != color else { continue }
            let data = prefix + [0, 0, 0x64, 0x64, color.red, color.green, color.blue]
            send([60, 0, Self.lightCommand, UInt8(index)] + data + [UInt8](repeating: 0, count: 56 - data.count))
            sentLights[index] = color
        }
    }

    /// Envia um comando (tamanho, comando, índice e dados) num pacote de 1024 bytes: ID do relatório, eco (`0x12`), soma de 16 bits de todo o pacote e o comando.
    private func send(_ command: [UInt8]) {
        guard let device else { return }
        var packet = [UInt8](repeating: 0, count: Self.packetSize)
        packet[0] = Self.reportID
        // Mesmo byte de eco do driver web: com 0x03 (o do o3cview), tela e teclas mudavam, mas as luzes não.
        packet[1] = 0x12
        packet.replaceSubrange(4..<4 + command.count, with: command)
        var sum: UInt16 = 0
        for i in stride(from: 0, to: packet.count, by: 2) { sum &+= UInt16(packet[i]) | UInt16(packet[i + 1]) << 8 }
        packet[2] = UInt8(sum & 0xFF)
        packet[3] = UInt8(sum >> 8)
        let result = packet.withUnsafeBufferPointer { IOHIDDeviceSetReport(device, kIOHIDReportTypeOutput, CFIndex(Self.reportID), $0.baseAddress!, packet.count) }
        if result != kIOReturnSuccess { NSLog("SayoDevice: falha ao enviar (%x)", result) }
    }

    // MARK: - Desenho

    /// Fonte do firmware: 8 x 16 pixels, só ASCII; cabem 20 caracteres por linha, 10 por célula.
    private static let lineLength = 20
    private static let cellLength = 10

    /// As 16 camadas da tela principal para a grade de 8 células (2 colunas de 80 pixels por 4 linhas de 20): as camadas 0 a 7 são os fundos das células (que juntas cobrem a tela inteira, então não é preciso limpar), e as 8 a 15 os textos, centralizados.
    static func layers(for status: DeskStatus) -> [[UInt8]] {
        var backgrounds: [[UInt8]] = []
        var texts: [[UInt8]] = []
        for (offset, name) in DeskConfiguration.displayCells.enumerated() {
            let cell = status.cells[name] ?? DisplayCell()
            let x = UInt16(name.hasPrefix("a") ? 0 : 80)
            let y = UInt16((Int(name.dropFirst()) ?? 1) - 1) * 20
            backgrounds.append(rectangle(UInt8(offset), x: x, y: y, width: 80, height: 20, color: rgb565(cell.background ?? .off)))
            let text = ascii(cell.text).prefix(cellLength)
            let textX = x + UInt16((cellLength - text.count) * 4)
            texts.append(self.text(UInt8(8 + offset), x: textX, y: y + 2, color: rgb565(cell.foreground), String(decoding: text, as: UTF8.self)))
        }
        return backgrounds + texts
    }

    private static func rgb565(_ color: LightColor) -> UInt16 {
        UInt16(color.red >> 3) << 11 | UInt16(color.green >> 2) << 5 | UInt16(color.blue >> 3)
    }

    /// Só ASCII imprimível, sem acentos.
    private static func ascii(_ string: String) -> [UInt8] {
        string.applyingTransform(.stripDiacritics, reverse: false)?.unicodeScalars.filter { (0x20...0x7E).contains($0.value) }.map { UInt8($0.value) } ?? []
    }

    /// Camada de texto ASCII (tipo 4): X e Y nos bytes 8 a 11, cor RGB565 nos bytes 12 e 13, texto terminado em zero a partir do byte 20. Os bytes 1 a 7 copiam os do driver da Sayo.
    private static func text(_ index: UInt8, x: UInt16, y: UInt16, color: UInt16, _ string: String) -> [UInt8] {
        layer(index, [4, 0, 0, 0, 0, 1, 7, 0] + le(x) + le(y) + le(color) + [UInt8](repeating: 0, count: 6) + ascii(string).prefix(lineLength))
    }

    /// Retângulo de cor sólida (tipo 1): largura e altura nos bytes 4 a 7, X e Y nos bytes 8 a 11, cor nos bytes 12 e 13.
    private static func rectangle(_ index: UInt8, x: UInt16, y: UInt16, width: UInt16, height: UInt16, color: UInt16) -> [UInt8] {
        layer(index, [1, 0, 0, 0] + le(width) + le(height) + le(x) + le(y) + le(color))
    }

    /// Comando de escrita de camada: tamanho 60, tela principal, índice e 56 bytes de dados.
    private static func layer(_ index: UInt8, _ data: [UInt8]) -> [UInt8] {
        [60, 0, mainScreen, index] + data + [UInt8](repeating: 0, count: 56 - data.count)
    }

    private static func le(_ value: UInt16) -> [UInt8] { [UInt8(value & 0xFF), UInt8(value >> 8)] }
}
