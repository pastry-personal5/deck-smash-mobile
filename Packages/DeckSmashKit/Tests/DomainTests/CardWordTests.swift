import Domain
import Testing

@Suite struct CardWordTests {
    private func word(_ values: [String], chosen: String? = nil, cloze: Bool = false) -> String? {
        let type = NoteType(
            id: 1, name: "Vocabulary", isCloze: cloze,
            fields: ["Front", "Back"], templates: [], css: "")
        let note = Note(id: 1, guid: "word", noteTypeID: 1, modified: 0, fields: values)
        return CardWord.read(note, type: type, field: chosen)
    }

    @Test func stripsMarkupAndDecodesEntitiesOnce() {
        let field = """
            <P> 한국어<br/>word </P><ul><li>don&#x27;t</li><li>&quot;go&#33;&quot;</li></ul>
            [sound:clip.mp3] <!-- comment --> <script>hidden</script> &amp;#39;
            """
        #expect(word([field]) == "한국어 word don't \"go!\" &#39;")
    }

    @Test func usesFirstFieldIfTheChoiceCannotGiveAWord() {
        #expect(word(["First", "Second"], chosen: "Back") == "Second")
        #expect(word(["First", "Second"], chosen: "Old field") == "First")
        #expect(word(["First", "[sound:x.mp3]"], chosen: "Back") == "First")
        #expect(word(["<div>&nbsp;</div>", "Other"]) == nil)
        #expect(word([]) == nil)
    }

    @Test func fillsClozeOnlyForClozeNoteTypes() {
        let field = "{{c1::one::hint}} and {{c2::two}}"
        #expect(word([field], cloze: true) == "one and two")
        #expect(word([field]) == field)
    }

    @Test func limitsHugeFieldsBeforeCleaning() {
        let field =
            "가" + String(repeating: "x", count: 9_996) + "끝"
            + String(repeating: "z", count: 5_000_000)
        let extracted = word([field])
        #expect(extracted?.utf8.count == 9_999)
        #expect(extracted?.hasPrefix("가") == true)
        #expect(extracted?.hasSuffix("x") == true)
    }
}
