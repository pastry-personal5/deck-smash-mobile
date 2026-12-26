import Domain
import Foundation

enum PromptLink {
    static let maxEncodedLength = 4_000
    private static let asciiLettersAndDigits = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")

    static func url(app: PromptApp, prompt: String) -> URL? {
        guard
            let query = prompt.addingPercentEncoding(withAllowedCharacters: asciiLettersAndDigits),
            query.utf8.count <= maxEncodedLength
        else { return nil }
        switch app {
        case .chatGPT: return URL(string: "https://chatgpt.com/?q=" + query)
        }
    }
}
