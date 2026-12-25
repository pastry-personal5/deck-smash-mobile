import Foundation

private let bookmarkKey = "folderBookmark"

func saveBookmark(of folder: URL) throws {
    guard folder.startAccessingSecurityScopedResource() else {
        throw CocoaError(.fileReadNoPermission)
    }
    defer { folder.stopAccessingSecurityScopedResource() }
    let data = try folder.bookmarkData(options: .minimalBookmark)
    UserDefaults.standard.set(data, forKey: bookmarkKey)
}

@MainActor
func testSavedFolder(log: ProbeLog) async {
    guard let bookmark = UserDefaults.standard.data(forKey: bookmarkKey) else {
        return log.add("No folder saved yet")
    }
    for await message in folderTest(bookmark) {
        log.add(message)
    }
}

/// Runs in the background, because a coordinated read waits for the download.
private func folderTest(_ bookmark: Data) -> AsyncStream<String> {
    AsyncStream { output in
        Task.detached {
            do {
                try testFolder(bookmark) { output.yield($0) }
            } catch {
                output.yield("Folder FAILED: \(error)")
            }
            output.finish()
        }
    }
}

private func testFolder(_ bookmark: Data, report: (String) -> Void) throws {
    var isStale = false
    let folder = try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale)
    let hasAccess = folder.startAccessingSecurityScopedResource()
    defer { if hasAccess { folder.stopAccessingSecurityScopedResource() } }
    report("Bookmark opened: \(folder.lastPathComponent), stale: \(isStale), access: \(hasAccess)")

    let written = "Written \(Date.now.ISO8601Format())\n"
    try coordinate(writing: folder.appending(path: "from-phone.txt")) {
        try Data(written.utf8).write(to: $0)
    }
    report("Wrote from-phone.txt")

    let files = try coordinate(reading: folder) {
        try FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil)
    }
    report("Files: \(files.count)")
    for file in files {
        do {
            try read(file, report: report)
        } catch {
            report("\(file.lastPathComponent) FAILED: \(error)")
        }
    }
}

private func read(_ file: URL, report: (String) -> Void) throws {
    let values = try file.resourceValues(forKeys: [
        .isDirectoryKey, .ubiquitousItemDownloadingStatusKey,
    ])
    guard values.isDirectory != true else { return }
    let status = values.ubiquitousItemDownloadingStatus
    if status == .notDownloaded {
        do {
            try FileManager.default.startDownloadingUbiquitousItem(at: file)
            report("\(file.lastPathComponent): download requested")
        } catch {
            report("\(file.lastPathComponent): download request FAILED: \(error)")
        }
    }
    let start = ContinuousClock.now
    let data = try coordinate(reading: file) { try Data(contentsOf: $0) }
    let text = String(bytes: data.prefix(60), encoding: .utf8) ?? "not text"
    report(
        """
        \(file.lastPathComponent): was \(status?.rawValue ?? "not in iCloud"), \
        read \(data.count) bytes in \(ContinuousClock.now - start): \(text)
        """)
}

private func coordinate<T>(reading url: URL, _ body: (URL) throws -> T) throws -> T {
    var error: NSError?
    var result: Result<T, any Error>?
    NSFileCoordinator().coordinate(readingItemAt: url, error: &error) { url in
        result = Result { try body(url) }
    }
    if let error { throw error }
    guard let result else { throw CocoaError(.fileReadUnknown) }
    return try result.get()
}

private func coordinate(writing url: URL, _ body: (URL) throws -> Void) throws {
    var error: NSError?
    var result: Result<Void, any Error>?
    NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &error) {
        result = Result { [url = $0] in try body(url) }
    }
    if let error { throw error }
    guard let result else { throw CocoaError(.fileWriteUnknown) }
    try result.get()
}
