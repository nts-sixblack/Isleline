import Foundation

@main
struct DomainChecks {
    static func main() async throws {
        try testFocus()
        try await testShelf()
        print("PASS: focus deadline, pause/resume, persistence, and Shelf import/reload/export/overwrite/removal")
    }

    static func testFocus() throws {
        let start = Date(timeIntervalSince1970: 1000)
        var timer = FocusRun(seconds: 60)
        try check(timer.remaining(at: start) == 60 && !timer.hasProgress, "New timer")
        timer.start(at: start)
        let pause = start.addingTimeInterval(22)
        timer.pause(at: pause)
        try check(!timer.isRunning && timer.remaining(at: pause.addingTimeInterval(10)) == 38, "Pause holds elapsed progress")
        let resume = pause.addingTimeInterval(10)
        timer.start(at: resume)
        let bytes = try JSONEncoder().encode(timer)
        var restored = try JSONDecoder().decode(FocusRun.self, from: bytes)
        try check(restored == timer, "Timer round-trip")
        let wake = resume.addingTimeInterval(100)
        try check(restored.finishIfNeeded(at: wake), "Timer completes after sleep")
        try check(restored.remaining(at: wake) == 0 && !restored.finishIfNeeded(at: wake), "Completion happens once")
        restored.start(at: wake)
        try check(restored.remaining(at: wake) == 60 && restored.isRunning, "Start again")
    }

    static func testShelf() async throws {
        let files = FileManager.default
        let root = files.temporaryDirectory.appending(path: "Isleline-checks-\(UUID())", directoryHint: .isDirectory)
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: root) }
        let location = root.appending(path: "Shelf", directoryHint: .isDirectory)
        let store = ShelfStore(root: location)
        let input = root.appending(path: "Ghi chú.txt")
        let output = root.appending(path: "Export.txt")
        let source = Data("Isleline".utf8)
        try source.write(to: input)

        let first = try await store.add(input)
        let second = try await store.add(input)
        try check(first.id != second.id && first.item.name == second.item.name, "Keep same-name imports separately")
        let reopened = try await ShelfStore(root: location).entries()
        try check(Set(reopened.map(\.id)) == Set([first.id, second.id]), "Both copies survive reload")

        try await store.export(first, to: output)
        let exported = try Data(contentsOf: output)
        try check(exported == source, "Export exact content")
        try Data("Overwrite me".utf8).write(to: output)
        try await store.export(second, to: output)
        let replaced = try Data(contentsOf: output)
        try check(replaced == source, "Replace confirmed destination")

        do {
            _ = try await store.add(root)
            throw CheckFailure(message: "Reject folders")
        } catch ShelfError.fileRequired {}
        do {
            _ = try await store.add(input, audioOnly: true)
            throw CheckFailure(message: "Reject text from audio import")
        } catch ShelfError.audioRequired {}

        try await store.remove(first)
        let remaining = try await store.entries()
        try check(remaining.map(\.id) == [second.id], "Remove the selected copy")
        let original = try Data(contentsOf: input)
        try check(original == source, "Keep the original file")
    }

    static func check(_ condition: Bool, _ message: String) throws {
        if !condition { throw CheckFailure(message: message) }
    }
}

struct CheckFailure: LocalizedError {
    var message: String
    var errorDescription: String? { message }
}
