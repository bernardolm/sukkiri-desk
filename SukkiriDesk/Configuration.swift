import AppKit

enum ConfigurationError: LocalizedError {
    case invalidLine(String)
    case invalidShortcut(String)
    case noGroups

    var errorDescription: String? {
        switch self {
        case .invalidLine(let line): "Linha YAML não reconhecida: \(line)"
        case .invalidShortcut(let line): "Atalho não reconhecido: \(line)"
        case .noGroups: "A configuração não contém grupos."
        }
    }
}

@MainActor
enum ConfigurationLoader {
    /// Texto do YAML lido ou gravado por último pelo próprio app, para o recarregamento automático ignorar as gravações do app.
    static var lastKnownText: String?

    static func applicationConfigurationURL() throws -> URL {
        let directory = FileManager.default.homeDirectoryForCurrentUser.appending(path: ".sukkiri", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appending(path: "config.yaml")
    }

    static func installDefaultConfigurationIfNeeded() throws -> URL {
        let destination = try applicationConfigurationURL()
        guard !FileManager.default.fileExists(atPath: destination.path()) else { return destination }
        guard let source = Bundle.main.url(forResource: "config", withExtension: "yaml") else {
            fatalError("config.yaml não foi incluído no app.")
        }
        try FileManager.default.copyItem(at: source, to: destination)
        return destination
    }

    static func load(from url: URL) throws -> DeskConfiguration {
        let source = try String(contentsOf: url, encoding: .utf8)
        lastKnownText = source
        var placement = BarPlacement(position: .left, margin: 4, offset: nil)
        // Sem a chave behavior (ou com valor inválido), a barra fica sempre visível.
        var behavior: BarBehavior = .floating
        var width = 40.0
        var gap = 0.0
        var groups: [AppGroup] = []
        var groupID: String?
        var groupName: String?
        var groupIcon: String?
        var groupColor: GroupColor?
        var apps: [DeskApp] = []
        var isInApps = false
        var appName: String?
        var appBundle: String?
        var controls = ControlsConfiguration()
        var isInControls = false
        var display: [String: DisplayWidget]?
        var isInDisplay = false
        /// Bloco dentro de `controls` (`toggle-app` ou `apps`), com o recuo da linha que o abriu.
        var controlBlock: (name: String, indent: Int)?
        var controlApp: String?

        func shortcut(_ text: String, in line: String) throws -> KeyShortcut {
            guard let shortcut = KeyShortcut(text) else { throw ConfigurationError.invalidShortcut(line) }
            return shortcut
        }

        func finishApp() {
            if let appBundle { apps.append(DeskApp(name: appName ?? displayName(for: appBundle), bundleIdentifier: appBundle)) }
            appName = nil; appBundle = nil
        }
        func finishGroup() {
            finishApp()
            if let groupID, let groupName {
                // Sem `color`, cada grupo pega a próxima cor da lista, para grupos vizinhos ficarem diferentes.
                let color = groupColor ?? GroupColor.allCases[groups.count % GroupColor.allCases.count]
                groups.append(AppGroup(id: groupID, name: groupName, icon: groupIcon ?? "square.grid.2x2", color: color, apps: apps))
            }
            groupID = nil; groupName = nil; groupIcon = nil; groupColor = nil; apps = []; isInApps = false
        }

        for raw in source.split(whereSeparator: \.isNewline) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty, !line.hasPrefix("#") else { continue }
            // A seção `controls` vai até a próxima chave de topo (sem recuo).
            if !raw.hasPrefix(" ") && !raw.hasPrefix("\t") {
                isInControls = line == "controls:"
                isInDisplay = line == "display:"
                controlBlock = nil
                controlApp = nil
                if isInControls { continue }
                if isInDisplay { display = [:]; continue }
            }
            // Seção `display`: cada linha é uma célula do visor e o widget dela (ex.: `a1: app`).
            if isInDisplay {
                guard let colon = line.firstIndex(of: ":") else { throw ConfigurationError.invalidLine(line) }
                let cell = String(line[..<colon]).trimmingCharacters(in: .whitespaces)
                guard DeskConfiguration.displayCells.contains(cell), let widget = DisplayWidget(rawValue: value(after: String(line[...colon]), in: line)) else { throw ConfigurationError.invalidLine(line) }
                display?[cell] = widget
                continue
            }
            if isInControls {
                let indent = raw.prefix { $0 == " " }.count
                if let block = controlBlock, indent <= block.indent { controlBlock = nil; controlApp = nil }
                guard let colon = line.firstIndex(of: ":") else { throw ConfigurationError.invalidLine(line) }
                let key = String(line[..<colon]).trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
                let text = value(after: String(line[...colon]), in: line)
                let command = DeskCommand(rawValue: key)
                switch controlBlock?.name {
                case nil:
                    if text.isEmpty && (key == "toggle-app" || key == "apps" || key == "light") {
                        controlBlock = (key, indent)
                    } else if key == "light-brightness" {
                        guard let percent = Double(text), (0...100).contains(percent) else { throw ConfigurationError.invalidLine(line) }
                        controls.lightBrightness = percent / 100
                    } else if let command {
                        controls.shortcuts[command] = try shortcut(text, in: line)
                    } else { throw ConfigurationError.invalidLine(line) }
                case "toggle-app":
                    guard let command, command.isButton, !text.isEmpty else { throw ConfigurationError.invalidLine(line) }
                    controls.toggleApps[command] = text
                case "light":
                    guard let command, command.isButton, let color = LightColor(hex: text) else { throw ConfigurationError.invalidLine(line) }
                    controls.lightColors[command] = color
                default:
                    // Em `apps`, cada bundle identifier abre um bloco com os atalhos daquele app.
                    if text.isEmpty {
                        controlApp = key
                    } else if let controlApp, let command, command.sendsShortcut {
                        controls.apps[controlApp, default: [:]][command] = try shortcut(text, in: line)
                    } else { throw ConfigurationError.invalidLine(line) }
                }
                continue
            }
            if line.hasPrefix("position:") {
                placement.position = BarPosition(rawValue: value(after: "position:", in: line)) ?? .left
            } else if line.hasPrefix("margin:") {
                placement.margin = max(0, Double(value(after: "margin:", in: line)) ?? 4)
            } else if line.hasPrefix("offset:") {
                placement.offset = Double(value(after: "offset:", in: line))
            } else if line.hasPrefix("gap:") {
                gap = min(40, max(0, Double(value(after: "gap:", in: line)) ?? 0))
            } else if line.hasPrefix("width:") {
                width = min(120, max(24, Double(value(after: "width:", in: line)) ?? 40))
            } else if line.hasPrefix("behavior:") {
                behavior = BarBehavior(rawValue: value(after: "behavior:", in: line)) ?? .floating
            } else if line.hasPrefix("- id:") {
                finishGroup(); groupID = value(after: "- id:", in: line)
            } else if line.hasPrefix("name:") && groupID != nil && !isInApps {
                groupName = value(after: "name:", in: line)
            } else if line.hasPrefix("icon:") && groupID != nil && !isInApps {
                groupIcon = value(after: "icon:", in: line)
            } else if line.hasPrefix("color:") && groupID != nil && !isInApps {
                groupColor = GroupColor(rawValue: value(after: "color:", in: line))
            } else if line.hasPrefix("- app:") {
                finishApp(); appName = value(after: "- app:", in: line)
            } else if line.hasPrefix("- bundle:") {
                finishApp(); appBundle = value(after: "- bundle:", in: line)
            } else if line.hasPrefix("- ") && isInApps && !line.contains(":") {
                finishApp(); appBundle = value(after: "- ", in: line)
            } else if line.hasPrefix("app:") && isInApps {
                appName = value(after: "app:", in: line)
            } else if line.hasPrefix("bundle:") && isInApps {
                appBundle = value(after: "bundle:", in: line)
            } else if line == "apps:" && groupID != nil {
                isInApps = true
            } else if line == "groups:" {
                continue
            } else { throw ConfigurationError.invalidLine(line) }
        }
        finishGroup()
        guard !groups.isEmpty else { throw ConfigurationError.noGroups }
        return DeskConfiguration(placement: placement, behavior: behavior, width: width, gap: gap, groups: groups, controls: controls, display: display ?? DeskConfiguration.defaultDisplay)
    }

