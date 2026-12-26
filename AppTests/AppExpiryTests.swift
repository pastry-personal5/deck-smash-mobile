import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct AppExpiryTests {
    private let expiry = Date(timeIntervalSince1970: 1_798_817_405)

    private func date(in profile: Data?) throws -> Date? {
        let file = URL.temporaryDirectory.appending(path: "profile-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: file) }
        try profile?.write(to: file)
        return AppExpiry.date(of: file)
    }

    /// Made up. The signature around the list is not text.
    private func profile(_ list: [String: Any]) throws -> Data {
        let list = try PropertyListSerialization.data(
            fromPropertyList: list, format: .xml, options: 0)
        return Data([0x30, 0x82, 0xFF, 0x00]) + list + Data([0xA0, 0x82, 0x00, 0xFE])
    }

    @Test func readsTheProfile() throws {
        let good = try profile(["Name": "Made up", "ExpirationDate": expiry])
        #expect(try date(in: good) == expiry)
        #expect(try date(in: profile(["Name": "Made up"])) == nil)
        #expect(try date(in: profile(["ExpirationDate": "soon"])) == nil)
        #expect(try date(in: good.prefix(good.count / 2)) == nil)
        #expect(try date(in: Data()) == nil)
        #expect(try date(in: nil) == nil)
    }

    @Test func isAProblemFromTwoDaysBefore() {
        let model = AppModel(open: { throw CancellationError() }, startFresh: {}, expiry: expiry)
        func isShown(hoursBefore hours: Double, seconds: Double = 0) -> Bool {
            let now = expiry.addingTimeInterval(-hours * 3_600 - seconds)
            #expect(model.hasProblems(at: now) == (model.expiring(at: now) != nil))
            return model.expiring(at: now) == expiry
        }
        #expect(!isShown(hoursBefore: 48, seconds: 1))
        #expect(isShown(hoursBefore: 48))
        #expect(isShown(hoursBefore: 1))
        // The app can stay open for longer.
        #expect(isShown(hoursBefore: -1))
        #expect(model.notices.isEmpty)
    }

    @Test func nothingWithoutADateOrAfterANewInstall() {
        let unknown = AppModel(open: { throw CancellationError() }, startFresh: {})
        #expect(unknown.expiring(at: expiry) == nil && !unknown.hasProblems(at: expiry))
        let replaced = AppModel(
            open: { throw CancellationError() }, startFresh: {},
            expiry: expiry.addingTimeInterval(7 * 86_400))
        #expect(replaced.expiring(at: expiry) == nil && !replaced.hasProblems(at: expiry))
    }

    @Test func wordsNameTheTime() {
        let words = Words.expiry(expiry)
        #expect(words.title == "Deck Smash stops opening on \(Words.dayAndTime(expiry))")
        // The order of the parts follows the region.
        let time = expiry.formatted(date: .omitted, time: .shortened)
        let day = expiry.formatted(.dateTime.day().month(.abbreviated))
        #expect(words.title.contains(time) && words.title.contains(day))
    }
}
