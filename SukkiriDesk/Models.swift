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
