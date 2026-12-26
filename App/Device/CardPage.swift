import Application
import Foundation
import Observation
import UniformTypeIdentifiers
import WebKit

/// Shows cards, which are web pages from strangers. They run no code, reach no server and open
/// nothing by themselves. Each protection works without the others.
@MainActor
final class CardPage {
    let page: WebPage
    private let navigation: CardNavigation
    private let images: CardImages
    private var side: (html: String, address: URL)?
    private var lastReload: ContinuousClock.Instant?
    private var loading: Task<Void, Never>?
    private var watching: Task<Void, Never>?

    /// Throws if web addresses cannot be blocked. No card may be shown then.
    init(
        openLink: @escaping (URL) -> Void, play: @escaping (Int) -> Void
    ) async throws {
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.defaultNavigationPreferences.allowsContentJavaScript = false
        // As websites for a Mac, which large iPads ask for, cards would ignore their text size.
        configuration.defaultNavigationPreferences.preferredContentMode = .mobile
        configuration.userContentController.add(try await Self.blockingRules())
        images = CardImages()
        configuration.urlSchemeHandlers[URLScheme("deck")!] = images
        navigation = CardNavigation(openLink: openLink, play: play)
        page = WebPage(configuration: configuration, navigationDecider: navigation)
        watch()
    }

    deinit {
        loading?.cancel()
        watching?.cancel()
    }

    /// Returns when the side is on the page, or when a newer one has taken its place.
    func show(_ html: String, media: PackageMedia) async {
        // A new address for each side, so that late requests of the last one get no images.
        let address = URL(string: "deck://\(UUID().uuidString.lowercased())/#answer")!
        images.show(media, at: address.host())
        side = (html, address)
        lastReload = nil
        await load()
    }

    /// Reads the current side, with the deck's own scripts still off.
    func selectedText() async -> String? {
        let address = side?.address
        let selected = try? await page.callJavaScript(
            "return getSelection().toString()", contentWorld: .defaultClient)
        guard side?.address == address else { return nil }
        return selected as? String
    }

    private func load() async {
        guard let side else { return }
        navigation.expected = side.address
        // WebKit never ends a load that another one replaced.
        loading?.cancel()
        let task = Task { [page] in
            // Starting a load that was already cancelled also stops the one after it.
            if Task.isCancelled { return }
            // `watch` takes care of a process that ends. Any other error means a newer side.
            do { for try await _ in page.load(html: side.html, baseURL: side.address) {} } catch {}
        }
        loading = task
        await task.value
    }

    /// The process that draws the page can end at any time, for example while the app is in the
    /// background. The side is then loaded again.
    private func watch() {
        watching = Task { [weak self, page] in
            while !Task.isCancelled {
                do {
                    for try await _ in page.navigations {}
                    return
                } catch WebPage.NavigationError.webContentProcessTerminated {
                    await self?.reload()
                } catch WebPage.NavigationError.pageClosed {
                    return
                } catch {
                    // Such as a load that a newer one replaced. The sequence ends at every error.
                    continue
                }
            }
        }
    }

    /// Not again and again: a card that ends the process every time stays empty.
    private func reload() async {
        if let lastReload, lastReload.duration(to: .now) < .seconds(10) { return }
        lastReload = .now
        await load()
    }

    /// Blocks every address except those of the deck. The patterns know no "or".
    private static func blockingRules() async throws -> WKContentRuleList {
        let allowed = ["deck", "data", "about"].map {
            #",{"trigger":{"url-filter":"^\#($0):"},"action":{"type":"ignore-previous-rules"}}"#
        }
        let block = #"{"trigger":{"url-filter":".*"},"action":{"type":"block"}}"#
        let rules = try await WKContentRuleListStore.default()?.compileContentRuleList(
            forIdentifier: "cards", encodedContentRuleList: "[\(block)\(allowed.joined())]")
        guard let rules else { throw CocoaError(.featureUnsupported) }
        return rules
    }
}

/// Decides about every page load, not only about taps.
@MainActor
final class CardNavigation: WebPage.NavigationDeciding {
    /// The one load that the app has started.
    var expected: URL?
    private var current: URL?
    private let openLink: (URL) -> Void
    private let play: (Int) -> Void

    init(openLink: @escaping (URL) -> Void, play: @escaping (Int) -> Void) {
        self.openLink = openLink
        self.play = play
    }

    func decidePolicy(
        for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences
    ) async -> WKNavigationActionPolicy {
        preferences.allowsContentJavaScript = false
        guard let url = action.request.url else { return .cancel }
        return decide(
            url, isTap: action.navigationType == .linkActivated,
            isMainFrame: action.target?.isMainFrame ?? true)
    }

    func decide(_ url: URL, isTap: Bool, isMainFrame: Bool) -> WKNavigationActionPolicy {
        if !isTap {
            guard isMainFrame, url == expected else { return .cancel }
            expected = nil
            current = url
            return .allow
        }
        switch url.scheme?.lowercased() {
        case "http", "https": openLink(url)
        case "play":
            if let sound = Int(url.absoluteString.dropFirst("play:".count)) { play(sound) }
        // A jump within the page.
        case "deck" where isMainFrame && url.host() == current?.host() && url.path() == "/":
            return .allow
        default: break
        }
        return .cancel
    }
}

/// Answers `deck://` addresses with media of the deck file that the current card comes from.
final class CardImages: URLSchemeHandler, @unchecked Sendable {
    // WebKit asks from any thread.
    private let lock = NSLock()
    private var media: PackageMedia?
    private var host: String?

    func show(_ media: PackageMedia, at host: String?) {
        lock.withLock { (self.media, self.host) = (media, host) }
    }

    func reply(
        for request: URLRequest
    ) -> AsyncThrowingStream<URLSchemeTaskResult, any Error> {
        let (media, host) = lock.withLock { (self.media, self.host) }
        return AsyncThrowingStream { continuation in
            let task = Task {
                // Never a path: the name is only looked up in the list of media.
                guard let url = request.url, let media, url.host() == host,
                    let data = await media.data(String(url.path(percentEncoded: false).dropFirst()))
                else { return continuation.finish(throwing: URLError(.fileDoesNotExist)) }
                let type = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType
                continuation.yield(
                    .response(
                        URLResponse(
                            url: url, mimeType: type ?? "application/octet-stream",
                            expectedContentLength: data.count, textEncodingName: nil)))
                continuation.yield(.data(data))
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
