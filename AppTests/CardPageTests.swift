import Application
import Domain
import Foundation
import Testing
import UIKit
import WebKit

@testable import DeckSmash

@MainActor @Suite struct CardPageTests {
    private func value(_ script: String, on page: WebPage) async throws -> String {
        try #require(try await page.callJavaScript("return String(\(script))") as? String)
    }

    /// Shows every harmful card at the same time, each with a server of its own. Returns how many
    /// connections each server saw.
    private func connections(
        showing show: @escaping @MainActor (_ html: String, StudyCard) async throws -> Void
    ) async throws -> [Int] {
        let cards = try await SampleDeck().cards("3 Harmful")
        let tasks = cards.map { card in
            Task {
                let server = try await TestServer()
                let side = await card.render(.question, look: CardLook())
                try await show(
                    side.html.replacing("https://example.com", with: server.address), card)
                // An unprotected card can take more than a second to connect.
                for _ in 0..<50 where server.connections == 0 {
                    try await Task.sleep(for: .milliseconds(100))
                }
                return server.connections
            }
        }
        var counts: [Int] = []
        for task in tasks { counts.append(try await task.value) }
        return counts
    }

    @Test func readsSelectionFromAnIsolatedWorld() async throws {
        let cards = try await SampleDeck().cards("3 Harmful")
        let card = try #require(cards.first)
        let page = try await CardPage(openLink: { _ in }, play: { _ in })
        await page.show(
            "<p>한국어 첫째 줄<br>Second line</p><script>document.body.innerText = 'bad'</script>",
            media: card.media)
        #expect(await page.selectedText() == "")
        try await page.page.callJavaScript(
            "getSelection().selectAllChildren(document.querySelector('p'))",
            contentWorld: .defaultClient)
        #expect(await page.selectedText() == "한국어 첫째 줄\nSecond line")
        await page.show("<p>Another card</p>", media: card.media)
        #expect(await page.selectedText() == "")
    }

    @Test func harmfulCardsDoNothing() async throws {
        var pages: [CardPage] = []
        let counts = try await connections { html, card in
            let page = try await CardPage(
                openLink: { Issue.record("Opened \($0)") }, play: { _ in })
            pages.append(page)
            await page.show(html, media: card.media)
        }
        #expect(counts == Array(repeating: 0, count: 8))
        for page in pages {
            let text = try await value("document.body.innerText", on: page.page)
            #expect(text.contains("Nothing else may happen."))
            #expect(page.page.url?.scheme == "deck")
        }
    }

    /// Large iPads ask for pages made for a Mac, which ignore it.
    @Test func textSizeWorksOnEveryDevice() async throws {
        let card = try #require(try await SampleDeck().cards("1 Supported").first)
        let page = try await CardPage(openLink: { _ in }, play: { _ in })
        var heights: [Double] = []
        for scale in [1.0, 2] {
            let side = await card.render(.answer, look: CardLook(textScale: scale))
            await page.show(side.html, media: card.media)
            let height = try await value(
                "document.querySelector('#qa').offsetHeight", on: page.page)
            heights.append(try #require(Double(height)))
        }
        #expect(heights[0] > 0 && heights[1] > 1.5 * heights[0])
    }

    /// Proves that the servers would notice.
    @Test func theSameCardsWithoutProtection() async throws {
        var pages: [WebPage] = []
        let counts = try await connections { html, _ in
            let page = WebPage()
            pages.append(page)
            let open = html.replacing("Content-Security-Policy", with: "none")
            for try await _ in page.load(html: open) {}
        }
        // Only the form and the links wait for a tap.
        #expect(counts.indices.filter { counts[$0] == 0 } == [3, 7])
    }

    @Test func imagesComeOnlyFromTheCardsOwnFile() async throws {
        let page = try await CardPage(openLink: { _ in }, play: { _ in })
        let cards = try await SampleDeck().cards("1 Supported")
        let width = "[...document.images].map(i => i.naturalWidth).join()"
        var widths: [String] = []
        for card in cards {
            let side = await card.render(.answer, look: CardLook())
            guard !side.images.isEmpty else { continue }
            await page.show(side.html, media: card.media)
            widths.append(try await value(width, on: page.page))
            // The same picture at any other address.
            let other = side.html.replacing("src=\"", with: "src=\"deck://other/")
            await page.show(other, media: card.media)
            widths.append(try await value(width, on: page.page))
        }
        #expect(widths == ["1600,80", "0,0"])
    }

    @Test(arguments: ["C# one.png", "50% off.png", "50%.png", "사과 #1.png"])
    func imagesWithSpecialNames(_ name: String) async throws {
        let picture = try #require(
            UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { _ in }.pngData())
        let type = NoteType(
            id: 1, name: "", isCloze: false, fields: ["F"],
            templates: [CardTemplate(name: "", front: "{{F}}", back: "")], css: "")
        let note = Note(
            id: 1, guid: "", noteTypeID: 1, modified: 1, fields: ["<img src=\"\(name)\">"])
        let side = CardRenderer(
            note: note, type: type, card: CardID(deck: "", guid: "", number: 0)
        ).render(.question)
        let page = try await CardPage(openLink: { _ in }, play: { _ in })
        await page.show(side.html, media: PackageMedia { $0 == name ? picture : nil })
        #expect(try await value("document.images[0].naturalWidth > 0", on: page.page) == "true")
    }

    /// WebKit would otherwise wait for the replaced load forever.
    @Test(.timeLimit(.minutes(1))) func theNewestSideWins() async throws {
        let page = try await CardPage(openLink: { _ in }, play: { _ in })
        let shows = (0..<5).map { number in
            Task { await page.show("<p>\(number)</p>", media: PackageMedia { _ in nil }) }
        }
        for show in shows { await show.value }
        #expect(try await value("document.body.innerText", on: page.page) == "4")
    }

    @Test func opensAtTheAnswer() async throws {
        let page = try await CardPage(openLink: { _ in }, play: { _ in })
        let html = "<div style='height:3000px'></div><p id=answer>a</p><div style='height:3000px'>"
        await page.show(html, media: PackageMedia { _ in nil })
        let offset = try await value("scrollY", on: page.page)
        #expect(try #require(Double(offset)) > 2_000)
        await page.show("<p>short</p>", media: PackageMedia { _ in nil })
        #expect(try await value("scrollY", on: page.page) == "0")
    }

    @Test func links() throws {
        var opened: [String] = []
        var played: [Int] = []
        let navigation = CardNavigation(
            openLink: { opened.append($0.absoluteString) }, play: { played.append($0) })
        func decide(_ url: String, isTap: Bool = true, isMainFrame: Bool = true) throws -> Bool {
            let url = try #require(URL(string: url))
            return navigation.decide(url, isTap: isTap, isMainFrame: isMainFrame) == .allow
        }
        navigation.expected = URL(string: "deck://a/#answer")
        #expect(try !decide("deck://a/#answer", isTap: false, isMainFrame: false))
        #expect(try decide("deck://a/#answer", isTap: false))
        // Only once, so a page cannot load itself again and again.
        #expect(try !decide("deck://a/#answer", isTap: false))
        #expect(try decide("deck://a/#part"))
        for url in [
            "deck://b/", "deck://a/pic.png", "https://example.com/?q=1", "http://example.com/",
            "play:2", "play:x", "javascript:1", "tel:1", "file:///etc/hosts", "about:blank",
        ] {
            #expect(try !decide(url), "\(url)")
        }
        #expect(try !decide("https://example.com/redirect", isTap: false))
        #expect(opened == ["https://example.com/?q=1", "http://example.com/"])
        #expect(played == [2])
    }
}
