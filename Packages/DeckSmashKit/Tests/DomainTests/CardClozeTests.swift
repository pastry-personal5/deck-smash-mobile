import Domain
import Foundation
import Testing

/// The expected results match Anki 26.11, without its `data-` attributes.
@Suite struct CardClozeTests {
    private func cloze(_ value: String, number: Int = 0, _ side: CardSide.Kind) -> String {
        card("{{cloze:F}}", "{{cloze:F}}", [value, "", ""], isCloze: true, number: number)
            .text(side)
            .replacing("<span class=\"cloze\">", with: "<")
            .replacing("<span class=\"cloze-inactive\">", with: "(")
            .replacing("</span>", with: ">")
    }

    @Test(arguments: [
        ("a {{c1::one}} b {{c2::two::hh}}", "a <[...]> b (two>", "a <one> b (two>"),
        ("{{c1::x {{c2::y}} z}}", "<[...]>", "<x (y> z>"),
        ("{{c2::x {{c1::y}} z}}", "(x <[...]> z>", "(x <y> z>"),
        ("{{c1,2::multi}} q", "<[...]> q", "<multi> q"),
        ("{{c1::}} e", "<[...]> e", "<> e"),
        ("{{c1::a::b::c}} {{c1::d}}", "<[b::c]> <[...]>", "<a> <d>"),
        ("}} {{c1::a}} ::", "}} <[...]> ::", "}} <a> ::"),
        ("{{c1::a<br>b::<b>h</b>}}", "<[<b>h</b>]>", "<a<br>b>"),
        ("{{C1::up}} {{c1:x}} {{cx::y}}", "{{C1::up}} {{c1:x}} {{cx::y}}", nil),
        ("a {{c1::open {{c2::b}}", "a {{c1::open (b>", nil),
    ])
    func deletions(_ value: String, _ question: String, _ answer: String?) {
        #expect(cloze(value, .question) == question)
        #expect(cloze(value, .answer) == answer ?? question)
    }

    @Test func otherNumbers() {
        let value = "{{c1::one}} {{c2::two::hh}}"
        #expect(cloze(value, number: 1, .question) == "(one> <[hh]>")
        #expect(cloze(value, number: 1, .answer) == "(one> <two>")
    }

    @Test func conditionsByNumber() {
        let front = "{{#c1}}one{{/c1}}{{#c2}}two{{/c2}}{{^c1}}not one{{/c1}}"
        #expect(card(front, isCloze: true).text(.question) == "one")
        #expect(card(front, isCloze: true, number: 1).text(.question) == "twonot one")
        #expect(card(front, isCloze: true).render(.question).features.isEmpty)
    }

    @Test func withOtherFilters() {
        let values = ["a {{c1::<b>one</b>}}", "", ""]
        let renderer = card("{{text:cloze:F}}", "{{text:cloze:F}}|{{F}}", values, isCloze: true)
        #expect(renderer.text(.question) == "a [...]")
        #expect(renderer.text(.answer) == "a one|a {{c1::<b>one</b>}}")
    }

    /// Would otherwise take minutes, or end the app.
    @Test(.timeLimit(.minutes(1))) func veryDeepNesting() {
        let value =
            String(repeating: "{{c1::", count: 200_000) + "x"
            + String(repeating: "}}", count: 200_000)
        #expect(cloze(value, .answer).contains("x"))
    }
}
