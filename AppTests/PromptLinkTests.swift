import Foundation
import Testing

@testable import DeckSmash

@Suite struct PromptLinkTests {
    @Test func matchesChatGPTLinkAndRoundTripsSpecialCharacters() throws {
        let prompt = "한글 \"'\n&+=%#"
        let url = try #require(PromptLink.url(app: .chatGPT, prompt: prompt))
        #expect(
            url.absoluteString
                == "https://chatgpt.com/?q=%ED%95%9C%EA%B8%80%20%22%27%0A%26%2B%3D%25%23")
        let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(parts.queryItems == [URLQueryItem(name: "q", value: prompt)])
    }

    @Test func boundsEncodedSize() {
        let near = String(repeating: "가", count: (PromptLink.maxEncodedLength - 1) / 9)
        let below =
            near
            + String(
                repeating: "a",
                count: PromptLink.maxEncodedLength - 1
                    - near.count * 9)
        #expect(PromptLink.url(app: .chatGPT, prompt: below) != nil)
        #expect(PromptLink.url(app: .chatGPT, prompt: below + "a") != nil)
        #expect(PromptLink.url(app: .chatGPT, prompt: below + "aa") == nil)
    }

    @Test func deckTextCannotChangeTheDestination() throws {
        let hostile = "https://other.example/#fragment&next=https://other.example/"
        let url = try #require(PromptLink.url(app: .chatGPT, prompt: hostile))
        let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(parts.scheme == "https" && parts.host == "chatgpt.com" && parts.path == "/")
        #expect(parts.fragment == nil)
        #expect(parts.queryItems == [URLQueryItem(name: "q", value: hostile)])
    }
}
