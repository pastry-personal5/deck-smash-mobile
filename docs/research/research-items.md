# Research items (P1-M1)

Status: Active

What we needed to find out before designing the app, and the answers so far. Researched 2026-12-25. Each answer links to its evidence.

## Main results

1. **We can read every Anki package format in Swift.** Tested, including decks from the real ai-anki-deck-creator exporter.
2. **iCloud sync needs Apple's paid developer program, $99 a year.** A free Apple account cannot use iCloud in its apps.
3. **"Anki" cannot be in the app's name on the App Store** without the owner's permission.
4. **The Swift scheduling library counts days in UTC.** In Korea its day changes at 09:00, which gives wrong intervals for morning study. Tested, with a simple fix.

## Items

| ID | Question | Answer | State |
|---|---|---|---|
| R1 | Which deck formats exist, and can we read them? | Three package versions; all read in Swift. [Formats](anki-formats.md) | Answered |
| R2 | How do cards turn into something to show? | HTML templates in a web view, with a template engine we write. [Cards](cards-and-scheduling.md#showing-cards) | Answered |
| R3 | Can audio play by itself on the front? | Yes, with the iPhone's own audio player instead of the web view. [Audio](cards-and-scheduling.md#audio) | Needs an iPhone test |
| R4 | How do we schedule reviews? | FSRS-6 through `swift-fsrs`, with a corrected day boundary. [Scheduling](cards-and-scheduling.md#scheduling) | Answered |
| R5 | How do we sync through iCloud? | Sync each deck as one file and each review as one small record. [Sync](icloud-sync.md) | Needs a two-device test |
| R6 | What can we use and publish legally? | Our own code only; avoid Anki's code and name. [Publishing](publishing.md) | Answered, not legal advice |
| R7 | What does it cost to run and publish? | $99 a year. [Publishing](publishing.md#cost) | Answered |
| R8 | Can existing Anki progress come along? | The data is in the package. Converting older, non-FSRS progress is not worked out. [Progress](anki-formats.md#study-progress) | Partly answered |
| R9 | Are decks from strangers safe to open? | Treat them as untrusted web pages. [Safety](cards-and-scheduling.md#safety) | Rules proposed |
| R10 | How common are the harder card features in real decks? | Unknown. We need sample decks. | Open |

## Decisions for the owner

1. **Pay $99 a year?** Without it there is no iCloud sync, and an installed app stops working after 7 days until it is reinstalled.
2. **Personal use or App Store?** This decides the name, the review rules and how polished "any deck" must be.
3. **What does "any Anki deck" mean for the first version?** See the [proposed levels](cards-and-scheduling.md#proposed-support-levels).
4. **Import existing Anki progress, or start fresh?**
5. **Which devices and iOS versions?** iOS 26 or later allows SwiftUI's own web view.

## Changes to earlier research

[feasibility.md](feasibility.md) was written for ai-anki-deck-creator decks only. These points no longer hold:

- It says newer formats can be ignored. "Any Anki deck" needs them.
- It leaves out arbitrary decks and Anki's template engine. Both are now in scope.
- It calls the sync method unresearched. See [icloud-sync.md](icloud-sync.md).

Its cost comparison should also include the $99 a year. AnkiMobile costs $24.99 once.

## Not researched

- Accessibility, iPad layout, widgets, Apple Watch and Mac versions.
- AI features. The project name suggests them, but none are in scope.
- Speed and battery use on a real iPhone.
