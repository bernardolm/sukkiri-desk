import CoreAudio
import Foundation

/// Mudo do microfone pelo CoreAudio (API pública, que não exige a permissão de Microfone nem a de Acessibilidade). Age no dispositivo de entrada padrão do sistema (Ajustes do Sistema > Som > Entrada) no momento do toque.
enum Microphone {
    /// Liga ou desliga o mudo. Retorna o novo estado (true = mudo), ou nil se não houver microfone ou ele não aceitar mudo nem volume.
    @discardableResult
    static func toggleMute() -> Bool? {
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard let device: AudioObjectID = value(system, address(kAudioHardwarePropertyDefaultInputDevice, scope: kAudioObjectPropertyScopeGlobal)), device != kAudioObjectUnknown else {
            NSLog("Sem microfone padrão para pôr no mudo")
            return nil
        }
        let mute = address(kAudioDevicePropertyMute)
        if isSettable(device, mute), let current: UInt32 = value(device, mute) {
            let muted: UInt32 = current == 0 ? 1 : 0
            return set(device, mute, to: muted) ? muted == 1 : nil
        }
        // Sem a propriedade de mudo, o volume de entrada vai a zero e, ao sair do mudo, volta ao de antes (guardado por dispositivo, para sobreviver a um reinício do app).
        let main = address(kAudioDevicePropertyVolumeScalar)
        let channels = isSettable(device, main) ? [main] : Array((1...32).lazy.map { address(kAudioDevicePropertyVolumeScalar, element: $0) }.prefix { isSettable(device, $0) })
        guard !channels.isEmpty else {
            NSLog("O microfone padrão não aceita mudo nem volume")
            return nil
        }
        let volumes = channels.compactMap { value(device, $0) as Float32? }
        let isMuted = volumes.allSatisfy { $0 == 0 }
        let key = "microphoneVolume." + (uid(of: device) ?? String(device))
        if isMuted {
            let saved = UserDefaults.standard.object(forKey: key) as? Float32 ?? 1
            channels.forEach { set(device, $0, to: saved) }
        } else {
            UserDefaults.standard.set(volumes.max() ?? 1, forKey: key)
            channels.forEach { set(device, $0, to: Float32(0)) }
        }
        return !isMuted
    }

    private static func address(_ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeInput, element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
    }

    private static func isSettable(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress) -> Bool {
        var address = address
        var settable: DarwinBoolean = false
        return AudioObjectHasProperty(object, &address) && AudioObjectIsPropertySettable(object, &address, &settable) == noErr && settable.boolValue
    }

    private static func value<T: Numeric & BitwiseCopyable>(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress) -> T? {
        var address = address
        var value: T = 0
        var size = UInt32(MemoryLayout<T>.size)
        return AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    @discardableResult
    private static func set<T: Numeric & BitwiseCopyable>(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress, to value: T) -> Bool {
        var address = address
        var value = value
        return AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<T>.size), &value) == noErr
    }

    private static func uid(of device: AudioObjectID) -> String? {
        var address = address(kAudioDevicePropertyDeviceUID, scope: kAudioObjectPropertyScopeGlobal)
        var uid: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &uid) == noErr, let uid else { return nil }
        return uid.takeRetainedValue() as String
    }
}
