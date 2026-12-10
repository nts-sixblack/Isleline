import AppKit
import Carbon
import Combine

enum ExternalMediaSource: String, CaseIterable, Identifiable {
    case spotify, chrome, safari

    var id: Self { self }
    var bundleID: String {
        switch self {
        case .spotify: "com.spotify.client"
        case .chrome: "com.google.Chrome"
        case .safari: "com.apple.Safari"
        }
    }

    var name: String {
        switch self {
        case .spotify: "Spotify"
        case .chrome: "YouTube · Chrome"
        case .safari: "YouTube · Safari"
        }
    }

    var runningApp: NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first { !$0.isTerminated }
    }
}

struct ExternalTrack: Decodable, Equatable {
    let id: String
    let title: String
    let detail: String
    let playing: Bool
}

struct ExternalPlayback: Equatable {
    let source: ExternalMediaSource
    let track: ExternalTrack
}

@MainActor
final class ExternalMedia: ObservableObject {
    @Published private(set) var connected: Set<ExternalMediaSource>
    @Published private(set) var pendingConnection: ExternalMediaSource?
    @Published private(set) var connectionMessage: String?
    @Published private(set) var current: ExternalPlayback?
    @Published private(set) var isControlling = false

    private let defaults: UserDefaults
    private let script: String?
    private let queue = DispatchQueue(label: "Isleline external media", qos: .utility)
    private var tracks: [ExternalMediaSource: ExternalTrack] = [:]
    private var polling: Task<Void, Never>?
    private var commandGeneration = 0
    private var enabled = false

    init(defaults: UserDefaults) {
        self.defaults = defaults
        script = Bundle.main.url(forResource: "ExternalPlayback", withExtension: "js")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        connected = Set((defaults.stringArray(forKey: "externalMediaSources") ?? [])
            .compactMap(ExternalMediaSource.init(rawValue:)))
    }

    func setEnabled(_ enabled: Bool) {
        self.enabled = enabled
        restartPolling()
    }

    func changeConnection(_ source: ExternalMediaSource) {
        guard pendingConnection == nil else { return }
        connectionMessage = nil
        if connected.contains(source) {
            connected.remove(source)
            tracks[source] = nil
            saveConnections()
            return
        }

        guard let app = source.runningApp else {
            connectionMessage = String(localized: "Open the source app before connecting it.")
            return
        }
        pendingConnection = source
        let pid = app.processIdentifier
        Task {
            let allowed = await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .userInitiated).async {
                    continuation.resume(returning: Self.maySendEvents(to: pid, prompt: true))
                }
            }
            pendingConnection = nil
            if allowed {
                connected.insert(source)
                saveConnections()
            } else {
                connectionMessage = String(localized: "Allow Isleline under System Settings → Privacy & Security → Automation, then try again.")
            }
        }
    }

    func toggle(_ playback: ExternalPlayback) {
        guard enabled, !isControlling, current == playback, connected.contains(playback.source),
              let pid = playback.source.runningApp?.processIdentifier else { return }
        isControlling = true
        let generation = commandGeneration
        polling?.cancel()
        polling = nil
        Task {
            let data = await send(to: playback.source, pid: pid, id: playback.track.id,
                                  action: playback.track.playing ? "pause" : "play")
            guard generation == commandGeneration else { return }
            isControlling = false
            if data.flatMap({ try? JSONDecoder().decode(Bool.self, from: $0) }) != true {
                tracks[playback.source] = nil
                publishCurrent()
            }
            restartPolling()
        }
    }

    private func saveConnections() {
        defaults.set(connected.map(\.rawValue).sorted(), forKey: "externalMediaSources")
        restartPolling()
    }

    private func restartPolling() {
        commandGeneration += 1
        isControlling = false
        polling?.cancel()
        polling = nil
        if !enabled || connected.isEmpty {
            tracks.removeAll()
            publishCurrent()
            return
        }
        publishCurrent()
        polling = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    private func refresh() async {
        var fresh: [ExternalMediaSource: ExternalTrack] = [:]
        for source in ExternalMediaSource.allCases where connected.contains(source) {
            guard !Task.isCancelled else { return }
            guard let pid = source.runningApp?.processIdentifier else { continue }
            let previous = tracks[source]
            guard let data = await send(to: source, pid: pid, id: previous?.id ?? "") else { continue }
            guard let track = try? JSONDecoder().decode(ExternalTrack.self, from: data),
                  track.playing || track.id == previous?.id else { continue }
            fresh[source] = track
        }
        guard !Task.isCancelled else { return }
        tracks = fresh
        publishCurrent()
    }

    private func publishCurrent() {
        let available = ExternalMediaSource.allCases.compactMap { source in
            tracks[source].map { ExternalPlayback(source: source, track: $0) }
        }
        let playing = available.filter(\.track.playing)
        let next = playing.first { $0.source == current?.source } ?? playing.first
            ?? available.first { $0.source == current?.source } ?? available.first
        if current != next { current = next }
    }

    private func send(to source: ExternalMediaSource, pid: pid_t, id: String, action: String = "") async -> Data? {
        guard let script, let args = try? JSONEncoder().encode([source.rawValue, id, action]) else { return nil }
        let input = Data((script + "\nfunction run() { return queryPlayback("
                          + String(decoding: args, as: UTF8.self) + "); }\n").utf8)
        return await withCheckedContinuation { continuation in
            queue.async {
                guard Self.maySendEvents(to: pid, prompt: false) else {
                    continuation.resume(returning: nil)
                    return
                }
                let process = Process()
                let commands = Pipe()
                let output = Pipe()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
                process.arguments = ["-l", "JavaScript", "-"]
                process.standardInput = commands
                process.standardOutput = output
                process.standardError = FileHandle.nullDevice
                do {
                    try process.run()
                    let timeout = DispatchWorkItem { if process.isRunning { process.terminate() } }
                    DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 6, execute: timeout)
                    defer { timeout.cancel() }
                    try? commands.fileHandleForWriting.write(contentsOf: input)
                    try? commands.fileHandleForWriting.close()
                    let data = output.fileHandleForReading.readDataToEndOfFile()
                    process.waitUntilExit()
                    continuation.resume(returning: process.terminationStatus == 0 ? data : nil)
                } catch {
                    continuation.resume(returning: nil)
                }
            }
        }
    }

    private nonisolated static func maySendEvents(to pid: pid_t, prompt: Bool) -> Bool {
        let target = NSAppleEventDescriptor(processIdentifier: pid)
        guard let descriptor = target.aeDesc else { return false }
        return AEDeterminePermissionToAutomateTarget(descriptor, typeWildCard, typeWildCard, prompt) == noErr
    }
}
