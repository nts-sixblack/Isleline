import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct IslandActions {
    var importFiles: (Bool) -> Void
    var exportFile: (ShelfStore.Entry) -> Void
    var showSettings: () -> Void
    var showDashboard: () -> Void
    var quit: () -> Void
}

struct ContentPage: View {
    @ObservedObject var model: AppModel
    let page: IslandPage
    var actions: IslandActions
    var navigate: ((IslandPage) -> Void)?

    var body: some View {
        switch page {
        case .today: TodayPage(model: model, audio: model.audio, preferences: model.preferences) { destination in
            model.page = destination
            navigate?(destination)
        }
        case .audio:
            AudioPage(model: model, audio: model.audio, player: model.player, preferences: model.preferences,
                      externalMedia: model.externalMedia) {
                actions.importFiles(true)
            }
        case .focus: FocusPage(model: model, preferences: model.preferences)
        case .shelf: ShelfPage(model: model, actions: actions) {
            model.page = .audio
            navigate?(.audio)
        }
        }
    }
}

struct TodayPage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var audio: SystemAudio
    @ObservedObject var preferences: Preferences
    var navigate: (IslandPage) -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Card {
                    TimelineView(.periodic(from: .now, by: 15)) { context in
                        VStack(alignment: .leading, spacing: 6) {
                            MetricHeader(symbol: "calendar", title: String(localized: "Local time"))
                            Text(context.date, style: .time)
                                .font(.system(size: 29, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.55)
                            Text(context.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                                .font(.system(size: 11))
                                .foregroundStyle(Ink.secondary)
                                .lineLimit(1)
                        }
                    }
                }
                Card(tint: Ink.amber) {
                    VStack(alignment: .leading, spacing: 6) {
                        MetricHeader(symbol: model.battery?.symbol ?? "desktopcomputer",
                                     title: model.battery == nil ? String(localized: "Power") : String(localized: "Battery"),
                                     tint: Ink.amber)
                        Text(model.battery?.percentage ?? String(localized: "Desktop"))
                            .font(.system(size: 29, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                        Text(model.battery?.detail ?? String(localized: "No internal battery"))
                            .font(.system(size: 11))
                            .foregroundStyle(Ink.secondary)
                            .lineLimit(1)
                            .help(model.battery?.detail ?? String(localized: "No internal battery"))
                    }
                }
            }

            OutputCard(audio: audio)

            if model.run.hasProgress || !preferences.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button { navigate(.focus) } label: {
                    HStack(spacing: 9) {
                        Image(systemName: model.run.hasProgress ? "timer" : "note.text")
                            .foregroundStyle(Ink.amber)
                        Text(preferences.note.isEmpty ? model.run.phase.title : preferences.note)
                            .lineLimit(1)
                        Spacer()
                        if model.run.hasProgress {
                            Text(clockText(model.remaining)).monospacedDigit().foregroundStyle(Ink.amber)
                        }
                        Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold))
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Ink.secondary)
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                }
                .buttonStyle(TileButtonStyle())
            }
        }
    }
}

struct OutputCard: View {
    @ObservedObject var audio: SystemAudio

