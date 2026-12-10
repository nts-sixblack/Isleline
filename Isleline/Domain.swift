import Foundation

enum IslandPage: String, CaseIterable, Identifiable {
    case today, audio, focus, shelf
    var id: Self { self }

    var title: String {
        switch self {
        case .today: String(localized: "Today")
        case .audio: String(localized: "Audio")
        case .focus: String(localized: "Focus")
        case .shelf: String(localized: "Shelf")
        }
    }

    var symbol: String {
        switch self {
        case .today: "rectangle.grid.2x2"
        case .audio: "waveform"
        case .focus: "timer"
        case .shelf: "tray"
        }
    }
}

enum DisplayChoice: String, CaseIterable, Identifiable {
    case primary, withNotch, pointer
    var id: Self { self }

    var title: String {
        switch self {
        case .primary: String(localized: "Main display")
        case .withNotch: String(localized: "Prefer notched display")
        case .pointer: String(localized: "Follow the pointer")
        }
    }
}

enum FocusPhase: String, Codable, CaseIterable, Identifiable {
    case work, rest
    var id: Self { self }

    var title: String {
        switch self {
        case .work: String(localized: "Focus")
        case .rest: String(localized: "Break")
        }
    }
}

struct FocusRun: Codable, Equatable {
    var phase: FocusPhase = .work
    private(set) var total: Int
    private(set) var paused: Int
    private(set) var deadline: Date?

    init(phase: FocusPhase = .work, seconds: Int) {
        self.phase = phase
        total = max(1, seconds)
        paused = total
    }

    var isRunning: Bool { deadline != nil }
    var hasProgress: Bool { isRunning || paused != total }

    func remaining(at date: Date) -> Int {
        guard let deadline else { return paused }
        return min(total, max(0, Int(ceil(deadline.timeIntervalSince(date)))))
    }

    mutating func start(at date: Date) {
        guard !isRunning else { return }
        if paused == 0 { paused = total }
        deadline = date.addingTimeInterval(TimeInterval(paused))
    }

    mutating func pause(at date: Date) {
        paused = remaining(at: date)
        deadline = nil
    }

    mutating func finishIfNeeded(at date: Date) -> Bool {
        guard isRunning, remaining(at: date) == 0 else { return false }
        pause(at: date)
        return true
    }
}

struct ShelfItem: Codable, Equatable, Identifiable {
    let id: UUID
    let name: String
    let isAudio: Bool
}

func clockText(_ seconds: Int) -> String {
    let value = max(0, seconds)
    return "\(value / 60):\(String(format: "%02d", value % 60))"
}
