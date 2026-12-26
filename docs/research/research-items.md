# Research items (P1-M1)

Status: Done

What we needed to find out before designing the app, and the answers so far. Researched 2026-12-25. Each answer links to its evidence.

## Main results

1. **We can read every Anki package format in Swift.** Tested, including decks from the real ai-anki-deck-creator exporter.
2. **Normal iCloud sync needs Apple's paid developer program, $99 a year.** The owner declined it, so we plan to sync through a folder in iCloud Drive instead. Access to such a folder [works on the iPhone](icloud-sync.md#tested-on-an-iphone).
3. **"Anki" cannot be in the app's name on the App Store** without its owner's permission. Our product name is [Deck Smash](publishing.md#name).
4. **The Swift scheduling library counts days in UTC.** In Korea its day changes at 09:00, which gives wrong intervals for morning study. Tested, with a simple fix.

## Items

| ID | Question | Answer | State |
|---|---|---|---|
| R1 | Which deck formats exist, and can we read them? | Three package versions; all read in Swift. [Formats](anki-formats.md) | Answered |
| R2 | How do cards turn into something to show? | HTML templates in a web view, with a template engine we write. [Cards](cards-and-scheduling.md#showing-cards) | Answered |
| R3 | Can audio play by itself on the front? | Yes, with the iPhone's own audio player instead of the web view. [Audio](cards-and-scheduling.md#audio) | Answered, tested on an iPhone |
| R4 | How do we schedule reviews? | FSRS-6 through `swift-fsrs` 6.0.0, with a corrected day boundary. [Scheduling](cards-and-scheduling.md#scheduling) | Answered |
| R5 | How do we sync through iCloud? | Keep deck and review files in an iCloud Drive folder. [Sync](icloud-sync.md) | Folder access tested on an iPhone; two devices [exempt](../phase-1/phase-1.md#exempt) |
| R6 | What can we use and publish legally? | Our own code only; avoid Anki's code and name. [Publishing](publishing.md) | Answered, not legal advice |
| R7 | What does it cost to run and publish? | Nothing for own use, with a reinstall every 7 days; $99 a year to publish. [Publishing](publishing.md#cost) | Answered |
| R8 | Can existing Anki progress come along? | Possible, but not wanted. [Progress](anki-formats.md#study-progress) | Closed |
| R9 | Are decks from strangers safe to open? | Treat them as untrusted web pages. [Rules](../software-architecture.md#untrusted-decks) | Answered |
| R10 | Which card features do the owner's decks use? | Only text, CSS and MP3. [Decks](study-experience.md#the-decks) | Answered |
| R11 | Can a card open ChatGPT or Claude with a ready-made prompt? | Yes, but the user taps Send. [AI prompts](ai-prompts.md) | Answered, tested on an iPhone |
| R12 | What happens when a word appears in two units? | Each unit keeps its own card. [Repeated words](study-experience.md#repeated-words) | Decided |
| R13 | How long does answer audio run? | About 15 seconds, up to a minute. All of it plays. [Audio length](study-experience.md#audio-length) | Decided |
| R14 | How much daily study do 1,704 cards need? | About 80 reviews a day at 20 new cards. [Workload](study-experience.md#daily-workload) | Answered |
| R15 | How should files in the sync folder be arranged? | One log file per install per month. [Sync folder](../architecture/data-and-sync.md#sync-folder) | Answered |
| R16 | How do we live with the 7-day limit? | Warn early, and install over the old app. [Cost](publishing.md#cost) | Answered; the 7-day test is [exempt](../phase-1/phase-1.md#exempt) |
| R17 | Do reminders and lock-screen audio work with a free account? | Apple's rules allow both. [Study](study-experience.md#reminders) | Answered |

## Decided by the owner

Decided 2026-12-25, except where another date is given.

| Topic | Decision |
|---|---|
| Goal | Build it, for better features than AnkiMobile |
| First better feature | [AI prompt buttons](ai-prompts.md): prompt templates with a slot for the word, opened in an AI app such as ChatGPT or Claude. The user taps Send there |
| AI prompt templates | [Each belongs to one AI app](ai-prompts.md#decision). ChatGPT is the only one for now, a prompt can hold the word and the selected text, and the templates are [files in the project](../../assets/templates/README.md). Decided 2026-12-26 |
| iPad list and imports, deleting with a waiting file, Appearance per device, expiry warning | In the plans of [P1-M13](../phase-1/milestone-13-ipad-layout-overview.md#decided-by-the-owner), [P1-M14](../phase-1/milestone-14-managing-decks-overview.md#decided-by-the-owner) and [P1-M18](../phase-1/milestone-18-notifications-overview.md#decided-by-the-owner). Decided 2026-12-26 |
| iPad layout: wide windows, readable width, the edge swipe, taps while a grade is saved | [As proposed in the plan of P1-M13](../phase-1/milestone-13-ipad-layout-overview.md#decided-for-this-milestone). Accepted when the owner had the plan carried out on 2026-12-26 |
| Managing decks: Appearance, saving the daily limit, files not ready, renamed or deleted decks | [As proposed in the plan of P1-M14](../phase-1/milestone-14-managing-decks-overview.md#decided-for-this-milestone). Accepted when the owner had the plan carried out on 2026-12-26 |
| Users | Only the owner at first |
| Apple's paid program | No. Reinstall the app every 7 days. `make install` [may renew the signing profile](../phase-1/milestone-17-install-expiry-architecture.md#renewing-the-profile), decided 2026-12-27 |
| Sync | [A folder in iCloud Drive](icloud-sync.md) that the user picks |
| Sync: after an import, a folder in the trash, a failed sync, a folder outside iCloud Drive | [As proposed in the plan of P1-M12](../phase-1/milestone-12-sync-overview.md#decided-for-this-milestone). Accepted when the owner had the plan carried out on 2026-12-26 |
| Devices | iPhone and iPad, iOS 27 or later |
| Decks | [Level 1](cards-and-scheduling.md#support-levels): common decks, every package version |
| Deck files | [Size limits, and one broken card refuses the file](../phase-1/milestone-06-reading-deck-files-overview.md#decided-by-the-owner). Decided 2026-12-26 |
| Repeated words | [A separate card for each unit](study-experience.md#repeated-words), with its own progress |
| Answer audio | [Play every clip in order](study-experience.md#audio-length) |
| New cards a day | [20 by default](study-experience.md#daily-workload), [per deck or for all decks together](../phase-1/milestone-20-polish-settings-overview.md#decided-by-the-owner). Per deck by default since 2026-12-27, for all decks before |
| Both directions of a word | [On different days](study-experience.md#daily-workload) |
| Scheduling | [FSRS-6 now, FSRS-7 later](cards-and-scheduling.md#why-not-fsrs-7). Decided 2026-12-26 |
| Scheduling until there are grades, pairing decks by name, flights west | [As proposed in the plan of P1-M10](../phase-1/milestone-10-scheduling-overview.md#decided-for-this-milestone). Accepted when the owner had the plan carried out on 2026-12-26 |
| Existing Anki progress | Not imported. Every card starts as new |
| Which decks are studied | [One at a time](../ux-design.md#decisions), picked by the user. This replaces an earlier decision to always study all of them |
| Undo | [None](../ux-design.md#decisions). A grade is final |
| Problems screen | [Lists what cannot be shown or played](../ux-design.md#problems), each reason once. Decided 2026-12-26. Since 2026-12-27 it [opens without a check, and holds the expiry notice](../phase-1/milestone-17-install-expiry-overview.md#decided-by-the-owner) |
| Other apps' sound | [Four choices in Settings](../ux-design.md#sound). At first, music gets quieter and talk pauses during study |
| Text size of answers | [A setting](../ux-design.md#settings), built in P1-M14. At first, 85% of the deck's size. Decided 2026-12-26 |
| Light or dark mode | [A setting](../ux-design.md#settings) with Auto, Dark and Light, built in P1-M14. Decided 2026-12-26 |
| Renamed decks | [Everything of the old name moves to the new one](../architecture/data-and-sync.md#renamed-decks), also from an old file imported later. Decided 2026-12-26 |
| Damaged database | [A fresh start, after asking](../architecture/data-and-sync.md#damage). The damaged data is kept. Decided 2026-12-26 |
| Backup | Deck files [stay out of the iPhone's backup](../architecture/data-and-sync.md#what-is-stored). Decided 2026-12-26 |
| Old deck files | [Deleted when a new import replaces every note](../architecture/data-and-sync.md#removing-files), or by hand. Reviews are kept |
| Layers | [Three](../software-architecture.md#layers): Domain, Application and Infrastructure |
| Name | [Deck Smash](publishing.md#name), `deck-smash` |
| Stack and license | Swift and SwiftUI, Apache-2.0 |
| Libraries | [Four approved](publishing.md#licenses), each added when first needed. Decided 2026-12-26 |
| Version 1.0.0 | [What it holds and when it is finished](../phase-1/phase-1.md#goal). Decided 2026-12-26 |
| Milestones after P1-M4 | [Order of the themes](../phase-1/phase-1.md#milestones) decided 2026-12-26. The [split of P1-M16](../phase-1/changelog.md#2026-12-27) keeps that order |
| Tests of P1-M12 on a real device | [Exempt in version 1.0.0](../phase-1/phase-1.md#exempt). Decided 2026-12-26 |
| Tests that need 7 real days | [Exempt in version 1.0.0](../phase-1/phase-1.md#exempt). Decided 2026-12-26 |
| Bundle ID | `com.unidentifiedstealthstartup.DeckSmash`. Never change it: iOS would treat it as a new app with empty data. Decided 2026-12-26 |
| Xcode project | Generated from `project.yml` with XcodeGen and not kept in git. Decided 2026-12-26 |
| Checks from P1-M4 on | `swift format`, SwiftLint and tests, all run by one command, `make check`, by hand. No git hook or GitHub Actions runs them. Turn off SwiftLint's `trailing_comma` rule, which contradicts `swift format` |

## Still open

An app list in Settings can be revisited if Ask AI adds a second app. [P1-M15 settings](../phase-1/milestone-15-ask-ai-overview.md#the-settings-screen).

The iPhone checks were done in [P1-M5](../phase-1/milestone-05-iphone-tests-overview.md), and all of them passed: the [iCloud Drive folder](icloud-sync.md#tested-on-an-iphone), the [AI prompt links](ai-prompts.md#tested-on-an-iphone) and automatic [audio](cards-and-scheduling.md#audio).

## Not researched

- Widgets, Apple Watch and Mac versions.
- AI features inside the app itself. [AI prompt buttons](ai-prompts.md) only open other apps.
- Speed and battery use on a real iPhone.
