import AppKit
import SwiftUI

@MainActor
final class BarState: ObservableObject {
    @Published var selectedGroupID: String?
    @Published var position: BarPosition

    init(position: BarPosition) { self.position = position }
}

struct BarView: View {
    let configuration: DeskConfiguration
    @ObservedObject var runningApplications: RunningApplications
    @ObservedObject var state: BarState
    let onLayoutChange: @MainActor @Sendable () -> Void
    @State private var groupCenters: [String: CGFloat] = [:]
    @State private var railLength: CGFloat = 0
    @State private var stripLength: CGFloat = 0

    private var isVertical: Bool { state.position == .left || state.position == .right }

    /// Só os apps do YAML aparecem; grupos sem apps ficam fora do trilho.
    private var groups: [AppGroup] { configuration.groups.filter { !$0.apps.isEmpty } }

    var body: some View {
        GlassEffectContainer(spacing: 6) {
            stack(spacing: 6, crossAlignment: .leading) {
                if state.position == .right || state.position == .bottom { strip }
                rail
                if state.position == .left || state.position == .top { strip }
            }
        }
        .fixedSize()
        .onChange(of: runningApplications.bundleIdentifiers) { _, _ in requestLayout() }
        .onChange(of: state.selectedGroupID) { _, _ in requestLayout() }
        .onChange(of: state.position) { _, _ in requestLayout() }
        .onChange(of: railLength) { _, _ in requestLayout() }
        .onChange(of: stripLength) { _, _ in requestLayout() }
    }

    /// Trilho com os ícones dos grupos e, abaixo de cada um, os apps abertos do grupo.
    private var rail: some View {
        stack(spacing: 10, crossAlignment: .center, along: true) {
            ForEach(groups) { group in
                GroupRailView(group: group, isSelected: state.selectedGroupID == group.id, isVertical: isVertical, runningApplications: runningApplications) {
                    state.selectedGroupID = state.selectedGroupID == group.id ? nil : group.id
                } onCenterChange: { groupCenters[group.id] = $0 }
            }
        }
        .padding(5)
        .glassEffect(.regular, in: .rect(cornerRadius: 14))
        .coordinateSpace(.named("rail"))
        .onGeometryChange(for: CGFloat.self) { [isVertical] in isVertical ? $0.size.height : $0.size.width } action: { railLength = $0 }
    }

    /// Faixa perpendicular ao trilho com os apps ainda fechados do grupo selecionado.
    @ViewBuilder private var strip: some View {
        if let group = groups.first(where: { $0.id == state.selectedGroupID }) {
            ClosedAppsView(group: group, isVertical: !isVertical, runningApplications: runningApplications)
                .padding(5)
                .glassEffect(.regular, in: .rect(cornerRadius: 14))
                .onGeometryChange(for: CGFloat.self) { [isVertical] in isVertical ? $0.size.height : $0.size.width } action: { stripLength = $0 }
                .padding(isVertical ? .top : .leading, stripOffset(for: group))
        }
    }

    private func stripOffset(for group: AppGroup) -> CGFloat {
        let center = groupCenters[group.id] ?? 0
        return max(0, min(center - stripLength / 2, railLength - stripLength))
    }

    /// Empilha na direção do trilho (along) ou na direção perpendicular a ele.
    @ViewBuilder private func stack<Content: View>(spacing: CGFloat, crossAlignment: Alignment, along: Bool = false, @ViewBuilder content: () -> Content) -> some View {
        if isVertical == along {
            VStack(alignment: crossAlignment.horizontal, spacing: spacing, content: content)
        } else {
            HStack(alignment: crossAlignment == .center ? .center : .top, spacing: spacing, content: content)
        }
    }

    private func requestLayout() {
        let action = onLayoutChange
        Task { @MainActor in action() }
    }
}

private struct GroupRailView: View {
    let group: AppGroup
    let isSelected: Bool
    let isVertical: Bool
    @ObservedObject var runningApplications: RunningApplications
    let select: () -> Void
    let onCenterChange: (CGFloat) -> Void