    var body: some View {
        let route = audio.route
        Card(tint: Ink.lilac) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    MetricHeader(symbol: route.symbol, title: String(localized: "Sound output"), tint: Ink.lilac)
                    Spacer(minLength: 5)
                    Text(route.name.isEmpty ? String(localized: "No audio output") : route.name)
                        .font(.system(size: 11))
                        .foregroundStyle(Ink.secondary)
                        .lineLimit(1)
                        .help(route.name)
                }
                if let volume = route.volume {
                    HStack(spacing: 9) {
                        Slider(value: Binding(
                            get: { audio.route.volume ?? 0 },
                            set: { audio.setVolume($0) }
                        ), in: 0...1)
                        .labelsHidden()
                        .controlSize(.small)
                        .tint(Ink.lilac)
                        .disabled(!route.canSetVolume)
                        .accessibilityLabel(Text("Output volume"))

                        Text((route.muted == true ? 0 : volume).formatted(.percent.precision(.fractionLength(0))))
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Ink.primary)
                            .fixedSize()
                        if route.canMute {
                            IconButton(symbol: route.muted == true ? "speaker.slash.fill" : "speaker.wave.2",
                                       label: route.muted == true ? String(localized: "Unmute") : String(localized: "Mute"),
                                       size: 24, color: Ink.lilac, action: audio.toggleMute)
                        }
                    }
                    if !route.canSetVolume { fixedOutput }
                } else {
                    HStack {
                        fixedOutput
                        Spacer()
                        if route.canMute {
                            IconButton(symbol: route.symbol, label: route.muted == true ? String(localized: "Unmute") : String(localized: "Mute"),
                                       size: 24, color: Ink.lilac, action: audio.toggleMute)
                        }
                    }
                }
            }
        }
    }

    private var fixedOutput: some View {
        Text("This output has no Mac volume control.")
            .font(.system(size: 11))
            .foregroundStyle(Ink.secondary)
    }
}

struct AudioPage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var audio: SystemAudio
    @ObservedObject var player: LocalPlayer
    @ObservedObject var preferences: Preferences
    @ObservedObject var externalMedia: ExternalMedia
    var addFiles: () -> Void

    private var tracks: [ShelfStore.Entry] { model.items.filter(\.item.isAudio) }

    var body: some View {
        VStack(spacing: 10) {
            if preferences.showNowPlaying, let playback = externalMedia.current {
                ExternalPlaybackRow(playback: playback, externalMedia: externalMedia)
            }
            if preferences.showNowPlaying, !audio.playingApps.isEmpty {
                Card(tint: Ink.lilac) {
                    VStack(alignment: .leading, spacing: 6) {
                        MetricHeader(symbol: "waveform", title: String(localized: "Apps playing audio"), tint: Ink.lilac)
                        Text(audio.playingApps.formatted(.list(type: .and)))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Ink.primary)
                    }
                }
            }
            Card(tint: Ink.lilac) {
                VStack(alignment: .leading, spacing: 11) {
                    HStack(spacing: 10) {
                        Image(systemName: "waveform")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(Ink.lilac)
                            .frame(width: 41, height: 41)
                            .background(Ink.lilac.opacity(0.11), in: RoundedRectangle(cornerRadius: 10))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(player.selection == nil ? String(localized: "Local player") : player.title)
                                .font(.system(size: 15, weight: .semibold))
                                .lineLimit(1)
                            Text(player.artist.isEmpty ? String(localized: "Audio files on this Mac") : player.artist)
                                .font(.system(size: 11))
                                .foregroundStyle(Ink.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 5)
                        ActionButton(title: String(localized: "Add audio"), symbol: "plus", tint: Ink.lilac, action: addFiles)
                    }
                    if player.selection != nil {
                        Slider(value: Binding(get: { player.position }, set: { player.seek($0) }),
                               in: 0...max(0.01, player.duration))
                            .labelsHidden()
                            .controlSize(.small)
                            .tint(Ink.lilac)
                            .accessibilityLabel(Text("Playback position"))
                        HStack(spacing: 9) {
                            Text(clockText(Int(player.position))).frame(maxWidth: .infinity, alignment: .leading)
                            IconButton(symbol: "backward.fill", label: String(localized: "Previous track"), size: 28) {
                                model.skipTrack(by: -1)
                            }.disabled(tracks.count <= 1 && player.position < 3)
                            IconButton(
                                symbol: player.playing ? "pause.fill" : "play.fill",
                                label: player.playing ? String(localized: "Pause") : String(localized: "Play"),
                                size: 36, color: Ink.lilac, action: player.toggle
                            )
                            IconButton(symbol: "forward.fill", label: String(localized: "Next track"), size: 28) {
                                model.skipTrack(by: 1)
                            }.disabled(tracks.count <= 1)
                            Text(clockText(Int(player.duration))).frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Ink.secondary)
                    } else if tracks.isEmpty {
                        Text("Choose an audio file to play it here.")
                            .foregroundStyle(Ink.secondary)
                            .font(.system(size: 12))
                    }
                    if !tracks.isEmpty {
                        Menu {
                            ForEach(tracks) { track in
                                Button {
                                    model.play(track)
                                } label: {
                                    if player.selection?.id == track.id {
                                        Label(track.item.name, systemImage: "checkmark")
                                    } else {
                                        Text(track.item.name)
                                    }
                                }
                            }
                        } label: {
                            Label("Audio library", systemImage: "music.note.list")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                    }
                }
            }
            OutputCard(audio: audio)
        }
    }
}

