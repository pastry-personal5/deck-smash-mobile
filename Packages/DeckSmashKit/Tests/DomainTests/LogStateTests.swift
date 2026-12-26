import Domain
import Foundation
import Testing

@Suite struct LogStateTests {
    private let hashA = String(repeating: "a", count: 64)
    private let hashB = String(repeating: "b", count: 64)
    private let hashC = String(repeating: "c", count: 64)

    private func entry(_ time: Int64, _ event: LogEntry.Event, id: UUID = UUID()) -> LogEntry {
        LogEntry(id: id, moment: Moment(time: time, offset: 0), event: event)
    }

    private func renames(_ steps: (time: Int64, names: [String: String])...) -> LogState {
        LogState(
            steps.map { entry($0.time, .importPackage(hash: hashA, file: "", renamed: $0.names)) }
                .shuffled())
    }

    private func name(_ deck: String, time: Int64, in state: LogState) -> String {
        state.name(of: deck, at: Stamp(time: time, id: ""))
    }

    // MARK: Packages

    @Test func laterOfImportAndRemovalWins() {
        let add = LogEntry.Event.importPackage(hash: hashA, file: "f", renamed: [:])
        let remove = LogEntry.Event.removePackage(hash: hashA)
        func inUse(_ entries: [LogEntry]) -> Bool {
            !LogState(entries.shuffled()).packages(withCards: []).isEmpty
        }
        #expect(inUse([entry(1, add)]))
        #expect(!inUse([entry(1, add), entry(2, remove)]))
        #expect(inUse([entry(1, add), entry(2, remove), entry(3, add)]))
        #expect(!inUse([entry(2, remove)]))
        let small = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let large = UUID(uuidString: "F0000000-0000-0000-0000-000000000000")!
        #expect(!inUse([entry(1, add, id: small), entry(1, remove, id: large)]))
        #expect(inUse([entry(1, add, id: large), entry(1, remove, id: small)]))
    }

    private func state(_ removals: [String: [String]]) -> LogState {
        LogState(
            [hashA, hashB, hashC].map { entry(1, .importPackage(hash: $0, file: "", renamed: [:])) }
                + removals.map { entry(2, .removePackage(hash: $0, replacedBy: $1)) })
    }

    private func shown(_ state: LogState, withCards: Set<String>) -> Set<String> {
        Set(state.packages(withCards: withCards).map(\.hash))
    }

    @Test func replacedPackageWaitsForItsReplacement() {
        let state = state([hashA: [hashB]])
        #expect(shown(state, withCards: [hashA, hashC]) == [hashA, hashB, hashC])
        #expect(shown(state, withCards: [hashA, hashB]) == [hashB, hashC])
    }

    @Test func deletedPackageWaitsForNothing() {
        #expect(shown(state([hashA: []]), withCards: [hashA]) == [hashB, hashC])
        // Its replacement was deleted too.
        #expect(shown(state([hashA: [hashB], hashB: []]), withCards: [hashA]) == [hashC])
    }

    @Test func replacementCanBeReplacedToo() {
        let state = state([hashA: [hashB], hashB: [hashC]])
        #expect(shown(state, withCards: [hashA]) == [hashA, hashB, hashC])
        #expect(shown(state, withCards: [hashA, hashB]) == [hashB, hashC])
        #expect(shown(state, withCards: [hashA, hashC]) == [hashC])
        // A log that makes no sense must not hang the app.
        let circle = self.state([hashA: [hashB], hashB: [hashA]])
        #expect(shown(circle, withCards: []) == [hashC])
    }

    @Test func replacementNotImportedYet() {
        let missing = String(repeating: "d", count: 64)
        #expect(shown(state([hashA: [missing]]), withCards: [hashA]).contains(hashA))
    }

    // MARK: Renames

