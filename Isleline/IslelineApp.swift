import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

@main
struct IslelineApp {
    @MainActor
    static func main() {
        #if DEBUG
        if let index = CommandLine.arguments.firstIndex(of: "--export-previews"),
           CommandLine.arguments.indices.contains(index + 1) {
            StorePreviews.run(destination: URL(fileURLWithPath: CommandLine.arguments[index + 1]))
            return
        }
        #endif
        let app = NSApplication.shared
        let delegate = ApplicationDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class ApplicationDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    private let model = AppModel()
    private let dashboardState = DashboardState()
    private var island: IslandController?
    private var dashboard: NSWindow?
    private var dialog: NSSavePanel?
    private var errors: AnyCancellable?

    private var actions: IslandActions {
        IslandActions(importFiles: { [weak self] in self?.chooseFiles(audioOnly: $0) },
                      exportFile: { [weak self] in self?.saveCopy($0) },
                      showSettings: { [weak self] in self?.openSettings() },
                      showDashboard: { [weak self] in self?.openDashboard() },
                      quit: { NSApp.terminate(nil) })
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
        createAppMenu()
        model.start()
        island = IslandController(model: model, actions: actions)
        errors = model.$error.compactMap { $0 }.sink { [weak self] message in
            Task { @MainActor in self?.showError(message) }
        }
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(workspaceChanged), name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
        workspace.addObserver(self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(workspaceChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        if !UserDefaults.standard.bool(forKey: "didOpenDashboard") {
            UserDefaults.standard.set(true, forKey: "didOpenDashboard")
            showDashboard(.today)
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        model.preferences.refreshLogin()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showDashboard(model.preferences.showIsland ? DashboardPage(model.page) : .settings)
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        island?.invalidate()
        model.stop()
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    @objc private func workspaceChanged() {
        island?.refreshPosition(relocate: true)
    }

    @objc private func woke() {
        model.prepareForWake()
        workspaceChanged()
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        await MainActor.run { self.showDashboard(.focus) }
    }

    private func createAppMenu() {
        let root = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "Isleline")
        appItem.submenu = appMenu
        root.addItem(appItem)
        add(appMenu, String(localized: "Open Isleline Dashboard"), #selector(openDashboard), "0")
        add(appMenu, String(localized: "Open island"), #selector(toggleIsland), "i")
        add(appMenu, String(localized: "Settings…"), #selector(openSettings), ",")
        appMenu.addItem(.separator())
        add(appMenu, String(localized: "Quit Isleline"), #selector(NSApplication.terminate(_:)), "q", target: NSApp)

        let editTitle = String(localized: "Edit")
        let editItem = NSMenuItem(title: editTitle, action: nil, keyEquivalent: "")
        let edit = NSMenu(title: editTitle)
        editItem.submenu = edit
        root.addItem(editItem)
        for (title, selector, key) in [
            (String(localized: "Undo"), "undo:", "z"), (String(localized: "Redo"), "redo:", "Z"),
            (String(localized: "Cut"), "cut:", "x"), (String(localized: "Copy"), "copy:", "c"),
            (String(localized: "Paste"), "paste:", "v"), (String(localized: "Select All"), "selectAll:", "a")
        ] {
            edit.addItem(NSMenuItem(title: title, action: Selector(selector), keyEquivalent: key))
        }
        NSApp.mainMenu = root
    }

    private func add(_ menu: NSMenu, _ title: String, _ action: Selector, _ key: String = "", target: AnyObject? = nil) {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.target = target ?? self
    }

    @objc private func openDashboard() { showDashboard(DashboardPage(model.page)) }
    @objc private func openSettings() { showDashboard(.settings) }

    @objc private func toggleIsland() {
        if NSScreen.screens.isEmpty {
            openDashboard()
        } else {
            island?.toggle()
        }
    }

    private func showDashboard(_ page: DashboardPage) {
        island?.closeForDialog()
        dashboardState.page = page
        if let islandPage = page.islandPage { model.page = islandPage }
        if dashboard == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 690, height: 518),
                                  styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                  backing: .buffered, defer: false)
            window.title = "Isleline"
            window.isReleasedWhenClosed = false
            window.minSize = NSSize(width: 535, height: 390)
            window.appearance = NSAppearance(named: .darkAqua)
            window.backgroundColor = NSColor(Ink.background)
            window.contentViewController = NSHostingController(rootView: Dashboard(
                state: dashboardState, model: model, actions: actions, openIsland: { [weak self] in self?.island?.open() }
            ))
            window.setContentSize(NSSize(width: 690, height: 518))
            window.center()
            dashboard = window
        }
        NSApp.activate()
        dashboard?.makeKeyAndOrderFront(nil)
    }

    private func chooseFiles(audioOnly: Bool) {
        guard dialog == nil else { return }
        let panel = NSOpenPanel()
        panel.prompt = String(localized: "Add")
        panel.message = audioOnly ? String(localized: "Choose audio files to keep in your Isleline library.")
                                  : String(localized: "Choose files to copy to your Isleline shelf.")
        panel.allowedContentTypes = audioOnly ? [.audio] : []
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        present(panel) { [weak self] response in
            if response == .OK { self?.model.importFiles(panel.urls, audioOnly: audioOnly) }
        }
    }

    private func saveCopy(_ entry: ShelfStore.Entry) {
        guard dialog == nil else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = entry.item.name
        panel.prompt = String(localized: "Save a copy")
        panel.canCreateDirectories = true
        present(panel) { [weak self] response in
            if response == .OK, let url = panel.url { self?.model.export(entry, to: url) }
        }
    }

    private func present(_ panel: NSSavePanel, completion: @escaping (NSApplication.ModalResponse) -> Void) {
        island?.closeForDialog()
        NSApp.activate()
        dialog = panel
        let finish: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            self?.dialog = nil
            completion(response)
        }
        if let dashboard, dashboard.isKeyWindow {
            panel.beginSheetModal(for: dashboard, completionHandler: finish)
        } else {
            panel.begin(completionHandler: finish)
        }
    }

    private func showError(_ message: String) {
        model.error = nil
        let alert = NSAlert()
        alert.messageText = String(localized: "Isleline")
        alert.informativeText = message
        alert.alertStyle = .warning
        alert.addButton(withTitle: String(localized: "OK"))
        if let dashboard, dashboard.isVisible, dashboard.attachedSheet == nil {
            alert.beginSheetModal(for: dashboard)
        } else {
            island?.closeForDialog()
            NSApp.activate()
            alert.runModal()
        }
    }
}
