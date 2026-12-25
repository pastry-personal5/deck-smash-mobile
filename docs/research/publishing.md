# Cost, name and licenses

Status: Active

What it takes to run the app on our own devices or publish it, and what we may use. Researched 2026-12-25. This is not legal advice.

## Cost

| | Free Apple account | Apple Developer Program |
|---|---|---|
| Price | $0 | [$99 a year](https://developer.apple.com/help/account/membership/program-enrollment/) |
| iCloud sync | [No](https://developer.apple.com/help/account/reference/supported-capabilities-ios) | Yes |
| Installed app keeps working | [7 days](https://developer.apple.com/help/account/basics/about-your-developer-account), then reinstall from Xcode | Longer; exact period not checked |
| TestFlight and App Store | No | Yes |

For comparison, [AnkiMobile](competitors.md) costs $24.99 once and already syncs.

## Name

**`ai-anki-mobile` is fine as a repository name, but not as an App Store name.**

- [App Review rule 4.1(c)](https://developer.apple.com/app-store/review/guidelines/#copycats) bars using another developer's product name in an app's name or icon without approval.
- [AnkiMobile's manual](https://docs.ankiweb.net/ankimobile/intro) says "Anki and designs are trademarks of Anki Software, LLC".
- [Anki's FAQ](https://docs.ankiweb.net/faqs/anki-knockoffs) objects to unrelated apps with "Anki" in their names. AnkiApp is now AlgoApp, and Anki Pro is now Noji.

A description such as "opens Anki decks" is a different matter from the name. We have not checked how Apple treats it.

## Licenses

The project plans to use Apache-2.0.

| Item | License | Use |
|---|---|---|
| Anki's engine and `.proto` files | AGPL-3.0 | Do not copy. Write our own reader from the [documented format](anki-formats.md) |
| [Amgi](https://github.com/antigluten/amgi), an iOS app on Anki's engine | AGPL-3.0 | Look, do not copy |
| [`swift-fsrs`](https://github.com/open-spaced-repetition/swift-fsrs) 6.0.0 | MIT | Scheduling |
| [ZIPFoundation](https://github.com/weichsel/ZIPFoundation) 0.9.21 | MIT | Opening packages |
| [zstd](https://github.com/facebook/zstd) 1.6.0 | BSD | New package format |
| [GRDB](https://github.com/groue/GRDB.swift) 7.12.1 | MIT | Optional, for SQLite |

All the libraries had a release in November 2026. The owner has not approved any of them yet.

## If we publish

- From April 2027, uploads must be [built with the iOS 27 SDK and target iOS 15 or later](https://developer.apple.com/app-store/submitting/). The installed Xcode 27.3 has that SDK.
- A privacy policy is required, even if the app collects nothing.
- Do not include or share decks made from scanned books. Their text may be under copyright.
