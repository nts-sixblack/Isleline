import AppKit
import Combine
import CoreAudio
import AudioToolbox

struct AudioRoute: Equatable {
    var name: String = ""
    var volume: Double?
    var canSetVolume = false
    var muted: Bool?
    var canMute = false

    var symbol: String {
        guard let volume else { return "speaker" }
        if muted == true || volume == 0 { return "speaker.slash.fill" }
        if volume < 0.34 { return "speaker.wave.1.fill" }
        if volume < 0.67 { return "speaker.wave.2.fill" }
        return "speaker.wave.3.fill"
    }
}

@MainActor
final class SystemAudio: ObservableObject {
    @Published private(set) var route = AudioRoute()
    @Published private(set) var playingApps: [String] = []
    var onExternalChange: ((AudioRoute) -> Void)?
    var onOutputChange: ((AudioRoute) -> Void)?

    var playbackTitle: String? {
        guard let first = playingApps.first else { return nil }
        return playingApps.count == 1 ? first : String(localized: "Multiple audio apps")
    }

    private let system = AudioObjectID(kAudioObjectSystemObject)
    private var device = AudioObjectID(kAudioObjectUnknown)
    private var subscriptions: [(AudioObjectID, AudioObjectPropertyAddress)] = []
    private var controls: [AudioObjectPropertyAddress] = []
    private var muteControl: AudioObjectPropertyAddress?
    private var suppressionDeadline = Date.distantPast
    private var monitorsPlayback = false
    private var processListeners: Set<AudioObjectID> = []
    private var playbackRefresh: Task<Void, Never>?

