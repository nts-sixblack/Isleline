import AVFoundation
import Combine
import MediaPlayer

@MainActor
final class LocalPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var selection: ShelfStore.Entry?
    @Published private(set) var title = ""
    @Published private(set) var artist = ""
    @Published private(set) var playing = false
    @Published private(set) var duration = 0.0
    @Published private(set) var position = 0.0

    private var player: AVAudioPlayer?
    private var timer: Timer?
    private var metadata: Task<Void, Never>?
    private var remoteCommands: [(MPRemoteCommand, Any)] = []
    var didFinish: (() -> Void)?

    func load(_ entry: ShelfStore.Entry, autoplay: Bool = true) throws {
        let next = try AVAudioPlayer(contentsOf: entry.url)
        guard next.prepareToPlay() else { throw ShelfError.cannotPlay }
        if autoplay, !next.play() { throw ShelfError.cannotPlay }
        clear()
        selection = entry
        title = entry.url.deletingPathExtension().lastPathComponent
        player = next
        next.delegate = self
        duration = next.duration
        playing = next.isPlaying
        installRemoteCommands()
        update()
        if playing { startClock() }
        metadata = Task {
            let asset = AVURLAsset(url: entry.url)
            guard let values = try? await asset.load(.commonMetadata) else { return }
            let track = try? await AVMetadataItem.metadataItems(from: values, filteredByIdentifier: .commonIdentifierTitle).first?.load(.stringValue)
            let creator = try? await AVMetadataItem.metadataItems(from: values, filteredByIdentifier: .commonIdentifierArtist).first?.load(.stringValue)
            guard !Task.isCancelled else { return }
            if let track, !track.isEmpty { title = track }
            artist = creator ?? ""
            publishNowPlaying()
        }
    }

    func toggle() {
        playing ? pause() : resume()
    }

    private func pause() {
        guard let player, playing else { return }
        player.pause()
        playing = false
        stopClock()
        update()
    }

    private func resume() {
        guard let player, !playing else { return }
        if position >= duration { player.currentTime = 0 }
        playing = player.play()
        update()
        if playing { startClock() }
    }

    func seek(_ time: Double) {
        guard let player else { return }
        player.currentTime = min(max(0, time), duration)
        update()
    }

    func clear() {
        let hadPlayer = player != nil
        stopClock()
        metadata?.cancel()
        metadata = nil
        player?.stop()
        player = nil
        selection = nil
        title = ""
        artist = ""
        playing = false
        position = 0
        duration = 0
        remoteCommands.forEach { $0.0.removeTarget($0.1) }
        remoteCommands.removeAll()
        if hadPlayer {
            MPNowPlayingInfoCenter.default().playbackState = .stopped
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        }
    }

    private func installRemoteCommands() {
        let commands = MPRemoteCommandCenter.shared()
        [(commands.playCommand, { [weak self] in self?.resume() }),
         (commands.pauseCommand, { [weak self] in self?.pause() }),
         (commands.togglePlayPauseCommand, { [weak self] in self?.toggle() })].forEach { pair in
            let token = pair.0.addTarget { _ in
                Task { @MainActor in pair.1() }
                return .success
            }
            remoteCommands.append((pair.0, token))
        }
    }

    private func startClock() {
        stopClock()
        let timer = Timer(timeInterval: 0.4, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.update(publish: false) }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func stopClock() {
        timer?.invalidate()
        timer = nil
    }

    private func update(publish: Bool = true) {
        position = player?.currentTime ?? 0
        if publish { publishNowPlaying() }
    }

    private func publishNowPlaying() {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: position,
            MPNowPlayingInfoPropertyPlaybackRate: playing ? 1.0 : 0.0
        ]
        if !artist.isEmpty { info[MPMediaItemPropertyArtist] = artist }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = playing ? .playing : .paused
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in
            guard let active = self.player, ObjectIdentifier(active) == finished else { return }
            stopClock()
            playing = false
            position = duration
            publishNowPlaying()
            if flag { didFinish?() }
        }
    }
}
