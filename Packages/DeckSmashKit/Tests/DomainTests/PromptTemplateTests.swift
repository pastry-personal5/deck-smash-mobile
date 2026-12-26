import Domain
import Testing

@Suite struct PromptTemplateTests {
    @Test func fillsSlotsOnceAndKeepsLineBreaks() throws {
        let template = try #require(
            PromptTemplate(name: "Test", app: .chatGPT, text: "{word}\n{selection}\n{word}"))
        #expect(
            template.fill(word: "{selection}", selection: "한국어\n{word}")
                == "{selection}\n한국어\n{word}\n{selection}")
        #expect(template.fill(word: "word", selection: nil) == "word\nword\nword")
        #expect(template.fill(word: "word", selection: " \n ") == "word\nword\nword")
    }

    @Test func rejectsInvalidFiles() {
        for text in ["", "no slot", "use {word} and {wrod}", "{selection", "{word}}"] {
            #expect(PromptTemplate(name: "Test", app: .chatGPT, text: text) == nil)
        }
    }

    @Test func boundsTheSelectedTextWithoutBreakingUTF8() throws {
        let template = try #require(
            PromptTemplate(name: "Test", app: .chatGPT, text: " \n{selection}\n "))
        let text = template.fill(word: "word", selection: String(repeating: "한", count: 4_000))
        #expect(text.utf8.count == 9_999)
        #expect(text == String(repeating: "한", count: 3_333))
    }
}
