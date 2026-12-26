import Domain
import Foundation
import Testing

@Suite struct CardFeatureTests {
    @Test(arguments: [
        ("{{type:F}}", CardFeature.typedAnswer, ""),
        ("{{type:nc:F}}", .typedAnswer, ""),
        ("{{tts en_US:F}}", .spokenText, ""),
        ("[anki:tts lang=en_US]{{F}}[/anki:tts]", .spokenText, ""),
        ("{{furigana:F}}", .furigana, "front"),
        ("{{kana:F}}", .furigana, "front"),
        ("{{kanji:F}}", .furigana, "front"),
        ("{{Tags}}", .tags, ""),
        ("{{#Tags}}a{{/Tags}}", .tags, ""),
        ("{{unknown-filter:F}}", .unknownFilter, "front"),
        ("\\({{F}}\\)", .maths, "\\(front\\)"),
        ("\\[{{F}}\\]", .maths, "\\[front\\]"),
        ("<anki-mathjax>x</anki-mathjax>", .maths, "<anki-mathjax>x</anki-mathjax>"),
        ("[latex]{{F}}[/latex]", .latex, "[latex]front[/latex]"),
        ("[$]{{F}}[/$]", .latex, "[$]front[/$]"),
        ("<SCRIPT>a</SCRIPT>", .scripts, "<SCRIPT>a</SCRIPT>"),
    ])
    func unsupported(_ front: String, _ feature: CardFeature, _ text: String) {
        #expect(card("x\(front)y").render(.question).features == [feature])
        #expect(card("x\(front)y").text(.question) == "x\(text)y")
        #expect(card("x", "y\(front)").features == [feature])
    }

    @Test func imageOcclusion() {
        let values = ["{{c1::image-occlusion:rect:left=.1}}<br>", "<img src=\"a.png\">", ""]
        let renderer = card("{{cloze:F}}{{B}}", "{{cloze:F}}{{B}}", values, isCloze: true)
        #expect(renderer.text(.question) == "<br><img src=\"a.png\">")
        #expect(renderer.features == [.imageOcclusion])
    }

    @Test func eachSideNamesItsOwn() {
        let renderer = card("{{type:F}}", "{{furigana:B}}")
        #expect(renderer.render(.question).features == [.typedAnswer])
        #expect(renderer.render(.answer).features == [.furigana])
        #expect(renderer.features == [.typedAnswer, .furigana])
        #expect(card("{{type:F}}", "{{FrontSide}}").render(.answer).features == [.typedAnswer])
        #expect(card("{{F}}", "{{B}}").features.isEmpty)
    }

    @Test func soundsBecomePlayButtons() {
        let values = ["a [sound:one.mp3]", "b[sound:사과 소리.mp3] [sound:x &amp; y.mp3]", ""]
        let renderer = card("{{F}}", "{{FrontSide}}{{B}}", values)
        #expect(renderer.render(.question).sounds == [.init(file: "one.mp3", isRepeated: false)])
        let answer = renderer.render(.answer)
        #expect(
            answer.sounds == [
                .init(file: "one.mp3", isRepeated: true),
                .init(file: "사과 소리.mp3", isRepeated: false),
                .init(file: "x & y.mp3", isRepeated: false),
            ])
        for number in 0..<3 {
            #expect(answer.html.contains("class=\"replay-button\" href=\"play:\(number)\""))
        }
        #expect(!answer.html.contains("play:3") && !answer.html.contains("[sound:"))
        #expect(card("{{F}}", "{{B}}", values).render(.answer).sounds.count == 2)
        #expect(card("[sound:never closed").text(.question) == "[sound:never closed")
    }

    /// Otherwise the part after `#` is lost, and the image stays blank without a warning.
    @Test(arguments: [
        ("\"C# one.png\"", "C# one.png", "\"C%23%20one%2Epng\""),
        ("'50% off.png'", "50% off.png", "'50%25%20off%2Epng'"),
        ("a%23b.png", "a#b.png", "a%23b%2Epng"),
        ("\"a b.png\"", "a b.png", "\"a b.png\""),
        ("\"https://example.com/#a\"", "https://example.com/#a", "\"https://example.com/#a\""),
    ])
    func imageLinks(_ source: String, _ name: String, _ link: String) {
        let renderer = card("a<img alt=x src=\(source)>b<img src=c.png>")
        #expect(renderer.render(.question).images == [name, "c.png"])
        #expect(renderer.text(.question) == "a<img alt=x src=\(link)>b<img src=c.png>")
    }

    @Test func imageNames() {
        let front = """
            <img src="a.png"><IMG alt='>' SRC='사과 소리.png'><img src=c.png>
            <img src="d%20e.png"><img src="f&amp;g.png"><img src="data:image/png;base64,AA">
            <img src="https://example.com/h.png"><image src="no.png"><img alt="none">
            <img src="a.png"><!-- <img src="old.png"> --><img alt="<!--" src="i.png">
            <!-- <img src="older.png">
            """
        #expect(
            card(front).render(.question).images == [
                "a.png", "사과 소리.png", "c.png", "d e.png", "f&g.png", "https://example.com/h.png",
                "i.png",
            ])
    }
}
