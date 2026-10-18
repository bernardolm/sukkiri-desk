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

    private var groups: [AppGroup] {
        let configured = Set(configuration.groups.flatMap(\.apps).map(\.bundleIdentifier))
        let ungrouped = runningApplications.regularApplications.filter { !configured.contains($0.bundleIdentifier) }
        guard !ungrouped.isEmpty else { return configuration.groups }
        return configuration.groups + [AppGroup(id: "em-execucao", name: "Em execução", icon: "ellipsis.circle", apps: ungrouped)]
    }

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
        stack(spacing: 4, crossAlignment: .center, along: true) {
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
        layout {
            Button(action: select) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .medium))
                    .frame(width: 32, height: 32)
                    .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .background(isSelected ? Color.accentColor.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 8))
            .help(group.name)
            .onGeometryChange(for: CGFloat.self) { proxy in
                let frame = proxy.frame(in: .named("rail"))
                return isVertical ? frame.midY : frame.midX
            } action: { onCenterChange($0) }

            ForEach(group.apps.filter(runningApplications.isRunning)) { app in
                AppIconButton(app: app, groupName: group.name, runningApplications: runningApplications)
            }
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
                    AppIconButton(app: app, groupName: group.name, runningApplications: runningApplications)
                }
            }
        }
    }
}

private struct AppIconButton: View {
    let app: DeskApp
    let groupName: String
    @ObservedObject var runningApplications: RunningApplications

    var body: some View {
        Button { runningApplications.openOrActivate(app) } label: {
            Image(nsImage: runningApplications.icon(for: app))
                .resizable().interpolation(.high)
                .frame(width: 28, height: 28).frame(width: 34, height: 34)
        }
        .buttonStyle(.borderless)
        .disabled(NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleIdentifier) == nil)
        .help("\(app.name) — \(groupName)")
    }
}
