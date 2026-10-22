import AppKit
import SwiftUI

/// Janela comum de outro app, lida pela Acessibilidade.
struct DeskWindow {
    let element: AXUIElement
    let application: NSRunningApplication
    let title: String
    let isMinimized: Bool
    /// O app estava oculto (Cmd+H) quando a lista foi montada.
    let isHidden: Bool
}

/// Passa pelas janelas de todos os apps, da usada mais recentemente para a mais antiga, como o Cmd+Tab, mas janela por janela. Enquanto o potenciômetro gira, a lista fica congelada e só o HUD muda; a janela escolhida vem para a frente 1 s depois de o giro parar, e a lista é refeita no giro seguinte.
@MainActor
final class WindowSwitcher {
    private var windows: [DeskWindow] = []
    private var index = 0
    private var endTask: Task<Void, Never>?
    private let hud = WindowSwitcherHUD()
    /// Apps na ordem em que foram ativados, do mais recente para o mais antigo, para ordenar as janelas que não estão na tela (minimizadas ou de apps ocultos).
    private var recentApps: [pid_t] = []
    private var observer: NSObjectProtocol?

    private static let sessionTimeout = Duration.seconds(1)

    init() {
        if let front = NSWorkspace.shared.frontmostApplication { recentApps = [front.processIdentifier] }
        observer = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            let pid = (notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.processIdentifier
            MainActor.assumeIsolated {
                guard let self, let pid else { return }
                self.recentApps.removeAll { $0 == pid }
                self.recentApps.insert(pid, at: 0)
            }
        }
    }

    func close() {
        if let observer { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
        endTask?.cancel()
        hud.hide()
    }

    /// Anda `offset` janelas na lista. A primeira volta do giro monta a lista, com a janela atual na posição 0.
    func step(_ offset: Int) {
        guard WindowControl.isTrusted else {
            WindowControl.requestPermissionOnce()
            return
        }
        if endTask == nil {
            windows = WindowControl.recentWindows(appOrder: recentApps)
            index = 0
        }
        guard !windows.isEmpty else { return }
        index = ((index + offset) % windows.count + windows.count) % windows.count
        hud.show(windows, selected: index)
        endTask?.cancel()
        endTask = Task { [weak self] in
            try? await Task.sleep(for: Self.sessionTimeout)
            guard !Task.isCancelled else { return }
            self?.finish()
        }
    }

    private func finish() {
        endTask = nil
        hud.hide()
        if windows.indices.contains(index) { WindowControl.focus(windows[index]) }
        windows = []
    }
}

// MARK: - HUD

/// Até 4 janelas vizinhas, em loop, com a escolhida sempre na segunda linha. É a mesma lista que o visor do dispositivo pode mostrar.
struct SwitcherRow: Identifiable {
    let id: Int
    let icon: NSImage
    let title: String
    let detail: String
    let isSelected: Bool

    @MainActor
    static func rows(_ windows: [DeskWindow], selected: Int) -> [SwitcherRow] {
        let count = min(4, windows.count)
        // Com menos de 4 janelas a lista não repete nenhuma; a escolhida fica na segunda linha quando há pelo menos duas.
        let first = count < 2 ? selected : selected - 1
        return (0..<count).map { offset in
            let index = ((first + offset) % windows.count + windows.count) % windows.count
            let window = windows[index]
            let appName = window.application.localizedName ?? window.application.bundleIdentifier ?? ""
            var detail = [appName]
            if window.isMinimized { detail.append("Minimizada") } else if window.isHidden { detail.append("App oculto") }
            return SwitcherRow(id: offset, icon: window.application.icon ?? NSImage(), title: window.title.isEmpty ? appName : window.title, detail: detail.joined(separator: " · "), isSelected: index == selected)
        }
    }
}

/// Painel pequeno com a lista de janelas, no centro da tela em que está o mouse. Some quando a janela escolhida vem para a frente.
@MainActor
private final class WindowSwitcherHUD {
    private let panel: NSPanel
    private let host = NSHostingView(rootView: WindowSwitcherHUDView(rows: [], position: ""))

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
        panel.contentView = host
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.ignoresMouseEvents = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    }

    func show(_ windows: [DeskWindow], selected: Int) {
        host.rootView = WindowSwitcherHUDView(rows: SwitcherRow.rows(windows, selected: selected), position: "\(selected + 1) de \(windows.count)")
        let size = host.fittingSize
        let mouse = NSEvent.mouseLocation
        let area = (NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.screens.first)?.visibleFrame ?? .zero
        panel.setFrame(NSRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height), display: true)
        panel.orderFrontRegardless()
    }

    func hide() { panel.orderOut(nil) }
}

private struct WindowSwitcherHUDView: View {
    let rows: [SwitcherRow]
    let position: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(rows) { row in
                HStack(spacing: 8) {
                    // A seta marca a janela que vem para a frente quando o giro parar.
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 9))
                        .opacity(row.isSelected ? 1 : 0)
                    Image(nsImage: row.icon)
                        .resizable()
                        .frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(row.title)
                            .font(.headline)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(row.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(row.isSelected ? Color.accentColor.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 8))
            }
            Text(position)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.horizontal, 8)
        }
        .frame(width: 420)
        .padding(10)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))
    }
}
