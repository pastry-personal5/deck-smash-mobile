import Domain
import Foundation
import Testing

@Suite struct LogEntryTests {
    private static let hash = String(repeating: "ab", count: 32)
    private static let id = "0A000000-0000-0000-0000-000000000001"

    private static func line(_ rest: String, version: Int = 1) -> String {
        #"{"v":\#(version),"id":"\#(id)","at":1798186000000,"tz":540,\#(rest)}"#
    }

    @Test(arguments: [
        LogEntry.Event.review(CardID(deck: "단어::A/B", guid: "g\"1", number: 2), .good),
        .importPackage(hash: hash, file: "unit 11.apkg", renamed: ["old": "new"]),
        .importPackage(hash: hash, file: "a.apkg", renamed: [:]),
        .removePackage(hash: hash),
        .removePackage(hash: hash, replacedBy: [String(repeating: "c", count: 64), hash]),
        .setting(.newCardsPerDay(0)),
        .setting(.newCardsPerDay(nil)),
        .setting(.newCardsLimit(.perDeck)),
        .setting(.newCardsLimit(nil)),
        .setting(.otherSound(.lower)),
        .setting(.wordField(noteType: -5, "Headword")),
        .setting(.wordField(noteType: 7, nil)),
    ])
    func survivesBeingWrittenAndRead(event: LogEntry.Event) throws {
        let entry = LogEntry(moment: Moment(time: 1_798_186_000_000, offset: -480), event: event)
        let line = try LogLine(entry)
        #expect(!line.text.contains("\n"))
        #expect(LogLine(line.text) == line)
        #expect(LogLine(line.text)?.entry == entry)
    }

    /// The format is permanent. These lines must stay readable forever.
    @Test func readsTheDocumentedFormat() throws {
        func event(_ rest: String) -> LogEntry.Event? { LogLine(Self.line(rest))?.entry?.event }
        #expect(
            event(#""kind":"review","deck":"d","guid":"g","ord":0,"rating":3"#)
                == .review(CardID(deck: "d", guid: "g", number: 0), .good))
        #expect(
            event(
                #""kind":"import","package":"\#(Self.hash)","file":"f","renamed":{"a":"b"}"#)
                == .importPackage(hash: Self.hash, file: "f", renamed: ["a": "b"]))
        #expect(
            event(#""kind":"remove","package":"\#(Self.hash)""#) == .removePackage(hash: Self.hash))
        #expect(
            event(#""kind":"remove","package":"\#(Self.hash)","replacedBy":["\#(Self.hash)"]"#)
                == .removePackage(hash: Self.hash, replacedBy: [Self.hash]))
        #expect(
            event(#""kind":"setting","key":"newCardsPerDay","value":20"#)
                == .setting(.newCardsPerDay(20)))
        #expect(
            event(#""kind":"setting","key":"newCardsLimit","value":"all""#)
                == .setting(.newCardsLimit(.allDecks)))
        #expect(
            event(#""kind":"setting","key":"newCardsLimit","value":"deck""#)
                == .setting(.newCardsLimit(.perDeck)))
        #expect(
            event(#""kind":"setting","key":"otherSound","value":null"#)
                == .setting(.otherSound(nil)))
    }

    @Test func writesTheDocumentedFormat() throws {
        let id = try #require(UUID(uuidString: Self.id))
        let moment = Moment(time: 1, offset: 540)
        let setting = LogEntry(id: id, moment: moment, event: .setting(.newCardsPerDay(nil)))
        #expect(
            try LogLine(setting).text
                == #"{"at":1,"id":"\#(Self.id)","key":"newCardsPerDay","kind":"setting","#
                + #""tz":540,"v":1,"value":null}"#)
        let card = CardID(deck: "a/b", guid: "g", number: 0)
        let review = LogEntry(id: id, moment: moment, event: .review(card, .again))
        #expect(
            try LogLine(review).text
                == #"{"at":1,"deck":"a/b","guid":"g","id":"\#(Self.id)","kind":"review","#
                + #""ord":0,"rating":1,"tz":540,"v":1}"#)
    }

    @Test(arguments: [
        line(#""kind":"undo","of":"x""#),
        line(#""kind":"review","deck":"d","guid":"g","ord":"new","rating":{}"#, version: 2),
        line(#""kind":"review","deck":"d","guid":"g","ord":0,"rating":5"#),
        line(#""kind":"review","deck":"d","guid":"g","ord":-1,"rating":3"#),
        line(#""kind":"review","deck":"d""#),
        line(#""kind":"setting","key":"theme","value":"dark""#),
        line(#""kind":"setting","key":"newCardsPerDay","value":-1"#),
        line(#""kind":"setting","key":"newCardsPerDay","value":"many""#),
        line(#""kind":"setting","key":"newCardsLimit","value":"week""#),
        line(#""kind":"setting","key":"otherSound","value":"louder""#),
        line(#""kind":"remove","package":"\#(hash)","replacedBy":["new.apkg"]"#),
        // The hash becomes a file name.
        line(#""kind":"remove","package":"../../library""#),
    ])
    func keepsWhatItCannotApply(text: String) throws {
        let line = try #require(LogLine(text))
        #expect(line.entry == nil)
        #expect(line.text == text)
    }

    @Test(arguments: [
        "", "{", "[]", #"{"v":1}"#, #"{"v":1,"id":"x","at":1,"kind":"review"}"#,
        #"{"v":1,"id":"0A000000-0000-0000-0000-000000000001","at":1,"tz":5"#,
        // A time that could overflow
        #"{"v":1,"id":"0A000000-0000-0000-0000-000000000001","at":9223372036854775807,"#
            + #""tz":0,"kind":"review"}"#,
    ])
    func refusesBrokenLines(text: String) {
        #expect(LogLine(text) == nil)
    }

    /// Otherwise they would be kept forever, but never applied.
    @Test(arguments: [
        LogEntry(moment: Moment(time: 1, offset: 0), event: .setting(.newCardsPerDay(-1))),
        LogEntry(moment: Moment(time: 1, offset: 0), event: .removePackage(hash: "x")),
        LogEntry(moment: Moment(time: -1, offset: 0), event: .removePackage(hash: hash)),
        LogEntry(
            moment: Moment(time: 253_402_300_800_000, offset: 0),
            event: .removePackage(hash: hash)),
        LogEntry(moment: Moment(time: 1, offset: 1_441), event: .removePackage(hash: hash)),
    ])
    func refusesToWriteWhatItCannotRead(entry: LogEntry) {
        #expect(throws: EncodingError.self) { try LogLine(entry) }
    }
}
