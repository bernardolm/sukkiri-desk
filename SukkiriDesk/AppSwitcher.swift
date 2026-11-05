import AppKit
import SwiftUI

/// App aberto na lista do direcional, com o número de janelas comuns dele.
struct ListedApp {
    let application: NSRunningApplication
    let windowCount: Int
}

/// Escolhe o app em que o potenciômetro, os botões e o direcional agem. Para cima e para baixo andam numa lista com os apps abertos, do usado mais recentemente para o mais antigo, sem trazer o app para a frente; a lista fica congelada enquanto está na tela. Sem a lista na tela, o app escolhido é o que está na frente.
@MainActor
final class AppSwitcher {
    private var apps: [ListedApp] = []
    private var index = 0
    private var listTask: Task<Void, Never>?
    /// Janelas do app escolhido, congeladas enquanto a esquerda e a direita do direcional são usadas em sequência.
    private var windows: [AXUIElement] = []
    private var windowsPID: pid_t?
    private var windowIndex = 0
    private var windowTask: Task<Void, Never>?
    private let hud = AppListHUD()
    /// Apps na ordem em que foram ativados, do mais recente para o mais antigo, para ordenar os apps sem janela na tela (minimizadas ou ocultos).
    private var recentApps: [pid_t] = []
    private var observer: NSObjectProtocol?

    /// Sem uso do direcional por este tempo, a lista some sem trazer nenhum app.
    private static let listTimeout = Duration.seconds(3)
    /// Depois deste tempo sem trocar de janela, a lista de janelas do app é refeita, com a janela atual em primeiro.
    private static let windowTimeout = Duration.seconds(1)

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
        listTask?.cancel()
        windowTask?.cancel()
        hud.hide()
    }

    /// Anda `offset` apps na lista. O primeiro uso monta a lista, com o app da frente na posição 0.
    func moveSelection(_ offset: Int) {
        if listTask == nil {
            apps = WindowControl.recentApplications(appOrder: recentApps)
            index = 0
        }
        guard !apps.isEmpty else { return }
        index = ((index + offset) % apps.count + apps.count) % apps.count
        let rows = SwitcherRow.rows(apps, selected: index)
        hud.show(rows)
        DeskStatusCenter.shared.showSwitcher(rows)
        listTask?.cancel()
        listTask = Task { [weak self] in
            try? await Task.sleep(for: Self.listTimeout)
            guard !Task.isCancelled else { return }
            self?.closeList()
        }
    }

    /// O app em que o comando age: o escolhido na lista, se ela estiver na tela (e então ela some), ou o que está na frente.
    func takeTarget() -> NSRunningApplication? {
        defer { closeList() }
        if listTask != nil, apps.indices.contains(index), !apps[index].application.isTerminated { return apps[index].application }
        return NSWorkspace.shared.frontmostApplication
    }

    /// Anda `offset` janelas do app, trazendo cada uma para a frente na hora.
    func stepWindow(_ offset: Int, of app: NSRunningApplication) {
        let pid = app.processIdentifier
        if windowTask == nil || windowsPID != pid {
            // A Acessibilidade lista as janelas do app da frente para trás; as minimizadas vão para o fim.
            let all = WindowControl.windows(of: pid)
            windows = all.filter { !WindowControl.isMinimized($0) } + all.filter(WindowControl.isMinimized)
            windowsPID = pid
            windowIndex = 0
            // Vindo de outro app, o primeiro passo só traz a janela da frente dele.
            if NSWorkspace.shared.frontmostApplication?.processIdentifier != pid, let first = windows.first {
                WindowControl.focus(first, of: app)
                scheduleWindowReset()
                return
            }
        }
        guard !windows.isEmpty else {
            WindowControl.activate(app)
            return
        }
        windowIndex = ((windowIndex + offset) % windows.count + windows.count) % windows.count
        WindowControl.focus(windows[windowIndex], of: app)
        scheduleWindowReset()
    }

    private func scheduleWindowReset() {
        windowTask?.cancel()
        windowTask = Task { [weak self] in
            try? await Task.sleep(for: Self.windowTimeout)
            guard !Task.isCancelled else { return }
            self?.windowTask = nil
        }
    }

    private func closeList() {
        listTask?.cancel()
        listTask = nil
        apps = []
        hud.hide()
        DeskStatusCenter.shared.showSwitcher(nil)
    }
}

// MARK: - HUD

/// Até 4 apps vizinhos, em loop, com o escolhido sempre na segunda linha. É a mesma lista que o visor do dispositivo pode mostrar.
struct SwitcherRow: Identifiable {
    let id: Int
    let icon: NSImage
    let title: String
    let detail: String
    let isSelected: Bool

    @MainActor
    static func rows(_ apps: [ListedApp], selected: Int) -> [SwitcherRow] {
        let count = min(4, apps.count)
        // Com menos de 4 apps a lista não repete nenhum; o escolhido fica na segunda linha quando há pelo menos dois.
        let first = count < 2 ? selected : selected - 1
        return (0..<count).map { offset in
            let index = ((first + offset) % apps.count + apps.count) % apps.count
            let listed = apps[index]
            let application = listed.application
            var detail = [listed.windowCount == 1 ? "1 janela" : "\(listed.windowCount) janelas"]
            if application.isHidden { detail.append("Oculto") }
            return SwitcherRow(
                id: offset,
                icon: application.icon ?? NSImage(),
                title: application.localizedName ?? application.bundleIdentifier ?? "",
                detail: detail.joined(separator: " · "),
                isSelected: index == selected
            )
        }
    }
}

/// Painel pequeno com a lista de apps, no centro da tela em que está o mouse.
@MainActor
private final class AppListHUD {
    private let panel: NSPanel
    private let host = NSHostingView(rootView: AppListHUDView(rows: []))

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

    func show(_ rows: [SwitcherRow]) {
        host.rootView = AppListHUDView(rows: rows)
        let size = host.fittingSize
        let mouse = NSEvent.mouseLocation
        let area = (NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.screens.first)?.visibleFrame ?? .zero
        panel.setFrame(NSRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height), display: true)
        panel.orderFrontRegardless()
    }

    func hide() { panel.orderOut(nil) }
}

private struct AppListHUDView: View {
    let rows: [SwitcherRow]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(rows) { row in
                HStack(spacing: 8) {
                    // A seta marca o app em que o potenciômetro, os botões e o direcional vão agir.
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
        }
        .frame(width: 300)
        .padding(10)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))
    }
}