struct ExternalPlaybackRow: View {
    let playback: ExternalPlayback
    @ObservedObject var externalMedia: ExternalMedia

    var body: some View {
        Card(tint: Ink.lilac) {
            HStack(spacing: 10) {
                Image(systemName: "waveform")
                    .foregroundStyle(Ink.lilac)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(playback.track.title)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(2)
                    let detail = playback.track.detail
                    Text(detail.isEmpty ? playback.source.name : "\(detail) · \(playback.source.name)")
                        .font(.system(size: 11))
                        .foregroundStyle(Ink.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 5)
                ExternalPlaybackButton(playback: playback, externalMedia: externalMedia)
            }
        }
    }
}

struct ExternalPlaybackButton: View {
    let playback: ExternalPlayback
    @ObservedObject var externalMedia: ExternalMedia
    var compact = false

    var body: some View {
        IconButton(symbol: playback.track.playing ? "pause.fill" : "play.fill",
                   label: playback.track.playing ? String(localized: "Pause") : String(localized: "Play"),
                   size: compact ? 24 : 32, color: Ink.lilac) {
            externalMedia.toggle(playback)
        }
        .disabled(externalMedia.isControlling)
    }
}

struct FocusPage: View {
    @ObservedObject var model: AppModel
    @ObservedObject var preferences: Preferences

