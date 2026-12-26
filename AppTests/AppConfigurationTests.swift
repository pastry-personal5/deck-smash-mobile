import Foundation
import Testing
import UIKit

/// Checks the built app, because these settings live in project.yml, not in code.
@Suite struct AppConfigurationTests {
    private let info = Bundle.main.infoDictionary ?? [:]

    @Test func bundleIDNeverChanges() {
        #expect(Bundle.main.bundleIdentifier == "com.unidentifiedstealthstartup.DeckSmash")
    }

    /// On an iPad, iOS reports the four orientations of the iPad.
    @Test(.enabled { await UIDevice.current.userInterfaceIdiom == .phone })
    func iPhoneStaysUpright() {
        let orientations = info["UISupportedInterfaceOrientations"] as? [String]
        #expect(orientations == ["UIInterfaceOrientationPortrait"])
    }

    @Test func iPadHasOneWindow() {
        let manifest = info["UIApplicationSceneManifest"] as? [String: Any]
        #expect(manifest?["UIApplicationSupportsMultipleScenes"] as? Bool == false)
    }

    @Test func hasAnIcon() {
        let icons = info["CFBundleIcons"] as? [String: Any]
        let primary = icons?["CFBundlePrimaryIcon"] as? [String: Any]
        #expect(primary?["CFBundleIconName"] as? String == "AppIcon")
    }
}
