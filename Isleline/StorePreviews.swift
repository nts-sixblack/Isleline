#if DEBUG
import AppKit
import AVFoundation
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@MainActor
enum StorePreviews {
    static func run(destination: URL) {
        NSApplication.shared.setActivationPolicy(.accessory)
        Task { @MainActor in
            do {
                try await export(destination: destination)
                exit(EXIT_SUCCESS)
            } catch {
                print(error.localizedDescription)
                exit(EXIT_FAILURE)
            }
        }
        NSApplication.shared.run()
    }

    private static func export(destination: URL) async throws {
        let files = FileManager.default
        let fixture = files.temporaryDirectory.appending(path: "Isleline-preview-\(UUID())", directoryHint: .isDirectory)
        try files.createDirectory(at: fixture, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: fixture) }
        let suite = "Isleline-preview-\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else { throw CocoaError(.fileReadUnknown) }
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = AppModel(defaults: defaults, shelf: ShelfStore(root: fixture.appending(path: "Shelf")))
        model.battery = BatteryStatus(fraction: 0.82, charging: false, pluggedIn: false, minutes: 372)
        model.audio.preview(route: AudioRoute(name: "MacBook Speakers", volume: 0.62, canSetVolume: true, muted: false, canMute: true))
        let state = DashboardState()
        let actions = IslandActions(importFiles: { _ in }, exportFile: { _ in }, showSettings: {},
                                    showDashboard: {}, quit: {})

        try files.createDirectory(at: destination, withIntermediateDirectories: true)
        let audio = fixture.appending(path: "Morning Light.wav")
        try makeAudio(at: audio, seconds: 181)
        let note = fixture.appending(path: "Project outline.txt")
        try "Introduction\nDesign notes\nNext steps".write(to: note, atomically: true, encoding: .utf8)
        let checklist = fixture.appending(path: "Launch checklist.md")
        try "Prepare release notes\nReview support page".write(to: checklist, atomically: true, encoding: .utf8)
        model.importFiles([audio, note, checklist], audioOnly: false)
        while model.isImporting { try await Task.sleep(for: .milliseconds(25)) }
        if let selection = model.items.first(where: \.item.isAudio) {
            try model.player.load(selection, autoplay: false)
            model.player.seek(72)
        }

