import AppKit
import Combine
import ServiceManagement
import UserNotifications

@MainActor
final class Preferences: ObservableObject {
    private let defaults: UserDefaults

    @Published var hover: Bool { didSet { defaults.set(hover, forKey: "hover") } }
    @Published var showIsland: Bool { didSet { defaults.set(showIsland, forKey: "showIsland") } }
    @Published var showCompactLogo: Bool { didSet { defaults.set(showCompactLogo, forKey: "showCompactLogo") } }
    @Published var showCompactBattery: Bool { didSet { defaults.set(showCompactBattery, forKey: "showCompactBattery") } }
    @Published var showHUD: Bool { didSet { defaults.set(showHUD, forKey: "showHUD") } }
    @Published var showNowPlaying: Bool { didSet { defaults.set(showNowPlaying, forKey: "showNowPlaying") } }
    @Published var showOutputChanges: Bool { didSet { defaults.set(showOutputChanges, forKey: "showOutputChanges") } }
    @Published var showPowerAlerts: Bool { didSet { defaults.set(showPowerAlerts, forKey: "showPowerAlerts") } }
    @Published var showInFullScreen: Bool { didSet { defaults.set(showInFullScreen, forKey: "showInFullScreen") } }
    @Published var display: DisplayChoice { didSet { defaults.set(display.rawValue, forKey: "display") } }
    @Published var note: String { didSet { defaults.set(note, forKey: "note") } }
    @Published var workMinutes: Int { didSet { defaults.set(workMinutes, forKey: "workMinutes") } }
    @Published var restMinutes: Int { didSet { defaults.set(restMinutes, forKey: "restMinutes") } }
    @Published var notifications: Bool { didSet { defaults.set(notifications, forKey: "notifications") } }
    @Published var loginStatus: SMAppService.Status = .notRegistered

    init(_ defaults: UserDefaults) {
        self.defaults = defaults
        hover = defaults.object(forKey: "hover") as? Bool ?? true
        showIsland = defaults.object(forKey: "showIsland") as? Bool ?? true
        showCompactLogo = defaults.object(forKey: "showCompactLogo") as? Bool ?? true
        showCompactBattery = defaults.object(forKey: "showCompactBattery") as? Bool ?? true
        showHUD = defaults.object(forKey: "showHUD") as? Bool ?? true
        showNowPlaying = defaults.object(forKey: "showNowPlaying") as? Bool ?? true
        showOutputChanges = defaults.object(forKey: "showOutputChanges") as? Bool ?? true
        showPowerAlerts = defaults.object(forKey: "showPowerAlerts") as? Bool ?? true
        showInFullScreen = defaults.bool(forKey: "showInFullScreen")
        display = DisplayChoice(rawValue: defaults.string(forKey: "display") ?? "") ?? .withNotch
        note = defaults.string(forKey: "note") ?? ""
        workMinutes = min(90, max(1, defaults.object(forKey: "workMinutes") as? Int ?? 25))
        restMinutes = min(30, max(1, defaults.object(forKey: "restMinutes") as? Int ?? 5))
        notifications = defaults.bool(forKey: "notifications")
    }

    func refreshLogin() { loginStatus = SMAppService.mainApp.status }

    func setLogin(_ enabled: Bool) throws {
        defer { refreshLogin() }
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}

struct IslandNotice: Equatable {
    let symbol: String
    let title: String
    let detail: String?
    let fraction: Double?
}

@MainActor
final class AppModel: ObservableObject {
    let preferences: Preferences
    let audio = SystemAudio()
    let player = LocalPlayer()
    let externalMedia: ExternalMedia
    private let shelf: ShelfStore
    private let defaults: UserDefaults
    private let power = PowerMonitor()
    private let notificationID = "isleline.focus"

    @Published var page: IslandPage = .today
    @Published var battery: BatteryStatus?
    @Published var notice: IslandNotice?
    @Published var error: String?
    @Published private(set) var items: [ShelfStore.Entry] = []
    @Published private(set) var isImporting = false
    @Published private(set) var run: FocusRun
    @Published private(set) var remaining: Int

    private var clock: Timer?
    private var playbackPreference: AnyCancellable?
    private var dismissNotice: Task<Void, Never>?
    private var pendingImports = 0
    private var notificationRevision = 0
    private var importingTasks = 0