    private lazy var listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        Task { @MainActor in self?.refresh() }
    }

    private lazy var playbackListener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
        Task { @MainActor in self?.schedulePlaybackRefresh() }
    }

    #if DEBUG
    func preview(route: AudioRoute) { self.route = route }
    #endif

    func start() {
        guard subscriptions.isEmpty else { return }
        subscribe(system, address(kAudioHardwarePropertyDefaultOutputDevice))
        refresh()
    }

    func stop() {
        setPlaybackMonitoring(false)
        for (object, property) in subscriptions {
            var property = property
            AudioObjectRemovePropertyListenerBlock(object, &property, .main, listener)
        }
        subscriptions.removeAll()
        device = AudioObjectID(kAudioObjectUnknown)
    }

    func setPlaybackMonitoring(_ enabled: Bool) {
        guard #available(macOS 14.2, *), enabled != monitorsPlayback else { return }
        monitorsPlayback = enabled
        var list = address(kAudioHardwarePropertyProcessObjectList)
        var output = address(kAudioProcessPropertyIsRunningOutput)
        if enabled {
            AudioObjectAddPropertyListenerBlock(system, &list, .main, playbackListener)
            refreshPlayback()
        } else {
            playbackRefresh?.cancel()
            playbackRefresh = nil
            AudioObjectRemovePropertyListenerBlock(system, &list, .main, playbackListener)
            for process in processListeners {
                AudioObjectRemovePropertyListenerBlock(process, &output, .main, playbackListener)
            }
            processListeners.removeAll()
            playingApps = []
        }
    }

    func schedulePlaybackRefresh() {
        guard #available(macOS 14.2, *), monitorsPlayback, playbackRefresh == nil else { return }
        playbackRefresh = Task { [weak self] in
            // Coalesce short system sounds and let app audio settle after a pause.
            try? await Task.sleep(for: .milliseconds(600))
            guard let self, !Task.isCancelled else { return }
            playbackRefresh = nil
            refreshPlayback()
        }
    }

    @available(macOS 14.2, *)
    private func refreshPlayback() {
        var list = address(kAudioHardwarePropertyProcessObjectList)
        var bytes: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &list, 0, nil, &bytes) == noErr else { return }
        var processes = [AudioObjectID](repeating: 0, count: Int(bytes) / MemoryLayout<AudioObjectID>.stride)
        if !processes.isEmpty {
            let status = processes.withUnsafeMutableBytes {
                AudioObjectGetPropertyData(system, &list, 0, nil, &bytes, $0.baseAddress!)
            }
            guard status == noErr else { return }
        }
        let current = Set(processes.prefix(Int(bytes) / MemoryLayout<AudioObjectID>.stride))
        var output = address(kAudioProcessPropertyIsRunningOutput)
        for process in processListeners.subtracting(current) {
            AudioObjectRemovePropertyListenerBlock(process, &output, .main, playbackListener)
            processListeners.remove(process)
        }
        for process in current.subtracting(processListeners) {
            if AudioObjectAddPropertyListenerBlock(process, &output, .main, playbackListener) == noErr {
                processListeners.insert(process)
            }
        }

        let activePIDs = current.compactMap { process -> pid_t? in
            guard read(process, output, default: UInt32(0)) == 1,
                  let pid = read(process, address(kAudioProcessPropertyPID), default: pid_t(0)),
                  pid > 0, pid != ProcessInfo.processInfo.processIdentifier else { return nil }
            return pid
        }
        let regularApps = activePIDs.isEmpty ? [] : NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular
        }
        let apps = activePIDs.compactMap { pid -> String? in
            guard let app = NSRunningApplication(processIdentifier: pid) else { return nil }
            if let identifier = app.bundleIdentifier {
                let parent = regularApps
                    .filter { candidate in
                        guard let bundle = candidate.bundleIdentifier else { return false }
                        return identifier.hasPrefix(bundle + ".")
                    }
                    .max { ($0.bundleIdentifier?.count ?? 0) < ($1.bundleIdentifier?.count ?? 0) }
                if let name = parent?.localizedName { return name }
            }
            return app.localizedName
        }
        let names = apps.isEmpty && !activePIDs.isEmpty ? [String(localized: "Other audio")]
            : Set(apps).sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        if names != playingApps { playingApps = names }
    }

    private func address(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
        element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
    }

    private func subscribe(_ object: AudioObjectID, _ property: AudioObjectPropertyAddress) {
        var property = property
        if AudioObjectAddPropertyListenerBlock(object, &property, .main, listener) == noErr {
            subscriptions.append((object, property))
        }
    }

    private func volumeProperties() -> [AudioObjectPropertyAddress] {
        let virtual = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume, scope: kAudioObjectPropertyScopeOutput)
        let main = address(kAudioDevicePropertyVolumeScalar, scope: kAudioObjectPropertyScopeOutput)
        if exists(device, virtual) { return [virtual] }
        if exists(device, main) { return [main] }
        let channels = (1...2).map {
            address(kAudioDevicePropertyVolumeScalar, scope: kAudioObjectPropertyScopeOutput, element: UInt32($0))
        }
        return channels.filter { exists(device, $0) }
    }

    private func refresh() {
        let newDevice = read(system, address(kAudioHardwarePropertyDefaultOutputDevice), default: AudioObjectID(0)) ?? 0
        let sameDevice = newDevice == device

        if !sameDevice {
            for (object, property) in subscriptions where object == device {
                var property = property
                AudioObjectRemovePropertyListenerBlock(object, &property, .main, listener)
            }
            subscriptions.removeAll { $0.0 == device }
            device = newDevice
            controls = []
            muteControl = nil
            if device != 0 {
                controls = volumeProperties()
                controls.forEach { subscribe(device, $0) }
                let mute = address(kAudioDevicePropertyMute, scope: kAudioObjectPropertyScopeOutput)
                if exists(device, mute) {
                    muteControl = mute
                    subscribe(device, mute)
                }
                subscribe(device, address(kAudioObjectPropertyName))
            }
        }

        let values = controls.compactMap { read(device, $0, default: Float32(0)) }
        let volume = values.isEmpty ? nil : Double(values.max() ?? 0)
        let muted = muteControl.flatMap { read(device, $0, default: UInt32(0)).map { $0 != 0 } }
        let name = device == 0 ? "" : deviceName()
        let current = AudioRoute(
            name: name, volume: volume,
            canSetVolume: !controls.isEmpty && controls.allSatisfy { isSettable(device, $0) },
            muted: muted, canMute: muteControl.map { isSettable(device, $0) } ?? false
        )
        let previous = route
        guard current != previous else { return }
        route = current
        if !sameDevice, !previous.name.isEmpty, !current.name.isEmpty {
            onOutputChange?(current)
            schedulePlaybackRefresh()
        } else if sameDevice, Date() >= suppressionDeadline,
           previous.volume != current.volume || previous.muted != current.muted {
            onExternalChange?(current)
        }
    }

    func setVolume(_ value: Double) {
        guard route.canSetVolume else { return }
        suppressionDeadline = Date().addingTimeInterval(0.35)
        let target = Float32(min(max(value, 0), 1))
        let values = controls.compactMap { read(device, $0, default: Float32(0)) }
        if target > 0, route.muted == true, route.canMute, let muteControl {
            write(device, muteControl, UInt32(0))
        }
        if target > 0, controls.count == 2, values.count == 2, let loudest = values.max(), loudest > 0 {
            // Use the loudest channel as the anchor to preserve the current stereo balance.
            for (control, value) in zip(controls, values) {
                write(device, control, target * (value / loudest))
            }
        } else {
            controls.forEach { write(device, $0, target) }
        }
        refresh()
    }

    func toggleMute() {
        guard route.canMute, let muteControl else { return }
        suppressionDeadline = Date().addingTimeInterval(0.35)
        write(device, muteControl, UInt32(route.muted == true ? 0 : 1))
        refresh()
    }

    private func deviceName() -> String {
        var property = address(kAudioObjectPropertyName)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(device, &property, 0, nil, &size, &value) == noErr else {
            return ""
        }
        return value.map { $0.takeRetainedValue() as String } ?? ""
    }

    private func exists(_ object: AudioObjectID, _ property: AudioObjectPropertyAddress) -> Bool {
        var property = property
        return AudioObjectHasProperty(object, &property)
    }

    private func isSettable(_ object: AudioObjectID, _ property: AudioObjectPropertyAddress) -> Bool {
        var property = property
        var value = DarwinBoolean(false)
        return AudioObjectIsPropertySettable(object, &property, &value) == noErr && value.boolValue
    }

    private func read<Value>(_ object: AudioObjectID, _ property: AudioObjectPropertyAddress, default value: Value) -> Value? {
        var property = property
        var size = UInt32(MemoryLayout<Value>.size)
        var result = value
        let status = withUnsafeMutableBytes(of: &result) { bytes in
            AudioObjectGetPropertyData(object, &property, 0, nil, &size, bytes.baseAddress!)
        }
        return status == noErr ? result : nil
    }

    private func write<Value>(_ object: AudioObjectID, _ property: AudioObjectPropertyAddress, _ value: Value) {
        var property = property
        withUnsafeBytes(of: value) { bytes in
            _ = AudioObjectSetPropertyData(object, &property, 0, nil, UInt32(bytes.count), bytes.baseAddress!)
        }
    }
}
