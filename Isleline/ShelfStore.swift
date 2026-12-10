import AppKit
import UniformTypeIdentifiers

actor ShelfStore {
    struct Entry: Identifiable, Equatable {
        let item: ShelfItem
        let url: URL
        var id: UUID { item.id }
    }

    private let root: URL
    private let files = FileManager.default

    init(root: URL = URL.applicationSupportDirectory.appending(path: "Isleline/Shelf", directoryHint: .isDirectory)) {
        self.root = root
    }

    func entries() throws -> [Entry] {
        guard files.fileExists(atPath: root.path) else { return [] }
        let folders = try files.contentsOfDirectory(at: root, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
        return try folders.sorted { $0.lastPathComponent > $1.lastPathComponent }.compactMap { folder in
            guard let suffix = folder.lastPathComponent.split(separator: "_").last,
                  let id = UUID(uuidString: String(suffix)),
                  let url = try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).first else { return nil }
            return Self.entry(for: url, id: id)
        }
    }

    func add(_ source: URL, audioOnly: Bool = false) throws -> Entry {
        guard source.isFileURL else { throw ShelfError.fileRequired }
        let access = source.startAccessingSecurityScopedResource()
        defer { if access { source.stopAccessingSecurityScopedResource() } }

        let id = UUID()
        let item = Self.entry(for: source, id: id)
        guard !audioOnly || item.item.isAudio else { throw ShelfError.audioRequired }
        try files.createDirectory(at: root, withIntermediateDirectories: true)

        let stamp = String(format: "%016lld", Int64(Date().timeIntervalSince1970 * 1000))
        let final = root.appending(path: "\(stamp)_\(id.uuidString)", directoryHint: .isDirectory)
        let staging = root.appending(path: ".\(id.uuidString)", directoryHint: .isDirectory)
        try files.createDirectory(at: staging, withIntermediateDirectories: false)
        defer { try? files.removeItem(at: staging) }

        var coordinatorError: NSError?
        var copyResult: Result<Void, Error>?
        NSFileCoordinator().coordinate(readingItemAt: source, options: [], error: &coordinatorError) { url in
            copyResult = Result {
                let resource = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                guard resource.isRegularFile == true, resource.isSymbolicLink != true else {
                    throw ShelfError.fileRequired
                }
                try files.copyItem(at: url, to: staging.appending(path: item.item.name))
            }
        }
        if let coordinatorError { throw coordinatorError }
        guard let copyResult else { throw ShelfError.fileRequired }
        try copyResult.get()
        try files.moveItem(at: staging, to: final)
        return Entry(item: item.item, url: final.appending(path: item.item.name))
    }

    func remove(_ entry: Entry) throws {
        try files.removeItem(at: entry.url.deletingLastPathComponent())
    }

    func export(_ entry: Entry, to destination: URL) throws {
        let accessed = destination.startAccessingSecurityScopedResource()
        defer { if accessed { destination.stopAccessingSecurityScopedResource() } }
        var coordinationError: NSError?
        var result: Result<Void, Error>?
        NSFileCoordinator().coordinate(writingItemAt: destination, options: .forReplacing, error: &coordinationError) { url in
            result = Result {
                if !files.fileExists(atPath: url.path) {
                    try files.copyItem(at: entry.url, to: url)
                    return
                }
                let replacementDirectory = try files.url(
                    for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: url, create: true
                )
                defer { try? files.removeItem(at: replacementDirectory) }
                let replacement = replacementDirectory.appending(path: entry.item.name)
                try files.copyItem(at: entry.url, to: replacement)
                _ = try files.replaceItemAt(url, withItemAt: replacement)
            }
        }
        if let coordinationError { throw coordinationError }
        guard let result else { throw ShelfError.fileRequired }
        try result.get()
    }

    private static func entry(for url: URL, id: UUID) -> Entry {
        let type = UTType(filenameExtension: url.pathExtension)
        let item = ShelfItem(id: id, name: url.lastPathComponent, isAudio: type?.conforms(to: .audio) == true)
        return Entry(item: item, url: url)
    }
}

enum ShelfError: LocalizedError {
    case fileRequired, audioRequired, cannotPlay

    var errorDescription: String? {
        switch self {
        case .fileRequired: String(localized: "Choose a regular file.")
        case .audioRequired: String(localized: "Choose a supported audio file.")
        case .cannotPlay: String(localized: "This audio file could not be played.")
        }
    }
}
