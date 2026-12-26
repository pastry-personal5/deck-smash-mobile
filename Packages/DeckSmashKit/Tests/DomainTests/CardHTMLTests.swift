import Domain
import Foundation
import Testing

@Suite struct CardHTMLTests {
    private func page(
        _ css: String = "", front: String = "{{F}}", isDark: Bool = false, scale: Double = 1
    ) -> CardSide {
        card(front, css: css).render(.question, look: CardLook(isDark: isDark, textScale: scale))
    }

    @Test func policyComesBeforeAnythingFromTheDeck() throws {
        let html = page("DECK").html
        let policy = try #require(html.range(of: "Content-Security-Policy"))
        let defaults = try #require(html.range(of: "text-size-adjust"))
        let deck = try #require(html.range(of: "DECK"))
        #expect(policy.lowerBound < defaults.lowerBound && defaults.lowerBound < deck.lowerBound)
        #expect(html.contains("default-src 'none'"))
    }

    @Test func classes() {
        #expect(page().html.contains("<body class=\"card card1 mobile\">"))
        #expect(card("a", number: 1).render(.question).html.contains("card card2 mobile"))
        // As in Anki, although all cards of a cloze note share one template.
        let cloze = card("a", isCloze: true, number: 1).render(.question)
        #expect(cloze.html.contains("card card2 mobile"))
        #expect(page(isDark: true).html.contains("card card1 mobile nightMode night_mode"))
    }

    @Test func darkMode() {
        #expect(!page().isDark)
        #expect(page(isDark: true).isDark)
        #expect(
            page(".a { font-size: 20px; border-color: red; --color: red }", isDark: true).isDark)
        #expect(page("/* color: red; */", isDark: true).isDark)
    }

    @Test(arguments: [
        ".card { color: black; }", ".card{background-color:white}", "a{}b{BACKGROUND : red}",
    ])
    func ownColoursGetALightPage(_ css: String) {
        let light = page(css, isDark: true)
        #expect(!light.isDark)
        #expect(!light.html.contains("nightMode"))
        for rule in [
            ".nightMode { color: red }", ".night_mode a {}",
            "@media (prefers-color-scheme: dark) {}",
        ] {
            #expect(page(css + rule, isDark: true).isDark)
        }
    }

    @Test func onlyStylingCountsAsOwnColours() {
        #expect(!page(front: "<b style=\"color: red\">{{F}}</b>", isDark: true).isDark)
        let values = ["<b style=\"color: black\">a</b>", "", ""]
        let side = card("{{F}}", "", values).render(
            .question, look: CardLook(isDark: true, textScale: 1))
        #expect(side.isDark)
    }

    @Test(arguments: [(0.5, 100), (1, 100), (1.234, 123), (2, 200), (3.1, 200)])
    func textSize(_ scale: Double, _ percent: Int) {
        #expect(page(scale: scale).html.contains("text-size-adjust: \(percent)% !important"))
    }

    @Test(arguments: [(0.5, 85), (1, 85), (2, 170), (3.1, 170)])
    func answersAreSmaller(_ scale: Double, _ percent: Int) {
        let side = card("a", "b").render(.answer, look: CardLook(textScale: scale))
        #expect(side.html.contains("text-size-adjust: \(percent)% !important"))
    }

    /// A small file must not fill the memory by repeating a long field.
    @Test func lengthLimit() {
        let long = String(repeating: "가", count: 1_000_000)
        let front = String(repeating: "{{F}}", count: 10_000)
        let side = card(front, "", [long, "", ""]).render(.question)
        #expect(side.features == [.longText])
        #expect(side.html.utf8.count < 5_100_000)
        let sounds = String(repeating: "[sound:]", count: 600_000)
        let buttons = card("{{F}}", "", [sounds, "", ""]).render(.question)
        #expect(buttons.features == [.longText])
        #expect(buttons.html.utf8.count < 5_100_000)
    }

    @Test(arguments: [(70, 1.0, 70), (100, 1.0, 100), (70, 2.0, 140)])
    func chosenAnswerSize(_ size: Int, _ scale: Double, _ percent: Int) {
        let look = CardLook(textScale: scale, answerSize: size)
        let card = card("a", "b")
        #expect(card.render(.answer, look: look).html.contains("adjust: \(percent)% !important"))
        let question = card.render(.question, look: look)
        #expect(question.html.contains("adjust: \(Int(scale * 100))% !important"))
    }
}
