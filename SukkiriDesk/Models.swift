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
    var groups: [AppGroup]
}

struct AppGroup: Identifiable, Sendable {
    let id: String
    let name: String
    let icon: String
    var apps: [DeskApp]
}

struct DeskApp: Identifiable, Sendable {
    let name: String
    let bundleIdentifier: String
    var id: String { bundleIdentifier }
}