        for (index, page) in [IslandPage.today, .audio, .focus, .shelf].enumerated() {
            model.page = page
            state.page = DashboardPage(page)
            if page == .focus {
                model.preferences.note = "Finish the outline before the break."
                model.toggleFocus()
            }
            let view = PreviewDesktop(model: model, state: state, actions: actions)
                .environment(\.locale, Locale(identifier: "en_US"))
                .environment(\.colorScheme, .dark)
                .frame(width: 1440, height: 900)
            let image = try await capture(view, scratch: fixture.appending(path: "capture.png"))
            let url = destination.appending(path: "0\(index + 1)-\(page.rawValue).png")
            guard let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
                throw CocoaError(.fileWriteUnknown)
            }
            CGImageDestinationAddImage(output, image, nil)
            guard CGImageDestinationFinalize(output) else { throw CocoaError(.fileWriteUnknown) }
            if page == .focus { model.toggleFocus(); model.resetFocus() }
        }
    }

    private static func capture<V: View>(_ view: V, scratch: URL) async throws -> CGImage {
        let rect = NSRect(x: 0, y: 0, width: 1440, height: 900)
        let window = NSWindow(contentRect: rect, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.hasShadow = false
        window.level = .floating
        window.contentView = NSHostingView(rootView: view)
        window.center()
        window.orderFrontRegardless()
        defer { window.orderOut(nil) }
        try await Task.sleep(for: .milliseconds(450))

        let capture = Process()
        capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        capture.arguments = ["-x", "-o", "-a", "-l", String(window.windowNumber), scratch.path]
        try capture.run()
        capture.waitUntilExit()
        guard capture.terminationStatus == 0,
              let source = CGImageSourceCreateWithURL(scratch as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let rgb = CGContext(data: nil, width: 2880, height: 1800, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else {
            throw CocoaError(.fileWriteUnknown)
        }
        rgb.interpolationQuality = .high
        rgb.draw(image, in: CGRect(x: 0, y: 0, width: 2880, height: 1800))
        guard let result = rgb.makeImage() else { throw CocoaError(.fileWriteUnknown) }
        return result
    }

    static func makeAudio(at url: URL, seconds: Double) throws {
        let format = AVAudioFormat(standardFormatWithSampleRate: 22_050, channels: 1)!
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = Int(seconds * format.sampleRate)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!
        for offset in stride(from: 0, to: frames, by: 4096) {
            buffer.frameLength = AVAudioFrameCount(min(4096, frames - offset))
            if let samples = buffer.floatChannelData?[0] {
                for index in 0..<Int(buffer.frameLength) {
                    samples[index] = sin(Float((offset + index) % 100) * 2 * .pi / 100) * 0.03
                }
            }
            try file.write(from: buffer)
        }
    }
}

private struct PreviewDesktop: View {
    @ObservedObject var model: AppModel
    @ObservedObject var state: DashboardState
    @State private var islandHeight = IslandAppearance.initialContentHeight
    var actions: IslandActions

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [
                Color(red: 0.15, green: 0.27, blue: 0.29),
                Color(red: 0.09, green: 0.17, blue: 0.24),
                Color(red: 0.14, green: 0.13, blue: 0.24)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                for index in 0..<11 {
                    let gap = CGFloat(index) * 27
                    var arc = Path()
                    arc.move(to: CGPoint(x: -150, y: size.height - 200 + gap))
                    arc.addCurve(to: CGPoint(x: size.width + 120, y: 135 + gap),
                                 control1: CGPoint(x: 520, y: size.height - 760 + gap),
                                 control2: CGPoint(x: 760, y: size.height + 40 + gap))
                    context.stroke(arc, with: .color(.white.opacity(0.035)), lineWidth: 1)
                }
            }

            VStack {
                HStack(spacing: 18) {
                    Text("Isleline").fontWeight(.semibold)
                    Text("Edit")
                    Spacer()
                    Image("StatusGlyph").resizable().scaledToFit().frame(width: 18, height: 16)
                    Image(systemName: "wifi")
                    Image(systemName: "control.center")
                    Text(Date.now.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()))
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Ink.primary)
                .padding(.horizontal, 22)
                .frame(height: 31)
                .background(.black.opacity(0.22))

                Spacer()
            }

            VStack(spacing: 0) {
                HStack(spacing: 7) {
                    ForEach([Color(red: 1, green: 0.38, blue: 0.34), .yellow, .green], id: \.self) { color in
                        Circle().fill(color).frame(width: 11, height: 11)
                    }
                    Spacer()
                    Text("Isleline").font(.system(size: 12, weight: .medium)).foregroundStyle(Ink.secondary)
                    Spacer()
                    Color.clear.frame(width: 47, height: 11)
                }
                .padding(.horizontal, 14)
                .frame(height: 32)
                .background(Ink.background)
                Rectangle().fill(Ink.edge).frame(height: 1)
                Dashboard(state: state, model: model, actions: actions, openIsland: {})
                    .frame(height: 468)
            }
            .frame(width: 669)
            .clipShape(RoundedRectangle(cornerRadius: 13))
            .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(.white.opacity(0.17), lineWidth: 1) }
            .shadow(color: .black.opacity(0.47), radius: 32, y: 18)
            .position(x: 778, y: 630)

            IslandView(model: model, preferences: model.preferences, player: model.player, audio: model.audio,
                       externalMedia: model.externalMedia,
                       appearance: IslandAppearance(expanded: true, expansion: 1, expandedHeight: islandHeight),
                       actions: actions, toggle: {}, hover: { _ in }, contentHeightChanged: { islandHeight = $0 })
                .frame(width: IslandAppearance.regularExpandedWidth, height: islandHeight)
                .shadow(color: .black.opacity(0.36), radius: 28, y: 14)
                .position(x: 720, y: 42 + islandHeight / 2)
        }
    }
}
#endif
