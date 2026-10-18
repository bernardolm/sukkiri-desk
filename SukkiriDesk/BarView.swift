import AppKit
import SwiftUI

@MainActor
final class BarState: ObservableObject {
    @Published var selectedGroupID: String?
    @Published var position: BarPosition
    @Published private(set) var groups: [AppGroup]

    init(position: BarPosition, groups: [AppGroup]) {
        self.position = position
        self.groups = groups
    }

    /// Tira o app da barra (de qualquer grupo). Retorna false se ele não estava em nenhum.
    func remove(_ bundleIdentifier: String) -> Bool {
        guard let group = groups.firstIndex(where: { $0.apps.contains { $0.bundleIdentifier == bundleIdentifier } }) else { return false }
        groups[group].apps.removeAll { $0.bundleIdentifier == bundleIdentifier }
        if selectedGroupID == groups[group].id && groups[group].apps.isEmpty { selectedGroupID = nil }
        return true
    }

    /// Tira o app do grupo atual e o põe no fim do grupo de destino. Retorna false se nada mudou.
    func move(_ bundleIdentifier: String, to groupID: String) -> Bool {
        guard let source = groups.firstIndex(where: { $0.apps.contains { $0.bundleIdentifier == bundleIdentifier } }),
              let target = groups.firstIndex(where: { $0.id == groupID }),
              source != target,
              let index = groups[source].apps.firstIndex(where: { $0.bundleIdentifier == bundleIdentifier }) else { return false }
        let app = groups[source].apps.remove(at: index)
        groups[target].apps.append(app)
        return true
    }
}

/// Troca um app de grupo (bundle identifier, id do grupo de destino) ou o remove da barra, gravando no YAML. Sempre igual para o SwiftUI, porque as ações não mudam durante a vida da barra.
struct MoveAppAction: Equatable {
    var perform: @MainActor (String, String) -> Void = { _, _ in }
    var remove: @MainActor (String) -> Void = { _ in }
    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

extension EnvironmentValues {
    @Entry var moveApp = MoveAppAction()
}

struct BarView: View {
    @ObservedObject var runningApplications: RunningApplications
    @ObservedObject var state: BarState
    let onMoveApp: @MainActor (_ bundleIdentifier: String, _ groupID: String) -> Void
    let onRemoveApp: @MainActor (_ bundleIdentifier: String) -> Void
    let onLayoutChange: @MainActor @Sendable () -> Void
    @State private var groupCenters: [String: CGFloat] = [:]
    @State private var railLength: CGFloat = 0
    @State private var stripLength: CGFloat = 0

    private var isVertical: Bool { state.position == .left || state.position == .right }

    /// Só os apps do YAML aparecem; grupos sem apps ficam fora do trilho.
    private var groups: [AppGroup] { state.groups.filter { !$0.apps.isEmpty } }

    var body: some View {
        GlassEffectContainer(spacing: 6) {
            stack(spacing: 6, crossAlignment: .leading) {
                if state.position == .right || state.position == .bottom { strip }
                rail
                if state.position == .left || state.position == .top { strip }
            }
        }
        .fixedSize()
        .environmentObject(state)
        .environment(\.moveApp, MoveAppAction(perform: onMoveApp, remove: onRemoveApp))
        .onChange(of: runningApplications.bundleIdentifiers) { _, _ in requestLayout() }
        .onChange(of: state.selectedGroupID) { _, _ in requestLayout() }
        .onChange(of: state.position) { _, _ in requestLayout() }
        .onChange(of: state.groups.map(\.apps.count)) { _, _ in requestLayout() }
        .onChange(of: railLength) { _, _ in requestLayout() }
        .onChange(of: stripLength) { _, _ in requestLayout() }
    }

    /// Trilho com os ícones dos grupos e, abaixo de cada um, os apps abertos do grupo.
    private var rail: some View {
        stack(spacing: 10, crossAlignment: .center, along: true) {
            ForEach(groups) { group in
                GroupRailView(group: group, isSelected: state.selectedGroupID == group.id, isVertical: isVertical, runningApplications: runningApplications) {
                    state.selectedGroupID = state.selectedGroupID == group.id ? nil : group.id
                } onCenterChange: { groupCenters[group.id] = $0 } onDrop: { onMoveApp($0, group.id) }
            }
        }
        .padding(5)
        .background(WindowDragArea())
        .glassEffect(.regular, in: .rect(cornerRadius: 14))
        .coordinateSpace(.named("rail"))
        .onGeometryChange(for: CGFloat.self) { [isVertical] in isVertical ? $0.size.height : $0.size.width } action: { railLength = $0 }
    }