    /// Grava a posição da barra no YAML, trocando só as chaves de topo e preservando o resto do arquivo.
    static func save(_ placement: BarPlacement, to url: URL) throws {
        var values: [(key: String, value: String)] = [
            ("position", placement.position.rawValue),
            ("margin", format(placement.margin)),
        ]
        if let offset = placement.offset { values.append(("offset", format(offset))) }

        var lines = try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
        for (key, value) in values {
            if let index = lines.firstIndex(where: { $0.hasPrefix("\(key):") }) {
                lines[index] = "\(key): \(value)"
            } else {
                lines.insert("\(key): \(value)", at: lines.firstIndex(of: "groups:") ?? 0)
            }
        }
        try write(lines.joined(separator: "\n"), to: url)
    }

    /// Move o app para o fim da lista `apps` do grupo de destino, editando só as linhas do app e preservando o resto do arquivo.
    /// Remove o app do YAML (a linha dele), preservando o resto do arquivo.
    static func removeApp(_ bundleIdentifier: String, in url: URL) throws {
        try moveApp(bundleIdentifier, toGroup: nil, in: url)
    }

    /// Com `groupID` nil, só remove o app.
    static func moveApp(_ bundleIdentifier: String, toGroup groupID: String?, in url: URL) throws {
        var lines = try String(contentsOf: url, encoding: .utf8).components(separatedBy: "\n")
        func trimmed(_ index: Int) -> String { lines[index].trimmingCharacters(in: .whitespaces) }
        func indent(_ index: Int) -> Int { lines[index].prefix { $0 == " " }.count }

        // Remove o item do app, no formato curto (`- bundle`) ou nos antigos (`- bundle: x` ou `- app:` + `bundle:`).
        if let index = lines.indices.first(where: { trimmed($0) == "- \(bundleIdentifier)" || trimmed($0) == "- bundle: \(bundleIdentifier)" }) {
            lines.remove(at: index)
        } else if let bundleLine = lines.indices.first(where: { trimmed($0) == "bundle: \(bundleIdentifier)" }),
                  bundleLine > 0, trimmed(bundleLine - 1).hasPrefix("- app:") {
            lines.removeSubrange((bundleLine - 1)...bundleLine)
        }

        guard let groupID else {
            try write(lines.joined(separator: "\n"), to: url)
            return
        }
        guard let groupLine = lines.indices.first(where: { trimmed($0) == "- id: \(groupID)" }) else { return }
        let groupEnd = lines.indices.dropFirst(groupLine + 1).first { !trimmed($0).isEmpty && indent($0) <= indent(groupLine) } ?? lines.endIndex
        if let appsLine = (groupLine..<groupEnd).first(where: { trimmed($0) == "apps:" }) {
            var insertAt = groupEnd
            while insertAt > appsLine + 1 && trimmed(insertAt - 1).isEmpty { insertAt -= 1 }
            lines.insert(String(repeating: " ", count: indent(appsLine) + 2) + "- \(bundleIdentifier)", at: insertAt)
        } else {
            let base = String(repeating: " ", count: indent(groupLine) + 2)
            lines.insert(contentsOf: [base + "apps:", base + "  - \(bundleIdentifier)"], at: groupEnd)
        }
        try write(lines.joined(separator: "\n"), to: url)
    }

