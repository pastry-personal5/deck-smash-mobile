import Application
import Domain
import Foundation
import Testing

/// The central promise: devices that have the same entries show the same thing.
@Suite struct AnyOrderTests {
    /// Repeats the same order for the same seed, so that a failure can be repeated.
    private struct Order: RandomNumberGenerator {
        var state: UInt64

        /// SplitMix64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed = state
            mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            return mixed ^ (mixed >> 31)
        }
    }

    @Test(arguments: 0..<20)
    func sameResult(seed: UInt64) async throws {
        let library = try TestLibrary()
        let (files, lines) = try await history(library)

        let inOrder = try await library.openJournal()
        for file in files { try await inOrder.receive(file) }
        try await inOrder.merge(lines)
        for file in files { try await inOrder.receive(file) }
        let expected = try library.snapshot()
        #expect(expected.decks.map(\.name) == ["12", "13", "14", "B", "D"])
        #expect(expected.packages.allSatisfy { $0.isOnDevice && $0.hasCards })
        #expect(expected.reviews.joined().count == 9)
        #expect(expected.cards.compactMap(\.schedule).count == 5)
        // With the card of the removed deck.
        #expect(expected.studied.started.values.reduce(0, +) == 6)

        let other = try TestLibrary()
        let journal = try await other.openJournal()
        var order = Order(state: seed)
        var steps: [Step] =
            (lines + lines.filter { _ in Bool.random(using: &order) }).map { .line($0) }
            + files.map { .file($0) }
        steps.shuffle(using: &order)
        while !steps.isEmpty {
            let group = steps.prefix(Int.random(in: 1...6, using: &order))
            steps.removeFirst(group.count)
            try await journal.merge(
                group.compactMap { if case .line(let line) = $0 { line } else { nil } })
            for case .file(let file) in group { try await journal.receive(file) }
        }
        // Files that came before their entry were not needed yet, so sync brings them again.
        for file in files { try await journal.receive(file) }
        #expect(try other.snapshot() == expected)

        try await journal.rebuild()
        #expect(try other.snapshot() == expected)
    }

    private enum Step {
        case line(LogLine)
        case file(DeckFile)
    }

    /// Renames, a swap of names, a reused name, removals, merged decks and ties.
    private func history(_ library: TestLibrary) async throws -> ([DeckFile], [LogLine]) {
        let words = ["a", "b", "c", "d"]
        let old = try await library.deckFile(words.map { Word(guid: $0, text: "old \($0)") })
        let renamed = try await library.deckFile(
            ["c", "a", "b"].map { Word(guid: $0, modified: 2, text: "new \($0)", deck: "B") })
        let tie = try await library.deckFile(
            ["b", "a", "e"].map { Word(guid: $0, modified: 2, text: "tie \($0)", deck: "B") },
            autoplay: false)
        let units = try await library.deckFile([
            Word(guid: "x", text: "11", deck: "11"), Word(guid: "x2", text: "12", deck: "12"),
        ])
        let shifted = try await library.deckFile([
            Word(guid: "x", modified: 2, text: "now 12", deck: "12"),
            Word(guid: "x2", modified: 2, text: "now 13", deck: "13"),
            Word(guid: "y", text: "new 14", deck: "14"),
        ])
        let removed = try await library.deckFile([Word(guid: "r", deck: "R")])
        let back = try await library.deckFile([Word(guid: "d", text: "back", deck: "D")])

        func review(_ deck: String, _ guid: String, _ grade: Grade) -> LogEntry.Event {
            .review(CardID(deck: deck, guid: guid, number: 0), grade)
        }
        let events: [(Int64, LogEntry.Event)] = [
            (10, old.imported()), (11, units.imported()), (12, removed.imported()),
            (13, back.imported()),
            (20, review("A", "a", .again)), (21, review("A", "a", .good)),
            (21, review("A", "a", .hard)), (22, review("11", "x", .good)),
            (23, review("12", "x2", .easy)), (24, review("R", "r", .good)),
            (30, renamed.imported(renamed: ["A": "B"])),
            (30, tie.imported()),
            (31, shifted.imported(renamed: ["11": "12", "12": "13"])),
            (32, .removePackage(hash: removed.hash)), (32, .removePackage(hash: back.hash)),
            (33, .removePackage(hash: units.hash, replacedBy: [shifted.hash])),
            (34, back.imported()),
            // From a device that did not know the new names yet, and from one that did.
            (30, review("A", "d", .good)), (40, review("B", "a", .good)),
            (41, review("12", "x", .good)), (42, review("14", "y", .good)),
            (50, .setting(.newCardsPerDay(5))), (51, .setting(.newCardsPerDay(8))),
            (51, .setting(.otherSound(.pause))), (52, .setting(.wordField(noteType: 1, "W"))),
        ]
        var lines = try events.map { try LogLine(LogEntry(moment: moment($0), event: $1)) }
        lines.append(
            try #require(LogLine(#"{"v":1,"id":"\#(UUID())","at":60,"tz":0,"kind":"later"}"#)))
        return ([old, renamed, tie, units, shifted, removed, back], lines)
    }
}
