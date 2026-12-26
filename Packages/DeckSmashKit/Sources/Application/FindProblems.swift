import Domain
import Foundation

/// Looks through all decks for what cannot be shown or played.
public actor FindProblems {
    private struct File: Hashable {
        let package, name: String
        let isClip: Bool
    }

    private let store: any Store
    private let library: any PackageLibrary
    /// Not read again, because a kept deck file never changes.
    private var fine: Set<File> = []

    public init(store: any Store, library: any PackageLibrary) {
        self.store = store
        self.library = library
    }

    /// The first time, this reads every clip and image, which takes a while. Stops when cancelled.
    public func problems(canPlay: @Sendable (Data) -> Bool) async throws -> [Problem] {
        var (list, files) = try lookThroughCards()
        for (package, files) in Dictionary(grouping: files, by: \.key.package) {
            // A sync can have removed the deck or replaced its file since the cards were read.
            guard try library.kept().contains(package) else { continue }
            let media = library.media(of: package)
            for (file, cards) in files where !fine.contains(file) {
                try Task.checkCancellation()
                guard let kind = await problem(with: file, in: media, canPlay: canPlay) else {
                    fine.insert(file)
                    continue
                }
                for card in cards { list.add(kind, file: file.name, card: card) }
            }
        }
        return list.problems
    }

    /// The problems that the cards show by themselves, and the media they need.
    private nonisolated func lookThroughCards() throws -> (ProblemList, [File: Set<CardID>]) {
        var list = ProblemList()
        var files: [File: Set<CardID>] = [:]
        try store.read { tables in
            let packages = try tables.packages()
            addHidden(packages, to: &list)
            let missing = Dictionary(
                uniqueKeysWithValues: packages.filter { !$0.isOnDevice }.map { ($0.hash, $0.file) })
            for deck in try tables.decks() {
                for card in try tables.cards(in: deck.name) {
                    try Task.checkCancellation()
                    guard let (note, type) = try tables.note(of: card) else { continue }
                    let renderer = CardRenderer(note: note, type: type, card: card.id)
                    let sides = [renderer.render(.question), renderer.render(.answer)]
                    // Too many decks have scripts on every card. The import preview names them.
                    for feature in Set(sides.flatMap(\.features)) where feature != .scripts {
                        list.add(.feature(feature), card: card.id)
                    }
                    // One reason for all media of the file.
                    if let file = missing[card.package] {
                        list.add(.missingFile, file: file, card: card.id)
                        continue
                    }
                    let clips = sides.flatMap(\.sounds).map { ($0.file, true) }
                    for (name, isClip) in clips + sides.flatMap(\.images).map({ ($0, false) }) {
                        let file = File(package: card.package, name: name, isClip: isClip)
                        files[file, default: []].insert(card.id)
                    }
                }
            }
        }
        return (list, files)
    }

    /// Without cards, the decks of a package are not on Home, so no card can lead to it.
    private nonisolated func addHidden(_ packages: [PackageStatus], to list: inout ProblemList) {
        for package in packages where !package.hasCards {
            list.add(.missingFile, file: package.file, card: nil)
        }
    }

    private nonisolated func problem(
        with file: File, in media: PackageMedia, canPlay: (Data) -> Bool
    ) async -> Problem.Kind? {
        if !file.isClip, file.name.prefixMatch(of: /(?i)(https?:)?\/\//) != nil {
            return .webImages
        }
        guard let data = await media.data(file.name) else {
            return file.isClip ? .missingClips : .missingImages
        }
        return !file.isClip || canPlay(data) ? nil : .unplayableClips
    }
}