    /// Nome que o Finder mostra para o app instalado (nome do arquivo, localizado e sem ".app").
    static func displayName(for bundleIdentifier: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else { return bundleIdentifier }
        let name = FileManager.default.displayName(atPath: url.path)
        return name.hasSuffix(".app") ? String(name.dropLast(4)) : name
    }

    private static func write(_ text: String, to url: URL) throws {
        try text.write(to: url, atomically: true, encoding: .utf8)
        lastKnownText = text
    }

    private static func format(_ number: Double) -> String { String(Int(number.rounded())) }

    private static func value(after prefix: String, in line: String) -> String {
        line.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
    }
}

/// Observa o YAML e avisa quando ele muda, inclusive quando o editor salva trocando o arquivo (gravação atômica).
@MainActor
final class ConfigurationWatcher {
    private let url: URL
    private let onChange: () -> Void
    private var source: DispatchSourceFileSystemObject?
    private var pending: DispatchWorkItem?

    init(url: URL, onChange: @escaping () -> Void) {
        self.url = url
        self.onChange = onChange
        arm()
    }

    private func arm() {
        source?.cancel()
        source = nil
        let descriptor = open(url.path, O_EVTONLY)
        guard descriptor >= 0 else {
            // O arquivo pode estar sendo trocado neste instante: tenta de novo logo em seguida.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in MainActor.assumeIsolated { self?.arm() } }
            return
        }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: descriptor, eventMask: [.write, .extend, .delete, .rename], queue: .main)
        source.setEventHandler { [weak self, weak source] in
            MainActor.assumeIsolated {
                guard let self, let source else { return }
                if !source.data.isDisjoint(with: [.delete, .rename]) { self.arm() }
                self.scheduleChange()
            }
        }
        source.setCancelHandler { close(descriptor) }
        source.resume()
        self.source = source
    }

    /// Junta as várias notificações de um mesmo salvamento numa só.
    private func scheduleChange() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.onChange() } }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
    }
}
