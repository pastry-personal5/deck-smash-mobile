import Domain
import Testing

@Suite struct ImportPreviewTests {
    /// Decks by name, each with the guids of its notes. Every note has one card.
    private func file(
        _ decks: [String: [String]], _ status: ImportPreview.Status = .new,
        names: [String: String] = [:], hasProgress: Bool = false,
        features: [Int: Set<CardFeature>] = [:]
    ) -> ImportPreview.File {
        var notes: [Note] = []
        var cards: [Card] = []
        for (deck, guids) in decks {
            for guid in guids {
                let id = Int64(notes.count)
                notes.append(Note(id: id, guid: guid, noteTypeID: 1, modified: 1, fields: []))
                cards.append(Card(deck: deck, noteID: id, number: 0))
            }
        }
        let contents = PackageContents(
            decks: decks.keys.sorted().map { Deck(name: $0, autoplay: true) }, noteTypes: [],
            notes: notes, cards: cards, hasProgress: hasProgress)
        return .init(
            contents: contents, status: status, deckNames: names, features: features)
    }

    private func texts(_ preview: ImportPreview) -> [String] {
        preview.questions.map { "\($0.old)>\($0.new)" }
    }

    private func answer(
        _ preview: inout ImportPreview, _ new: String, _ answer: ImportPreview.Answer
    ) {
        for question in preview.questions where question.new == new {
            preview.answers[question] = answer
        }
    }

    // MARK: Rows

    @Test func rowsSayWhatHappensToEachDeck() {
        let preview = ImportPreview(
            [
                file(["unit 12": ["a", "b"], "unit 2": ["c"]], hasProgress: true),
                file(["unit 3": ["d"]], .missing),
                file(["unit 4": ["e"]], .imported, hasProgress: true),
            ],
            existing: ["unit 2": ["c"], "unit 3": ["d"], "unit 4": ["e"]])
        #expect(preview.rows.map(\.deck) == ["unit 2", "unit 3", "unit 4", "unit 12"])
        #expect(preview.rows.map(\.effect) == [.update, .restore, .nothing, .new])
        #expect(preview.rows.map(\.cards) == [1, 1, 1, 2])
        #expect(preview.rows.map(\.hasProgress) == [true, false, false, true])
        #expect(preview.totals == (3, 4))
        #expect(preview.hasChanges && preview.isAnswered)
    }

    @Test func importedFilesAloneChangeNothing() {
        #expect(!ImportPreview([file(["A": ["a"]], .imported)], existing: ["A": ["a"]]).hasChanges)
        #expect(!ImportPreview([], existing: [:]).hasChanges)
    }

    @Test func deckInTwoFilesIsOneRow() {
        let preview = ImportPreview(
            [file(["A": ["a", "b"]]), file(["A": ["b", "c"]])], existing: [:])
        #expect(preview.rows.map(\.cards) == [3])
        #expect(preview.totals == (1, 3))
    }

    @Test func oldNameLeadsToTheRenamedDeckWithoutAQuestion() {
        let preview = ImportPreview(
            [file(["A": ["a"]], names: ["A": "B"])], existing: ["B": ["x"], "C": ["a"]])
        #expect(preview.questions.isEmpty)
        #expect(preview.rows.map(\.deck) == ["B"])
        #expect(preview.rows.map(\.otherNames) == [["A"]])
        #expect(preview.rows.map(\.effect) == [.update])
    }

    // MARK: Questions

    @Test func asksWhenMoreThanHalfOfTheNotesAreShared() {
        let half = ImportPreview([file(["N": ["a", "b"]])], existing: ["O": ["a", "z"]])
        #expect(half.questions.isEmpty)
        #expect(half.rows.map(\.effect) == [.new])

        var most = ImportPreview([file(["N": ["a", "b", "c"]])], existing: ["O": ["a", "b"]])
        #expect(texts(most) == ["O>N"])
        #expect(most.notes(of: most.questions[0]) == (2, 3))
        #expect(most.rows.isEmpty)
        #expect(most.totals == (1, 3))
        #expect(!most.isAnswered)
        #expect(most.renames.isEmpty)
        answer(&most, "N", .sameDeck)
        #expect(most.isAnswered)
        #expect(most.renames == ["O": "N"])
        answer(&most, "N", .differentDeck)
        #expect(most.isAnswered)
        #expect(most.renames.isEmpty)
    }

