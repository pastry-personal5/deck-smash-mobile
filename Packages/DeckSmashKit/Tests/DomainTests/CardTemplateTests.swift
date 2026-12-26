import Domain
import Foundation
import Testing

/// The expected results match Anki 26.11, except where a comment says otherwise.
@Suite struct CardTemplateTests {
    @Test func fillsFields() {
        #expect(card("a {{F}} {{ B }} {{E}}.").text(.question) == "a front back .")
        #expect(card("{{F}}", "{{B}}").text(.answer) == "back")
        #expect(card("x", "{{B}}", number: 2).text(.answer) == "back")
    }

    @Test func neverFillsTheTextOfAField() {
        #expect(card("{{F}}", "", ["{{B}} {{#E}}", "b", ""]).text(.question) == "{{B}} {{#E}}")
        #expect(card("{{F}}", "{{FrontSide}}", ["{{B}}", "b", ""]).text(.answer) == "{{B}}")
    }

    @Test(arguments: ["", " \n", "<br>", "<div></div>", "<div><br></div>", "\n<BR/>"])
    func emptyFields(_ value: String) {
        let side = card("{{#F}}yes{{/F}}{{^F}}no{{/F}}", "", [value, "", ""]).text(.question)
        #expect(side == "no")
    }

    @Test(arguments: ["a", "&nbsp;", "<b></b>", "<img src=x>", "<div>a</div>"])
    func fieldsThatAreNotEmpty(_ value: String) {
        let side = card("{{#F}}yes{{/F}}{{^F}}no{{/F}}", "", [value, "", ""]).text(.question)
        #expect(side == "yes")
    }

    @Test func nestedConditions() {
        let front = "{{#F}}1{{^E}}2{{#E}}3{{#F}}4{{/F}}{{/E}}5{{/E}}{{/F}}6"
        #expect(card(front).text(.question) == "1256")
        #expect(card("{{# F }}in{{/ F }}").text(.question) == "in")
        #expect(card("{{#Deck}}d{{/Deck}}{{#Tags}}t{{/Tags}}").text(.question) == "d")
    }

    @Test func specialFields() {
        let back = "{{Deck}}|{{Subdeck}}|{{Card}}|{{Type}}|{{CardFlag}}|{{Tags}}"
        // Anki inserts these names as HTML. Here they are always text.
        #expect(card("x", back).text(.answer) == "A::B|B|Card One|Basic &amp; more||")
    }

    @Test func frontSideIsTheFinishedQuestion() {
        #expect(card("{{F}}?", "{{FrontSide}}-{{B}}").text(.answer) == "front?-back")
        // It is no field of the question.
        #expect(card("{{F}}{{FrontSide}}").render(.question).features == [.brokenTemplate])
    }

    @Test func textFilter() {
        let value = "a <b title='>'>bold</b>&amp; x<br>y<!-- <i> --><style>q{}</style>z 1 < 2"
        // Anki also decodes entities, which can turn text back into HTML.
        #expect(card("{{text:F}}", "", [value, "", ""]).text(.question) == "a bold&amp; xyz 1 < 2")
    }

    @Test func hintFilter() {
        let hint = "<details class=\"hint\"><summary>F</summary>front</details>"
        #expect(card("{{hint:F}}|{{hint:E}}").text(.question) == "\(hint)|")
        #expect(card("{{text:hint:F}}").text(.question) == "Ffront")
        #expect(
            card("{{hint:text:F}}", "", ["<i>a</i>", "", ""]).text(.question)
                == "<details class=\"hint\"><summary>F</summary>a</details>")
    }

    @Test func commentsAreNotFilled() {
        let side = card("{{F}}<!-- {{Nope}} -->{{B}}").render(.question)
        #expect(side.html.contains("front<!-- {{Nope}} -->back"))
        #expect(side.features.isEmpty)
    }

    /// Would otherwise end the app, already during the import.
    @Test func commentInsideATag() {
        let side = card("{{a<!---->b}}{{F}}<!-- {{Nope}} -->{{B}}").render(.question)
        #expect(side.html.contains("front<!-- {{Nope}} -->back"))
        #expect(side.features == [.brokenTemplate])
    }

    /// Anki shows an error instead of such a card.
    @Test(arguments: [
        ("{{Nope}}{{F}}", "front"), ("{{f}}{{B}}", "back"), ("{{#F}}a", "a"),
        ("{{F}}{{B", "front{{B"),
        ("{{/F}}{{F}}", "front"), ("{{#Nope}}z{{/Nope}}{{F}}", "front"),
        ("{{#F}}{{#B}}a{{/F}}b{{/B}}", "ab"), ("{{}}{{F}}", "front"),
    ])
    func brokenTemplates(_ front: String, _ expected: String) {
        #expect(card(front).text(.question) == expected)
        #expect(card(front).render(.question).features == [.brokenTemplate])
    }

    /// Harmful fields and templates that would take hours if text was read again and again.
    @Test(.timeLimit(.minutes(1)), arguments: ["<a", "<!--", "<b \"", "&", "{{c1::", "<br>", " "])
    func repeatedText(_ part: String) {
        let value = String(repeating: part, count: 400_000)
        let front =
            "{{text:F}}{{cloze:F}}" + String(repeating: "{{#F}}{{text:F}}{{/F}}", count: 5_000)
        _ = card(front, "{{FrontSide}}{{F}}", [value, "", ""], css: value).render(.answer)
    }

    /// The same for a chain of filters, a field over the limit, and names that are not fields.
    @Test(
        .timeLimit(.minutes(1)),
        arguments: [
            "{{" + String(repeating: "hint:", count: 100_000) + "F}}",
            String(repeating: "{{#F}}{{/F}}", count: 100_000),
            String(repeating: "{{#Deck}}{{/Deck}}", count: 100_000),
        ])
    func repeatedWork(_ front: String) {
        let long = String(repeating: "a", count: 6_000_000)
        let side = card(front, "", [long, "", ""], deck: long).render(.question)
        #expect(side.features == [.longText])
    }

    @Test func missingTemplateIsBroken() {
        let type = NoteType(id: 1, name: "", isCloze: false, fields: [], templates: [], css: "")
        let note = Note(id: 1, guid: "", noteTypeID: 1, modified: 1, fields: [])
        let renderer = CardRenderer(
            note: note, type: type, card: CardID(deck: "", guid: "", number: 3))
        #expect(renderer.render(.answer).features == [.brokenTemplate])
    }
}
