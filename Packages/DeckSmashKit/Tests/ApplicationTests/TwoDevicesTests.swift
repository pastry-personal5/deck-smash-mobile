import Application
import Domain
import Foundation
import Testing

/// The other central promise: two devices that share a folder show the same thing.
@Suite struct TwoDevicesTests {
    /// Repeats the same order for the same seed, so that a failure can be repeated.
    private struct Order: RandomNumberGenerator {
        var state: UInt64

        mutating func next() -> UInt64 {
            // SplitMix64
            state &+= 0x9E37_79B9_7F4A_7C15
            var mixed = state
            mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
            mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
            return mixed ^ (mixed >> 31)
        }
    }

    /// Both sync until nothing is left to do, and must then agree.
    private func settle(_ devices: [TestDevice], _ folder: SharedFolder) async throws {
        for device in devices { device.control.left.withLock { $0 = .max } }
        for _ in 0..<3 { for device in devices { await device.syncNow() } }
        for device in devices {
            let outcome = await device.sync.sync(at: moment(9_999))
            #expect(!outcome.hasChanges && outcome.status.lastSync == 9_999)
            #expect(try device.library.store.read { try $0.unpublished() }.isEmpty)
        }
        let first = try devices[0].library.snapshot()
        #expect(try devices[1].library.snapshot() == first)
        #expect(first.packages.allSatisfy { $0.isOnDevice && $0.hasCards })

        let entries = try folder.entries
        #expect(Set(entries).count == entries.count)
        let packages = try folder.paths.filter { $0.hasSuffix(".apkg") }
        #expect(packages == first.packages.map { "packages/\($0.hash).apkg" }.sorted())
        for device in devices {
            #expect(try device.library.packages.kept() == Set(first.packages.map(\.hash)))
        }
    }

    /// As in Manage Decks.
    private func deleteAnyDeck(
        on device: TestDevice, at time: Int64, using order: inout Order
    ) async throws {
        let contents = try await BrowseLibrary(store: device.library.store).contents()
        guard let deck = contents.decks.randomElement(using: &order)?.deck else { return }
        let group = contents.groups.group(of: [deck])
        let left = try await RemoveDeck(journal: device.journal).remove(group, at: moment(time))
        let decks = try device.library.snapshot().decks.map(\.name)
        #expect(left == nil && group.decks.isDisjoint(with: decks))
    }

    @Test func soundChoiceAndReset() async throws {
        let folder = try SharedFolder()
        let first = try await TestDevice()
        let second = try await TestDevice()
        let devices = [first, second]
        for device in devices { try await device.sync.choose(folder.url) }
        try await first.record(.setting(.otherSound(.leaveAlone)), at: 1)
        try await settle(devices, folder)
        for device in devices {
            let change = ChangeSetting(store: device.library.store, journal: device.journal)
            #expect(try await change.settings().otherSound == .leaveAlone)
        }
        try await second.record(.setting(.otherSound(nil)), at: 2)
        try await settle(devices, folder)
        for device in devices {
            let change = ChangeSetting(store: device.library.store, journal: device.journal)
            #expect(try await change.settings().otherSound == .lowerMusic)
        }
    }

    @Test(arguments: 0..<20)
    func agreeAfterStudyingOffline(seed: UInt64) async throws {
        var order = Order(state: seed)
        let folder = try SharedFolder()
        let devices = [try await TestDevice(), try await TestDevice()]
        let library = devices[0].library
        let units = try await library.deckFile([
            Word(guid: "x", text: "11", deck: "11"), Word(guid: "y", text: "12", deck: "12"),
        ])
        let shifted = try await library.deckFile([
            Word(guid: "x", modified: 2, text: "now 12", deck: "12"),
            Word(guid: "y", modified: 2, text: "now 13", deck: "13"),
        ])
        let deck = try await library.deckFile([Word(guid: "a"), Word(guid: "b")])
        let update = try await library.deckFile([
            Word(guid: "b", modified: 2, text: "new"), Word(guid: "a", modified: 2, text: "new"),
        ])
        let imports: [(DeckFile, [String: String])] = [
            (units, [:]), (deck, [:]), (update, [:]), (shifted, ["11": "12", "12": "13"]),
            (deck, [:]),
        ]
        for device in devices { try await device.sync.choose(folder.url) }

        var time: Int64 = 10
        for _ in 0..<40 {
            time += Int64.random(in: 1...5, using: &order)
            let device = devices.randomElement(using: &order)!
            switch Int.random(in: 0..<12, using: &order) {
            case 0...3:
                let cards = try device.library.snapshot().cards
                guard let card = cards.randomElement(using: &order) else { continue }
                let grade = [Grade.again, .hard, .good, .easy].randomElement(using: &order)!
                try await device.record(.review(card.id, grade), at: time)
            case 4, 5:
                let (file, renamed) = imports.randomElement(using: &order)!
                try await device.record(file.imported(renamed: renamed), [file], at: time)
            case 6:
                let packages = try device.library.snapshot().packages
                guard let package = packages.randomElement(using: &order) else { continue }
                try await device.record(.removePackage(hash: package.hash), at: time)
            case 7, 9:
                try await device.record(.setting(randomSetting(using: &order)), at: time)
            case 8:
                try await deleteAnyDeck(on: device, at: time, using: &order)
            default:
                // Most syncs end in the middle.
                let steps = Int.random(in: 0...6, using: &order)
                device.control.left.withLock { $0 = steps }
                await device.syncNow()
            }
        }
        try await settle(devices, folder)
    }

    private func randomSetting(using order: inout Order) -> Setting {
        if Bool.random(using: &order) {
            return .newCardsPerDay(Int.random(in: 1...30, using: &order))
        }
        if Bool.random(using: &order) {
            return .newCardsLimit(NewCardsLimit.allCases.randomElement(using: &order))
        }
        let field = ["W", "Other", nil].randomElement(using: &order)!
        return .wordField(noteType: 1, field)
    }

    /// Stops after every possible step, then goes on.
    @Test func interruptedAnywhere() async throws {
        for steps in 0..<8 {
            let folder = try SharedFolder()
            let devices = [try await TestDevice(), try await TestDevice()]
            for device in devices { try await device.sync.choose(folder.url) }
            let library = devices[0].library
            let old = try await library.deckFile([Word(guid: "a")])
            try await devices[0].record(old.imported(), [old], at: 1)
            for device in devices { await device.syncNow() }
            let new = try await library.deckFile([Word(guid: "a", modified: 2, text: "new")])
            try await devices[0].record(new.imported(), [new], at: 2)
            try await devices[0].record(review("a"), at: 3)
            try await devices[1].record(review("a", .hard), at: 4)
            for device in devices {
                device.control.left.withLock { $0 = steps }
                await device.syncNow()
            }
            try await settle(devices, folder)
            #expect(try devices[1].library.snapshot().reviews.joined().count == 2)
        }
    }
}