    @Test func unchangedNameNeedsNoQuestion() {
        let preview = ImportPreview(
            [file(["A": ["a", "b", "c"]])],
            existing: ["A": ["a", "b"], "Copy": ["a", "b", "c"]])
        #expect(preview.questions.isEmpty)
    }

    @Test func eachOldDeckGoesToItsBestMatch() {
        let files = [file(["N1": ["a", "b", "c"], "N2": ["a", "b", "c", "d"]])]
        #expect(texts(ImportPreview(files, existing: ["O": ["a", "b", "c", "d"]])) == ["O>N2"])
        // Equal matches are settled by name.
        let equal = ImportPreview(
            [file(["N1": ["a"], "N2": ["a"]])], existing: ["O2": ["a"], "O1": ["a"]])
        #expect(texts(equal) == ["O1>N1", "O2>N2"])
    }

    /// The log could not tell the two decks apart.
    @Test func deckStillInTheFilesIsNotRenamed() {
        let preview = ImportPreview(
            [file(["O": ["a"], "N": ["a"]])], existing: ["O": ["a"]])
        #expect(preview.questions.isEmpty)
    }

    @Test func shiftedNamesDependOnEachOther() {
        var preview = ImportPreview(
            [file(["12": ["x"], "13": ["y"]])], existing: ["11": ["x"], "12": ["y"]])
        #expect(texts(preview) == ["11>12", "12>13"])
        answer(&preview, "13", .sameDeck)
        answer(&preview, "12", .sameDeck)
        #expect(preview.renames == ["11": "12", "12": "13"])

        // The old 12 keeps its name, so it cannot be 13.
        answer(&preview, "12", .differentDeck)
        #expect(texts(preview) == ["11>12"])
        #expect(preview.rows.map(\.deck) == ["13"])
        #expect(preview.isAnswered)
        #expect(preview.renames.isEmpty)

        answer(&preview, "12", .sameDeck)
        #expect(preview.renames == ["11": "12", "12": "13"])
    }

    @Test func swappedNames() {
        var preview = ImportPreview(
            [file(["A": ["b"], "B": ["a"]])], existing: ["A": ["a"], "B": ["b"]])
        #expect(texts(preview) == ["B>A", "A>B"])
        answer(&preview, "A", .differentDeck)
        #expect(texts(preview) == ["B>A"])
        answer(&preview, "A", .sameDeck)
        answer(&preview, "B", .sameDeck)
        #expect(preview.renames == ["A": "B", "B": "A"])
    }

    @Test func answersStayWhenAFileIsAdded() {
        let first = file(["N": ["a"]])
        let existing: [String: Set<String>] = ["O": ["a"], "P": ["p"]]
        var preview = ImportPreview([first], existing: existing)
        answer(&preview, "N", .sameDeck)
        preview = ImportPreview(
            [first, file(["Q": ["p"]])], existing: existing, answers: preview.answers)
        #expect(texts(preview) == ["O>N", "P>Q"])
        #expect(!preview.isAnswered)
        #expect(preview.renames == ["O": "N"])
    }

    @Test func countsUnsupportedFeaturesOncePerCard() {
        let features: [Int: Set<CardFeature>] = [0: [.tags, .maths], 2: [.maths]]
        let deck = ["A": ["a", "b", "c"]]
        let preview = ImportPreview(
            [file(deck, features: features), file(deck, features: features)], existing: [:])
        #expect(preview.rows.map(\.features) == [[.tags: 1, .maths: 2]])
        let imported = ImportPreview([file(deck, .imported, features: features)], existing: [:])
        #expect(imported.rows.map(\.features) == [[:]])
    }

    // MARK: Earlier progress

    @Test func aDeletedDeckReturnsWithItsProgress() {
        func card(_ deck: String, _ guid: String) -> CardID {
            CardID(deck: deck, guid: guid, number: 0)
        }
        let files = [file(["gone": ["a", "b"], "new": ["c"], "here": ["d"]])]
        let preview = ImportPreview(
            files, existing: ["here": ["d"]], graded: [card("gone", "b"), card("here", "d")])
        #expect(preview.rows.map(\.deck) == ["gone", "here", "new"])
        #expect(preview.rows.map(\.effect) == [.returning, .update, .new])
        // Only the name is the same.
        let other = ImportPreview(files, existing: [:], graded: [card("gone", "z")])
        #expect(other.rows.allSatisfy { $0.effect == .new })

        let asked = ImportPreview(
            files, existing: ["old": ["a", "b"]], graded: [card("gone", "a")])
        #expect(asked.questions.map(asked.isReturning) == [true])
    }
}
