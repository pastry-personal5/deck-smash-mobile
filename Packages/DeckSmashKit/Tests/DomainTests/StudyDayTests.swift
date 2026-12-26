import Domain
import Foundation
import Testing

@Suite struct StudyDayTests {
    /// `zone` gives the UTC offset that the device would have recorded.
    private func moment(_ text: String, _ zone: String) throws -> Moment {
        let zone = try #require(TimeZone(identifier: zone))
        let style = Date.ISO8601FormatStyle(timeZone: zone).year().month().day()
            .dateTimeSeparator(.space).time(includingFractionalSeconds: false)
        let date = try style.parse(text)
        return Moment(
            time: Int64(date.timeIntervalSince1970 * 1_000),
            offset: zone.secondsFromGMT(for: date) / 60)
    }

    private func days(_ start: String, _ end: String, _ zone: String) throws -> Int {
        try StudyDay(moment(end, zone)).number - StudyDay(moment(start, zone)).number
    }

    @Test func startsAtFour() throws {
        let zone = "Asia/Seoul"
        #expect(try days("2026-12-26 03:59:59", "2026-12-26 04:00:00", zone) == 1)
        #expect(try days("2026-12-26 04:00:00", "2026-12-27 03:59:59", zone) == 0)
        // UTC changes day at 09:00 in Seoul.
        #expect(try days("2026-12-26 08:00:00", "2026-12-26 10:00:00", zone) == 0)
    }

    @Test(arguments: ["2026-03-08", "2026-11-01"])
    func daylightSavingTime(day: String) throws {
        let zone = "America/Los_Angeles"
        #expect(try days("\(day) 00:30:00", "\(day) 03:59:59", zone) == 0)
        #expect(try days("\(day) 03:59:59", "\(day) 04:00:00", zone) == 1)
        #expect(try days("\(day) 04:00:00", "\(day) 23:00:00", zone) == 0)
    }

    @Test func flights() throws {
        let seoul = try moment("2026-12-26 14:00:00", "Asia/Seoul")
        let west = Moment(time: seoul.time + 3 * 3_600_000, offset: -8 * 60)
        #expect(StudyDay(west) == StudyDay(seoul).advanced(by: -1))
        #expect(StudyDay.counted(at: west).contains(StudyDay(seoul)))
        let east = Moment(time: seoul.time + 12 * 3_600_000, offset: 13 * 60)
        #expect(StudyDay(east) == StudyDay(seoul).advanced(by: 1))
    }

    @Test func near1970AndFarAway() {
        let hour: Int64 = 3_600_000
        #expect(StudyDay(Moment(time: 4 * hour, offset: 0)).number == 0)
        #expect(StudyDay(Moment(time: 4 * hour - 1, offset: 0)).number == -1)
        #expect(StudyDay(Moment(time: 0, offset: -12 * 60)).number == -1)
        #expect(StudyDay(Moment(time: 0, offset: 14 * 60)).number == 0)
        #expect(StudyDay(Moment(time: 253_402_300_799_999, offset: 0)).number == 2_932_896)
    }
}