    /// Faixa perpendicular ao trilho com os apps ainda fechados do grupo selecionado.
    @ViewBuilder private var strip: some View {
        if let group = groups.first(where: { $0.id == state.selectedGroupID }) {
            ClosedAppsView(group: group, isVertical: !isVertical, runningApplications: runningApplications)
                .padding(5)
                .background(WindowDragArea())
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
    let onDrop: (String) -> Void
    @State private var isDropTarget = false

    var body: some View {
        let layout = isVertical ? AnyLayout(VStackLayout(spacing: 2)) : AnyLayout(HStackLayout(spacing: 2))
        let running = group.apps.filter(runningApplications.isRunning)
        let hasContour = !running.isEmpty || isDropTarget
        layout {
            Button(action: select) {
                Image(systemName: symbol)
                    // Cerca de 50% do ícone do app (28 pt), para o destaque ficar nos apps.
                    .font(.system(size: 11, weight: .medium))
                    .frame(width: 18, height: 18)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .background(isSelected ? Color.accentColor.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 5))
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
        .padding(hasContour ? 3 : 0)
        .background {
            if isDropTarget {
                RoundedRectangle(cornerRadius: 10).fill(Color.accentColor.opacity(0.25)).allowsHitTesting(false)
            } else if hasContour {
                RoundedRectangle(cornerRadius: 10).fill(.quaternary).allowsHitTesting(false)
            }
        }
        // Soltar o ícone de um app sobre o grupo (ícone ou contorno) troca o app de grupo.
        .dropDestination(for: String.self) { items, _ in
            guard let bundleIdentifier = items.first, !group.apps.contains(where: { $0.bundleIdentifier == bundleIdentifier }) else { return false }
            onDrop(bundleIdentifier)
            return true
        } isTargeted: { isDropTarget = $0 }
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
    @EnvironmentObject private var state: BarState
    @Environment(\.moveApp) private var moveApp

    /// Todos os grupos do YAML, inclusive os vazios que não aparecem no trilho, menos o grupo atual do app.
    private var otherGroups: [AppGroup] {
        state.groups.filter { group in !group.apps.contains { $0.bundleIdentifier == app.bundleIdentifier } }
    }

    var body: some View {
        let bundleIdentifier = app.bundleIdentifier
        let move = moveApp
        AppIconControl(
            image: runningApplications.icon(for: app),
            bundleIdentifier: bundleIdentifier,
            isEnabled: NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) != nil,
            moveTargets: otherGroups.map { ($0.id, $0.name, $0.icon) },
            open: { [runningApplications, app] in runningApplications.openOrActivate(app) },
            move: { move.perform(bundleIdentifier, $0) },
            remove: { move.remove(bundleIdentifier) }
        )
        .frame(width: 34, height: 34)
        .background(HoverTracker(text: app.name, inStrip: inStrip))
    }
}

// MARK: - Ícone de app em AppKit

/// O ícone do app é uma view do AppKit porque o painel nunca fica ativo: ela aceita o primeiro clique, inicia o arraste de troca de grupo e mostra o menu do botão direito sem depender do foco da janela, o que os gestos do SwiftUI não fazem nesse painel.
private struct AppIconControl: NSViewRepresentable {
    let image: NSImage
    let bundleIdentifier: String
    let isEnabled: Bool
    let moveTargets: [(id: String, name: String, icon: String)]
    let open: () -> Void
    let move: (String) -> Void
    let remove: () -> Void

    func makeNSView(context: Context) -> AppIconView { AppIconView() }

    func updateNSView(_ view: AppIconView, context: Context) {
        view.image = image
        view.bundleIdentifier = bundleIdentifier
        view.isEnabled = isEnabled
        view.moveTargets = moveTargets
        view.open = open
        view.move = move
        view.remove = remove
        view.needsDisplay = true
    }
}

private final class AppIconView: NSView, NSDraggingSource {
    var image = NSImage()
    var bundleIdentifier = ""
    var isEnabled = true
    var moveTargets: [(id: String, name: String, icon: String)] = []
    var open: () -> Void = {}
    var move: (String) -> Void = { _ in }
    var remove: () -> Void = {}
    private var mouseDownEvent: NSEvent?
    private var isPressed = false

    private var iconRect: NSRect { NSRect(x: (bounds.width - 28) / 2, y: (bounds.height - 28) / 2, width: 28, height: 28) }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        image.draw(in: iconRect, from: .zero, operation: .sourceOver, fraction: !isEnabled ? 0.35 : isPressed ? 0.6 : 1)
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownEvent = event
        isPressed = true
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        guard let down = mouseDownEvent else { return }
        let start = down.locationInWindow, current = event.locationInWindow
        guard hypot(current.x - start.x, current.y - start.y) > 4 else { return }
        mouseDownEvent = nil
        isPressed = false
        needsDisplay = true
        HoverLabel.shared.hide()
        let item = NSDraggingItem(pasteboardWriter: bundleIdentifier as NSString)
        item.setDraggingFrame(iconRect, contents: image)
        beginDraggingSession(with: [item], event: down, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        defer { mouseDownEvent = nil; isPressed = false; needsDisplay = true }
        guard mouseDownEvent != nil, isEnabled, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        open()
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .withinApplication ? .move : []
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        HoverLabel.shared.hide()
        let submenu = NSMenu()
        for target in moveTargets {
            let item = NSMenuItem(title: target.name, action: #selector(moveToGroup(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = target.id
            item.image = NSImage(systemSymbolName: target.icon, accessibilityDescription: nil)
            submenu.addItem(item)
        }
        let menu = NSMenu()
        let parent = NSMenuItem(title: "Mover para", action: nil, keyEquivalent: "")
        parent.submenu = submenu
        menu.addItem(parent)
        menu.addItem(.separator())
        let removeItem = NSMenuItem(title: "Remover da barra", action: #selector(removeFromBar), keyEquivalent: "")
        removeItem.target = self
        menu.addItem(removeItem)
        return menu
    }

    @objc private func removeFromBar() { remove() }

    @objc private func moveToGroup(_ sender: NSMenuItem) {
        if let groupID = sender.representedObject as? String { move(groupID) }
    }
}

/// Fundo do trilho e da faixa: arrastar por ele move a barra, mesmo com o painel inativo.
private struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> WindowDragView { WindowDragView() }
    func updateNSView(_ view: WindowDragView, context: Context) {}
}

private final class WindowDragView: NSView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { true }
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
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