    @Test func chainAndRenameBack() {
        let chain = renames((1, ["A": "B"]), (2, ["B": "C"]))
        #expect(name("A", time: 0, in: chain) == "C")
        #expect(name("B", time: 1, in: chain) == "C")
        // A file with an old name, imported later, still goes to the newest name.
        #expect(name("A", time: 9, in: chain) == "C")
        #expect(name("X", time: 0, in: chain) == "X")

        let back = renames((1, ["A": "B"]), (2, ["B": "A"]))
        for deck in ["A", "B"] {
            for time: Int64 in [0, 1, 9] { #expect(name(deck, time: time, in: back) == "A") }
        }
    }

    @Test func renamesOfOneImportApplyAtOnce() {
        let shift = renames((5, ["11": "12", "12": "13"]))
        #expect(name("11", time: 0, in: shift) == "12")
        #expect(name("12", time: 0, in: shift) == "13")
        #expect(name("12", time: 9, in: shift) == "12")
        let swap = renames((5, ["A": "B", "B": "A"]))
        #expect(name("A", time: 0, in: swap) == "B")
        #expect(name("B", time: 0, in: swap) == "A")
        #expect(name("A", time: 9, in: swap) == "A")
    }

    @Test func reusedNameSkipsEarlierRenames() {
        let state = renames((1, ["A": "B"]), (5, ["C": "A"]))
        #expect(name("A", time: 0, in: state) == "B")
        #expect(name("A", time: 3, in: state) == "B")
        #expect(name("A", time: 9, in: state) == "A")
        #expect(name("C", time: 0, in: state) == "A")
    }

    @Test func onlyAMisreadReviewGetsAnotherTime() {
        let shift = renames((100, ["11": "12", "12": "13"]))
        #expect(shift.correctedTime(forReviewOf: "12", at: 5) == 101)
        #expect(shift.correctedTime(forReviewOf: "12", at: 101) == nil)
        #expect(shift.correctedTime(forReviewOf: "13", at: 5) == nil)
        #expect(shift.correctedTime(forReviewOf: "other", at: 5) == nil)
        // An old name still leads to the new one, so its time is right.
        #expect(shift.correctedTime(forReviewOf: "11", at: 5) == nil)
        #expect(renames().correctedTime(forReviewOf: "12", at: 5) == nil)
    }

    @Test func renamesStayWhenTheirFileIsRemoved() {
        let state = LogState([
            entry(1, .importPackage(hash: hashA, file: "", renamed: ["A": "B"])),
            entry(2, .removePackage(hash: hashA)),
        ])
        #expect(name("A", time: 0, in: state) == "B")
    }

    // MARK: For deleting and for the open deck

    @Test func awaitedReplacements() {
        let chain = state([hashA: [hashB], hashB: [hashC]])
        #expect(chain.awaited(by: hashA, withCards: [hashA]) == [hashC])
        #expect(chain.awaited(by: hashA, withCards: [hashA, hashC]) == [])
        let both = state([hashA: [hashB, hashC]])
        #expect(both.awaited(by: hashA, withCards: [hashA]) == [hashB, hashC])
        #expect(both.awaited(by: hashA, withCards: [hashA, hashB]) == [hashC])
    }

    @Test func newNameSinceAnEarlierState() {
        let id = UUID()
        func state(_ steps: [(Int64, [String: String])]) -> LogState {
            LogState(
                [entry(5, .importPackage(hash: hashA, file: "", renamed: ["A": "B"]), id: id)]
                    + steps.map {
                        entry($0.0, .importPackage(hash: hashA, file: "", renamed: $0.1))
                    })
        }
        let known = state([]).renames
        let later = state([(9, ["11": "12", "12": "13"]), (10, ["13": "X"])])
        #expect(later.newName(of: "12", since: known) == "X")
        #expect(later.newName(of: "11", since: known) == "12")
        #expect(later.newName(of: "B", since: known) == nil)
        // The deck that has the old name now is another one.
        #expect(later.newName(of: "A", since: known) == nil)
        // Made earlier, but it arrives late.
        #expect(state([(1, ["C": "D"])]).newName(of: "C", since: known) == "D")
        // Also late, but made before this deck took over the name.
        #expect(state([(1, ["B": "D"])]).newName(of: "B", since: known) == nil)
    }
}