    var body: some View {
        let layout = isVertical ? AnyLayout(VStackLayout(spacing: 2)) : AnyLayout(HStackLayout(spacing: 2))
        let running = group.apps.filter(runningApplications.isRunning)
        layout {
            Button(action: select) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .medium))
                    .frame(width: 32, height: 32)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .background(isSelected ? Color.accentColor.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 8))
            .background(HoverTracker(text: group.name, inStrip: false))
            .onGeometryChange(for: CGFloat.self) { proxy in
                let frame = proxy.frame(in: .named("rail"))
                return isVertical ? frame.midY : frame.midX
            } action: { onCenterChange($0) }

            ForEach(running) { app in
                AppIconButton(app: app, inStrip: false, runningApplications: runningApplications)
            }
        }
        // Fundo comum ao ícone do grupo e aos seus apps abertos, para deixar claro a qual grupo cada app pertence.
        .padding(running.isEmpty ? 0 : 3)
        .background {
            if !running.isEmpty { RoundedRectangle(cornerRadius: 10).fill(.quaternary) }
        }
    }

    private var symbol: String {
        NSImage(systemSymbolName: group.icon, accessibilityDescription: nil) == nil ? "square.grid.2x2" : group.icon
    }
}

private struct ClosedAppsView: View {
    let group: AppGroup
    let isVertical: Bool
    @ObservedObject var runningApplications: RunningApplications

    var body: some View {
        let closed = group.apps.filter { !runningApplications.isRunning($0) }
        let layout = isVertical ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        if closed.isEmpty {
            Text("Todos os apps de \(group.name) estão abertos")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(height: 34)
                .padding(.horizontal, 6)
        } else {
            layout {
                ForEach(closed) { app in
                    AppIconButton(app: app, inStrip: true, runningApplications: runningApplications)
                }
            }
        }
    }
}

private struct AppIconButton: View {
    let app: DeskApp
    let inStrip: Bool
    @ObservedObject var runningApplications: RunningApplications

    var body: some View {
        Button { runningApplications.openOrActivate(app) } label: {
            Image(nsImage: runningApplications.icon(for: app))
                .resizable().interpolation(.high)
                .frame(width: 28, height: 28).frame(width: 34, height: 34)
        }
        .buttonStyle(.borderless)
        .disabled(NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) == nil)
        .background(HoverTracker(text: app.name, inStrip: inStrip))
    }
}

// MARK: - Rótulo ao passar o mouse

/// O tooltip padrão (`.help`) não aparece enquanto outro app está ativo, e a barra nunca fica ativa. Por isso o rótulo é uma janela própria, acionada por uma área de rastreamento que funciona sempre.
@MainActor
final class HoverLabel {
    static let shared = HoverLabel()
    var position: BarPosition = .left
    private let panel: NSPanel
    private let host = NSHostingView(rootView: HoverLabelView(text: ""))

    private init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
        panel.contentView = host
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    /// Itens do trilho ganham o rótulo do lado oposto à borda; itens da faixa, acima (faixa horizontal) ou à direita (faixa vertical).
    func show(_ text: String, for anchor: NSRect, inStrip: Bool) {
        host.rootView = HoverLabelView(text: text)
        let size = host.fittingSize
        let gap: CGFloat = 6
        let side: BarPosition = if inStrip {
            position == .left || position == .right ? .top : .right
        } else {
            switch position { case .left: .right; case .right: .left; case .top: .bottom; case .bottom: .top }
        }
        let origin: NSPoint = switch side {
        case .right: .init(x: anchor.maxX + gap, y: anchor.midY - size.height / 2)
        case .left: .init(x: anchor.minX - gap - size.width, y: anchor.midY - size.height / 2)
        case .top: .init(x: anchor.midX - size.width / 2, y: anchor.maxY + gap)
        case .bottom: .init(x: anchor.midX - size.width / 2, y: anchor.minY - gap - size.height)
        }
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
    }

    func hide() { panel.orderOut(nil) }
}

private struct HoverLabelView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.callout)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .glassEffect(.regular, in: .capsule)
            .fixedSize()
    }
}

private struct HoverTracker: NSViewRepresentable {
    let text: String
    let inStrip: Bool

    func makeNSView(context: Context) -> TrackingView { TrackingView() }

    func updateNSView(_ view: TrackingView, context: Context) {
        view.text = text
        view.inStrip = inStrip
    }

    static func dismantleNSView(_ view: TrackingView, coordinator: ()) {
        if view.isHovered { HoverLabel.shared.hide() }
    }
}

private final class TrackingView: NSView {
    var text = ""
    var inStrip = false
    private(set) var isHovered = false

    /// Não intercepta cliques: só observa a entrada e a saída do mouse.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseEntered(with event: NSEvent) {
        guard let window else { return }
        isHovered = true
        HoverLabel.shared.show(text, for: window.convertToScreen(convert(bounds, to: nil)), inStrip: inStrip)
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        HoverLabel.shared.hide()
    }
}