    init(defaults: UserDefaults = .standard, shelf: ShelfStore = ShelfStore()) {
        self.defaults = defaults
        self.shelf = shelf
        preferences = Preferences(defaults)
        externalMedia = ExternalMedia(defaults: defaults)
        let saved = defaults.data(forKey: "focusRun").flatMap { try? JSONDecoder().decode(FocusRun.self, from: $0) }
        let session = saved ?? FocusRun(seconds: preferences.workMinutes * 60)
        run = session
        remaining = session.remaining(at: .now)
    }

    func start() {
        playbackPreference = preferences.$showNowPlaying.removeDuplicates().sink { [weak self] enabled in
            self?.audio.setPlaybackMonitoring(enabled)
            self?.externalMedia.setEnabled(enabled)
        }
        audio.onExternalChange = { [weak self] route in
            guard let self, preferences.showHUD, let volume = route.volume else { return }
            let muted = route.muted == true
            showNotice(IslandNotice(
                symbol: route.symbol, title: muted ? String(localized: "Muted") : String(localized: "Output volume"),
                detail: muted ? nil : volume.formatted(.percent.precision(.fractionLength(0))),
                fraction: muted ? 0 : volume
            ))
        }
        audio.onOutputChange = { [weak self] route in
            guard let self, preferences.showOutputChanges else { return }
            showNotice(IslandNotice(symbol: route.symbol, title: route.name, detail: nil, fraction: nil))
        }
        audio.start()
        power.start { [weak self] next in
            guard let self, battery != next else { return }
            let previous = battery
            battery = next
            guard preferences.showPowerAlerts, let next, let previous else { return }
            if next.isLow && !previous.isLow {
                showNotice(IslandNotice(symbol: next.symbol, title: String(localized: "Low battery"),
                                        detail: next.percentage, fraction: next.fraction))
            } else if previous.pluggedIn != next.pluggedIn {
                showNotice(IslandNotice(
                    symbol: next.symbol,
                    title: next.pluggedIn ? String(localized: "Power connected") : String(localized: "On battery power"),
                    detail: next.percentage, fraction: next.fraction
                ))
            }
        }
        player.didFinish = { [weak self] in self?.skipTrack(by: 1, wrap: false) }
        preferences.refreshLogin()
        tick(announce: false)
        updateClock()
        Task { await reloadShelf() }
    }

    func stop() {
        playbackPreference?.cancel()
        playbackPreference = nil
        dismissNotice?.cancel()
        externalMedia.setEnabled(false)
        clock?.invalidate()
        clock = nil
        power.stop()
        audio.stop()
        player.clear()
    }

    func showNotice(_ value: IslandNotice) {
        dismissNotice?.cancel()
        notice = value
        dismissNotice = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.notice = nil
        }
    }

    func selectPhase(_ phase: FocusPhase) {
        guard phase != run.phase else { return }
        resetFocus(phase: phase)
    }

    func refreshDuration() {
        guard !run.hasProgress else { return }
        resetFocus(phase: run.phase)
    }

    func resetFocus(phase: FocusPhase? = nil) {
        let phase = phase ?? run.phase
        let minutes = phase == .work ? preferences.workMinutes : preferences.restMinutes
        run = FocusRun(phase: phase, seconds: minutes * 60)
        applyRun()
    }

    func toggleFocus() {
        if run.isRunning { run.pause(at: .now) } else { run.start(at: .now) }
        applyRun()
    }

    func prepareForWake() {
        tick(announce: true)
        audio.schedulePlaybackRefresh()
    }

    private func applyRun() {
        saveRun()
        remaining = run.remaining(at: .now)
        updateClock()
        scheduleNotice()
    }

    private func saveRun() {
        if let data = try? JSONEncoder().encode(run) { defaults.set(data, forKey: "focusRun") }
    }

    private func updateClock() {
        clock?.invalidate()
        clock = nil
        guard run.isRunning else { return }
        let timer = Timer(timeInterval: 0.3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick(announce: true) }
        }
        clock = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func tick(announce: Bool) {
        let seconds = run.remaining(at: .now)
        if seconds != remaining { remaining = seconds }
        guard run.finishIfNeeded(at: .now) else { return }
        saveRun()
        updateClock()
        if announce {
            showNotice(IslandNotice(symbol: "timer", title: completionTitle, detail: nil, fraction: nil))
        }
    }