    var body: some View {
        VStack(spacing: 10) {
            Card(tint: Ink.amber) {
                HStack(spacing: 15) {
                    timerDial
                    VStack(alignment: .leading, spacing: 9) {
                        Picker("Session type", selection: Binding(get: { model.run.phase }, set: model.selectPhase)) {
                            ForEach(FocusPhase.allCases) { Text($0.title).tag($0) }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                        .tint(Ink.amber)
                        .disabled(model.run.isRunning)
                        .accessibilityLabel(Text("Session type"))

                        HStack(spacing: 8) {
                            ActionButton(title: actionTitle, symbol: model.run.isRunning ? "pause.fill" : "play.fill",
                                         tint: Ink.amber, prominent: true, action: model.toggleFocus)
                            IconButton(symbol: "arrow.counterclockwise", label: String(localized: "Reset timer"), color: Ink.amber) {
                                model.resetFocus()
                            }
                            .disabled(!model.run.hasProgress)
                        }

                        Text(statusText)
                            .font(.system(size: 11))
                            .foregroundStyle(Ink.secondary)
                            .lineLimit(2)
                    }
                }
            }

            Card {
                VStack(alignment: .leading, spacing: 8) {
                    MetricHeader(symbol: "note.text", title: String(localized: "Quick note"))
                    ZStack(alignment: .topLeading) {
                        if preferences.note.isEmpty {
                            Text("What are you working on?")
                                .font(.system(size: 12))
                                .foregroundStyle(Ink.secondary)
                                .padding(.leading, 5)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                        TextEditor(text: $preferences.note)
                            .font(.system(size: 12))
                            .foregroundStyle(Ink.primary)
                            .scrollContentBackground(.hidden)
                            .accessibilityLabel(Text("Quick note"))
                    }
                    .frame(height: 40)
                }
            }
        }
    }

    private var statusText: String {
        if model.run.isRunning { return String(localized: "Timer running") }
        if model.remaining == 0 { return String(localized: "Session complete") }
        if model.run.hasProgress { return String(localized: "Timer paused") }
        return String(localized: "Ready when you are")
    }

    private var actionTitle: String {
        if model.run.isRunning { return String(localized: "Pause") }
        if model.remaining > 0 && model.run.hasProgress { return String(localized: "Resume") }
        return String(localized: "Start timer")
    }

    private var timerDial: some View {
        ZStack {
            Circle().strokeBorder(Ink.amber.opacity(0.13), lineWidth: 4)
            Circle()
                .trim(from: 0, to: CGFloat(model.remaining) / CGFloat(max(1, model.run.total)))
                .stroke(Ink.amber, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(2)
            Text(clockText(model.remaining))
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 9)
        }
        .frame(width: 94, height: 94)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Time remaining"))
        .accessibilityValue(Text(clockText(model.remaining)))
    }
}

struct ShelfPage: View {
    @ObservedObject var model: AppModel
    var actions: IslandActions
    var showAudio: () -> Void
    @State private var dropTarget = false

    var body: some View {
        Card {
            VStack(spacing: 8) {
                HStack {
                    MetricHeader(symbol: "tray", title: String(localized: "File shelf"))
                    if model.isImporting {
                        ProgressView().controlSize(.small).accessibilityLabel(Text("Importing files"))
                    }
                    Spacer()
                    ActionButton(title: String(localized: "Add files"), symbol: "plus") { actions.importFiles(false) }
                }

                if model.items.isEmpty {
                    VStack(spacing: 7) {
                        Image(systemName: "tray.and.arrow.down").font(.system(size: 23, weight: .medium)).foregroundStyle(Ink.mint)
                        Text("Drop files here")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Isleline keeps a local copy.")
                            .font(.system(size: 11))
                            .foregroundStyle(Ink.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 96)
                    .background(Ink.mint.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
                } else {
                    ScrollView {
                        VStack(spacing: 5) {
                            ForEach(model.items) { entry in
                                row(entry)
                            }
                        }
                    }
                    .frame(height: min(132, CGFloat(model.items.count) * 35 - 5))
                    .defaultScrollAnchor(.top)

                    Text("Drag a file out to use its copy in another app.")
                        .font(.system(size: 11))
                        .foregroundStyle(Ink.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .strokeBorder(Ink.mint.opacity(dropTarget ? 0.9 : 0), style: StrokeStyle(lineWidth: 2, dash: [5, 4]))
                .allowsHitTesting(false)
        }
        .onDrop(of: [.fileURL], isTargeted: $dropTarget, perform: model.acceptDrop)
    }

    private func row(_ entry: ShelfStore.Entry) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: entry.item.isAudio ? "music.note" : "doc")
                    .foregroundStyle(Ink.mint)
                    .frame(width: 15)
                Text(entry.item.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
            }
            .padding(.leading, 9)
            .contentShape(Rectangle())
            .onDrag { NSItemProvider(contentsOf: entry.url) ?? NSItemProvider(object: entry.url as NSURL) }
            .onTapGesture(count: 2) { open(entry) }
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { open(entry) }
            Menu {
                Button("Open") { open(entry) }
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([entry.url]) }
                Button("Save a copy…") { actions.exportFile(entry) }
                Divider()
                Button("Remove from Isleline", role: .destructive) { model.remove(entry) }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 12, weight: .semibold))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .frame(width: 26)
            .accessibilityLabel(Text("File actions"))
        }
        .font(.system(size: 12))
        .frame(height: 30)
        .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 7))
    }

    private func open(_ entry: ShelfStore.Entry) {
        if entry.item.isAudio { model.play(entry); showAudio() }
        else { NSWorkspace.shared.open(entry.url) }
    }
}
