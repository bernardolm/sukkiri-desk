import AppKit
import Carbon.HIToolbox

/// Tecla com modificadores, no formato do YAML: modificadores opcionais e uma tecla, separados por "+" (ex.: `f18`, `ctrl+opt+k`, `cmd+shift+]`).
struct KeyShortcut: Hashable, Sendable {
    let keyCode: UInt32
    /// Modificadores no formato do Carbon (`cmdKey`, `optionKey`...).
    let modifiers: UInt32
    /// Tecla no formato do teclado USB (página de uso 0x07), para configurar dispositivos que enviam o atalho.
    let hidUsage: UInt8

    init?(_ text: String) {
        var parts = text.lowercased().split(separator: "+").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let key = parts.popLast(), let code = Self.keyCodes[key], let usage = Self.hidUsages[key] else { return nil }
        var modifiers = 0
        for part in parts {
            switch part {
            case "cmd", "command": modifiers |= cmdKey
            case "ctrl", "control": modifiers |= controlKey
            case "opt", "option", "alt": modifiers |= optionKey
            case "shift": modifiers |= shiftKey
            default: return nil
            }
        }
        keyCode = UInt32(code)
        self.modifiers = UInt32(modifiers)
        hidUsage = usage
    }

    /// Modificadores no formato do teclado USB: Control 0x01, Shift 0x02, Option 0x04, Command 0x08.
    var hidModifiers: UInt8 {
        var bits: UInt8 = 0
        if modifiers & UInt32(controlKey) != 0 { bits |= 0x01 }
        if modifiers & UInt32(shiftKey) != 0 { bits |= 0x02 }
        if modifiers & UInt32(optionKey) != 0 { bits |= 0x04 }
        if modifiers & UInt32(cmdKey) != 0 { bits |= 0x08 }
        return bits
    }

    /// Modificadores no formato dos eventos de teclado do Quartz, para enviar o atalho a outro app.
    var eventFlags: CGEventFlags {
        var flags: CGEventFlags = []
        if modifiers & UInt32(cmdKey) != 0 { flags.insert(.maskCommand) }
        if modifiers & UInt32(controlKey) != 0 { flags.insert(.maskControl) }
        if modifiers & UInt32(optionKey) != 0 { flags.insert(.maskAlternate) }
        if modifiers & UInt32(shiftKey) != 0 { flags.insert(.maskShift) }
        return flags
    }

    /// Envia o atalho ao processo (tecla pressionada e solta). Exige a permissão de Acessibilidade. A fonte de eventos própria evita misturar os modificadores que o dispositivo ainda estiver segurando.
    func send(to pid: pid_t) {
        let source = CGEventSource(stateID: .privateState)
        for isDown in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(keyCode), keyDown: isDown) else { continue }
            event.flags = eventFlags
            event.postToPid(pid)
        }
    }

    private static let hidUsages: [String: UInt8] = {
        var table: [String: UInt8] = [
            "0": 0x27, "return": 0x28, "esc": 0x29, "escape": 0x29, "delete": 0x2A, "tab": 0x2B, "space": 0x2C,
            "-": 0x2D, "=": 0x2E, "[": 0x2F, "]": 0x30, "\\": 0x31, ";": 0x33, "'": 0x34, "`": 0x35, ",": 0x36, ".": 0x37, "/": 0x38,
            "home": 0x4A, "pageup": 0x4B, "forwarddelete": 0x4C, "end": 0x4D, "pagedown": 0x4E,
            "right": 0x4F, "left": 0x50, "down": 0x51, "up": 0x52,
        ]
        for (offset, letter) in "abcdefghijklmnopqrstuvwxyz".enumerated() { table[String(letter)] = UInt8(0x04 + offset) }
        for digit in 1...9 { table[String(digit)] = UInt8(0x1E + digit - 1) }
        for number in 1...12 { table["f\(number)"] = UInt8(0x3A + number - 1) }
        for number in 13...20 { table["f\(number)"] = UInt8(0x68 + number - 13) }
        return table
    }()

    private static let keyCodes: [String: Int] = [
        "f1": kVK_F1, "f2": kVK_F2, "f3": kVK_F3, "f4": kVK_F4, "f5": kVK_F5,
        "f6": kVK_F6, "f7": kVK_F7, "f8": kVK_F8, "f9": kVK_F9, "f10": kVK_F10,
        "f11": kVK_F11, "f12": kVK_F12, "f13": kVK_F13, "f14": kVK_F14, "f15": kVK_F15,
        "f16": kVK_F16, "f17": kVK_F17, "f18": kVK_F18, "f19": kVK_F19, "f20": kVK_F20,
        "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D, "e": kVK_ANSI_E,
        "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H, "i": kVK_ANSI_I, "j": kVK_ANSI_J,
        "k": kVK_ANSI_K, "l": kVK_ANSI_L, "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O,
        "p": kVK_ANSI_P, "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
        "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X, "y": kVK_ANSI_Y,
        "z": kVK_ANSI_Z,
        "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3, "4": kVK_ANSI_4,
        "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8, "9": kVK_ANSI_9,
        "tab": kVK_Tab, "space": kVK_Space, "return": kVK_Return, "esc": kVK_Escape, "escape": kVK_Escape,
        "delete": kVK_Delete, "forwarddelete": kVK_ForwardDelete,
        "left": kVK_LeftArrow, "right": kVK_RightArrow, "up": kVK_UpArrow, "down": kVK_DownArrow,
        "pageup": kVK_PageUp, "pagedown": kVK_PageDown, "home": kVK_Home, "end": kVK_End,
        "[": kVK_ANSI_LeftBracket, "]": kVK_ANSI_RightBracket, "-": kVK_ANSI_Minus, "=": kVK_ANSI_Equal,
        ",": kVK_ANSI_Comma, ".": kVK_ANSI_Period, "/": kVK_ANSI_Slash, ";": kVK_ANSI_Semicolon,
        "'": kVK_ANSI_Quote, "`": kVK_ANSI_Grave, "\\": kVK_ANSI_Backslash,
    ]
}

/// Atalhos globais pelo Carbon (`RegisterEventHotKey`): API pública, que não exige permissão e consome a tecla, sem ela chegar ao app em uso.
@MainActor
final class HotKeyCenter {
    static let shared = HotKeyCenter()
    private var actions: [UInt32: @MainActor () -> Void] = [:]
    private var references: [EventHotKeyRef] = []
    private var nextID: UInt32 = 1
    private var eventHandler: EventHandlerRef?

    private init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            guard status == noErr else { return status }
            // O Carbon entrega os eventos de atalho na thread principal.
            MainActor.assumeIsolated { HotKeyCenter.shared.fire(hotKeyID.id) }
            return noErr
        }, 1, &spec, nil, &eventHandler)
    }

    /// Retorna false se o atalho não pôde ser registrado (por exemplo, já usado por outro app).
    func register(_ shortcut: KeyShortcut, action: @escaping @MainActor () -> Void) -> Bool {
        let id = EventHotKeyID(signature: OSType(0x534B_4B44), id: nextID) // "SKKD"
        var reference: EventHotKeyRef?
        guard RegisterEventHotKey(shortcut.keyCode, shortcut.modifiers, id, GetApplicationEventTarget(), 0, &reference) == noErr, let reference else { return false }
        actions[nextID] = action
        references.append(reference)
        nextID += 1
        return true
    }

    func unregisterAll() {
        references.forEach { UnregisterEventHotKey($0) }
        references.removeAll()
        actions.removeAll()
    }

    private func fire(_ id: UInt32) { actions[id]?() }
}
