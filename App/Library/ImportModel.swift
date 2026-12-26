import Application
import Domain
import Foundation
import Observation

/// Files on their way into the app, from the file picker, Files or AirDrop.
@MainActor @Observable
final class ImportModel {
    struct Refusal: Identifiable {
        let id = UUID()
        let file: String
        /// Nothing if iOS could not open the file.
        let reason: DeckFileError?
    }

    struct Progress: Equatable {
        let file: Int
        let total: Int
    }

    /// Whether the import preview is on screen.
    private(set) var isOpen = false
    /// While files are read.
    private(set) var progress: Progress?
    private(set) var preview: ImportPreview?
    private(set) var refusals: [Refusal] = []
    private(set) var isSaving = false
    var didFail = false

    /// Files opened before this is set wait for it.
    @ObservationIgnored var importDeck: ImportDeck? { didSet { readWaiting() } }
    @ObservationIgnored var onSaved: () async -> Void = {}

    private var files: [ImportDeck.ChosenFile] = []
    private var waiting: [URL] = []
    private var reading: Task<Void, Never>?

    var canSave: Bool {
        progress == nil && !isSaving && preview?.hasChanges == true && preview?.isAnswered == true
    }

    /// Adds the files to the open preview, or opens one.
    func open(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        waiting += urls
        isOpen = true
        readWaiting()
    }

    func answer(_ question: ImportPreview.Question, _ answer: ImportPreview.Answer) {
        preview?.answers[question] = answer
    }

    func cancel() {
        guard !isSaving else { return }
        waiting.forEach(Self.deleteInboxCopy)
        waiting = []
        close()
    }

    func save(at moment: Moment = .now) async {
        guard canSave, let importDeck, let preview else { return }
        isSaving = true
        do {
            try await importDeck.save(files, renames: preview.renames, at: moment)
            await onSaved()
            isSaving = false
            close()
            // Opened while saving.
            let later = waiting
            waiting = []
            open(later)
        } catch {
            isSaving = false
            didFail = true
            readWaiting()
        }
    }

    private func close() {
        reading?.cancel()
        reading = nil
        progress = nil
        preview = nil
        files = []
        refusals = []
        isOpen = false
    }

    private func readWaiting() {
        guard let importDeck, !waiting.isEmpty, reading == nil, !isSaving else { return }
        // Set at once, so that the open preview cannot be saved without the new files.
        progress = Progress(file: 1, total: waiting.count)
        reading = Task {
            var count = 0
            // Files opened after a cancel belong to the next reading.
            while !Task.isCancelled, !waiting.isEmpty {
                count += 1
                progress = Progress(file: count, total: count + waiting.count - 1)
                await read(waiting.removeFirst(), with: importDeck)
            }
            if Task.isCancelled { return }
            let answers = preview?.answers ?? [:]
            let new = try? await importDeck.preview(files, answers: answers)
            if Task.isCancelled { return }
            preview = new
            if new == nil { didFail = true }
            progress = nil
            reading = nil
            readWaiting()
        }
    }

    private func read(_ url: URL, with importDeck: ImportDeck) async {
        let hasAccess = url.startAccessingSecurityScopedResource()
        defer {
            if hasAccess { url.stopAccessingSecurityScopedResource() }
            Self.deleteInboxCopy(url)
        }
        do {
            let file = try await importDeck.read(url)
            if Task.isCancelled || files.contains(where: { $0.file.hash == file.file.hash }) {
                return
            }
            files.append(file)
        } catch {
            if Task.isCancelled { return }
            refusals.append(
                Refusal(file: url.lastPathComponent, reason: error as? DeckFileError))
        }
    }

    /// iOS leaves copies of some opened files in this folder. The user's own files are elsewhere.
    private static func deleteInboxCopy(_ url: URL) {
        let inbox = URL.documentsDirectory.appending(path: "Inbox").resolvingSymlinksInPath()
        if url.resolvingSymlinksInPath().deletingLastPathComponent().path == inbox.path {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

extension Moment {
    static var now: Moment { Moment(.now, in: .current) }

    init(_ date: Date, in zone: TimeZone) {
        self.init(
            time: Int64(date.timeIntervalSince1970 * 1_000),
            offset: zone.secondsFromGMT(for: date) / 60)
    }
}