    func setNotifications(_ enabled: Bool) {
        notificationRevision += 1
        let revision = notificationRevision
        if !enabled {
            preferences.notifications = false
            scheduleNotice()
            return
        }
        Task {
            do {
                let allowed = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
                guard revision == notificationRevision else { return }
                preferences.notifications = allowed
                if !allowed { error = String(localized: "Allow Isleline in System Settings → Notifications to receive timer alerts.") }
                scheduleNotice()
            } catch {
                guard revision == notificationRevision else { return }
                self.error = error.localizedDescription
            }
        }
    }

    private var completionTitle: String {
        run.phase == .work ? String(localized: "Focus session complete") : String(localized: "Break complete")
    }

    private func scheduleNotice() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [notificationID])
        guard preferences.notifications, let deadline = run.deadline else { return }
        let content = UNMutableNotificationContent()
        content.title = completionTitle
        content.body = String(localized: "Open Isleline to start another session.")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, deadline.timeIntervalSinceNow), repeats: false)
        center.add(UNNotificationRequest(identifier: notificationID, content: content, trigger: trigger)) { [weak self] error in
            guard let error else { return }
            Task { @MainActor in self?.error = error.localizedDescription }
        }
    }

    func importFiles(_ urls: [URL], audioOnly: Bool) {
        guard !urls.isEmpty else { return }
        pendingImports += 1
        isImporting = true
        Task {
            defer {
                pendingImports -= 1
                isImporting = pendingImports > 0 || importingTasks > 0
            }
            var firstAudio: ShelfStore.Entry?
            var failure: String?
            for url in urls {
                do {
                    let entry = try await shelf.add(url, audioOnly: audioOnly)
                    if firstAudio == nil && entry.item.isAudio { firstAudio = entry }
                } catch {
                    failure = "\(url.lastPathComponent): \(error.localizedDescription)"
                }
            }
            await reloadShelf()
            if audioOnly, let firstAudio { play(firstAudio) }
            if let failure { error = failure }
        }
    }

    func acceptDrop(_ providers: [NSItemProvider]) -> Bool {
        let candidates = providers.filter { $0.canLoadObject(ofClass: NSURL.self) }
        guard !candidates.isEmpty else { return false }
        isImporting = true
        importingTasks += candidates.count
        for provider in candidates {
            _ = provider.loadObject(ofClass: NSURL.self) { [weak self] object, error in
                let url = (object as? NSURL).map { $0 as URL }
                Task { @MainActor in
                    guard let self else { return }
                    self.importingTasks -= 1
                    if let url {
                        self.importFiles([url], audioOnly: false)
                    } else {
                        self.error = error?.localizedDescription ?? ShelfError.fileRequired.localizedDescription
                        self.isImporting = self.pendingImports > 0 || self.importingTasks > 0
                    }
                }
            }
        }
        return true
    }

    func remove(_ entry: ShelfStore.Entry) {
        Task {
            do {
                try await shelf.remove(entry)
                if player.selection?.id == entry.id { player.clear() }
                await reloadShelf()
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    func export(_ entry: ShelfStore.Entry, to destination: URL) {
        Task {
            do { try await shelf.export(entry, to: destination) }
            catch { self.error = error.localizedDescription }
        }
    }

    func play(_ entry: ShelfStore.Entry) {
        do { try player.load(entry) }
        catch { self.error = error.localizedDescription }
    }

    func skipTrack(by offset: Int, wrap: Bool = true) {
        let tracks = items.filter(\.item.isAudio)
        guard let current = tracks.firstIndex(where: { $0.id == player.selection?.id }) else {
            if let first = tracks.first { play(first) }
            return
        }
        if offset < 0, player.position > 3 { player.seek(0); return }
        let next = current + offset
        guard wrap || tracks.indices.contains(next) else { return }
        play(tracks[(next + tracks.count) % tracks.count])
    }

    private func reloadShelf() async {
        do { items = try await shelf.entries() }
        catch { self.error = error.localizedDescription }
    }
}
