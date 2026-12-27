# Cost, name and licenses

Status: Done

What it takes to run the app on our own devices or publish it, and what we may use. Researched 2026-12-25. This is not legal advice.

## Cost

| | Free Apple account | Apple Developer Program |
|---|---|---|
| Price | $0 | [$99 a year](https://developer.apple.com/help/account/membership/program-enrollment/) |
| iCloud sync | [No](https://developer.apple.com/help/account/reference/supported-capabilities-ios) | Yes |
| Installed app keeps working | [7 days](https://developer.apple.com/help/account/basics/about-your-developer-account), then reinstall from Xcode | Longer; exact period not checked |
| TestFlight and App Store | No | Yes |

**The owner chose the free account.** The app is for the owner's own devices, so TestFlight and the App Store are not needed. Use the [install command for each device](../contribution-guide.md#install-on-a-device) to renew it every 7 days.

A free account also allows only 3 devices and 3 apps per device.

**Warn before the app expires.** The installed app contains its signing profile, which has an [expiration date](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles). The app reads it and shows it [in Problems](../ux-design.md#problems) from two days before.

**A reinstall alone does not move the date.** Xcode reuses a profile until it ends: an app built on 27 December 2026 still carried the profile made the day before. With the old profile put aside, Xcode got a new one that lasts 7 days. Both device install targets [renew the profile](../phase-1/milestone-17-install-expiry-architecture.md#renewing-the-profile). Run in Xcode does not.

**Reinstall over the old app; do not delete it first.** Installing over it normally keeps the app's data, but we found no Apple statement for free accounts. The [iCloud Drive folder](icloud-sync.md) holds a copy of the reviews either way.

## Name

**The product name is Deck Smash.** The owner chose it on 2026-12-25. The project name in kebab case is `deck-smash`, and in camel case `DeckSmash`. The repository is `deck-smash-mobile`.

We have not checked whether the name is free on the App Store or as a trademark.

It avoids "Anki", which an App Store name cannot use:

- [App Review rule 4.1(c)](https://developer.apple.com/app-store/review/guidelines/#copycats) bars using another developer's product name in an app's name or icon without approval.
- [AnkiMobile's manual](https://docs.ankiweb.net/ankimobile/intro) says "Anki and designs are trademarks of Anki Software, LLC".
- [Anki's FAQ](https://docs.ankiweb.net/faqs/anki-knockoffs) objects to unrelated apps with "Anki" in their names. AnkiApp is now AlgoApp, and Anki Pro is now Noji.

A description such as "opens Anki decks" is a different matter from the name. We have not checked how Apple treats it.

## Licenses

Deck Smash uses [Apache-2.0](../../LICENSE).

| Item | License | Use |
|---|---|---|
| Anki's engine and `.proto` files | AGPL-3.0 | Do not copy. Write our own reader from the [documented format](anki-formats.md) |
| [Amgi](https://github.com/antigluten/amgi), an iOS app on Anki's engine | AGPL-3.0 | Look, do not copy |
| [`swift-fsrs`](https://github.com/open-spaced-repetition/swift-fsrs) 6.0.0 | MIT | Scheduling |
| [ZIPFoundation](https://github.com/weichsel/ZIPFoundation) 0.9.21 | MIT | Opening packages |
| [zstd](https://github.com/meta/zstd) 1.6.0 | BSD | New package format |
| [GRDB](https://github.com/groue/GRDB.swift) 7.12.1 | MIT | The app's database, and reading packages |

All the libraries had a release in November 2026. The owner approved all four by 2026-12-26. Each is added when the first feature that uses it is built, so the project never carries an unused one.

## If we publish

- From April 2027, uploads must be [built with the iOS 27 SDK and target iOS 15 or later](https://developer.apple.com/app-store/submitting/). The installed Xcode 27.3 has that SDK.
- A privacy policy is required, even if the app collects nothing.
- Do not include or share decks made from scanned books. Their text may be under copyright.
