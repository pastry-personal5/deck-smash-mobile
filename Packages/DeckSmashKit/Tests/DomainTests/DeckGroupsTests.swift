import Domain
import Testing

@Suite struct DeckGroupsTests {
    private func group(
        _ groups: DeckGroups, _ decks: Set<String>, files: Set<String> = []
    ) -> (decks: Set<String>, files: Set<String>) {
        let group = groups.group(of: decks, files: files)
        return (group.decks, group.files)
    }

    @Test func filesLinkTheirDecks() {
        let groups = DeckGroups(
            decks: ["1": ["A", "B"], "2": ["B", "C"], "3": ["D"], "4": ["D"], "5": []],
            awaited: [:])
        // Through a chain of files.
        #expect(group(groups, ["A"]) == (["A", "B", "C"], ["1", "2"]))
        #expect(group(groups, ["C"]) == (["A", "B", "C"], ["1", "2"]))
        #expect(group(groups, ["D"]) == (["D"], ["3", "4"]))
        #expect(group(groups, ["A", "D"]).files == ["1", "2", "3", "4"])
        #expect(group(groups, [], files: ["5"]) == ([], ["5"]))
        #expect(group(groups, [], files: ["2"]).decks == ["A", "B", "C"])
        #expect(!groups.group(of: ["A"]).hasAwaitedFile)
    }

    @Test func whatIsGoneIsLeftOut() {
        let groups = DeckGroups(decks: ["1": ["A"]], awaited: [:])
        #expect(group(groups, ["A", "X"], files: ["9"]) == (["A"], ["1"]))
        #expect(group(groups, ["X"], files: ["9"]) == ([], []))
    }

    @Test func aReplacedFileAndItsReplacementGoTogether() {
        // The new file has not arrived. One of them has no import entry either.
        let groups = DeckGroups(
            decks: ["old": ["A"], "older": ["B"], "new": [], "other": ["C"]],
            awaited: ["old": ["new", "unknown"], "older": ["new"]])
        let all: (Set<String>, Set<String>) = (["A", "B"], ["old", "older", "new", "unknown"])
        #expect(group(groups, ["A"]) == all)
        // Deleting only the new file would take the old decks too.
        #expect(group(groups, [], files: ["new"]) == all)
        #expect(group(groups, [], files: ["unknown"]) == all)
        #expect(groups.group(of: ["B"]).hasAwaitedFile)
        #expect(!groups.group(of: ["C"]).hasAwaitedFile)
    }
}
