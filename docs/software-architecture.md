# Software architecture

Status: Done

How Deck Smash is built: its layers, the rules between them, and where each job lives. Written 2026-12-25. Product decisions come from the [research](research/research-items.md#decided-by-the-owner) and the [UX design](ux-design.md#decisions). Stored data and sync have their own page: [Data and sync](architecture/data-and-sync.md).

## Overview

- **Three layers in one Swift package, plus the app.** Study rules sit in the middle and know nothing about SwiftUI, SQLite or iCloud.
- **One log is the source of truth.** Reviews, imports, removals and setting changes are entries that are only ever added. Schedules and card tables are calculated from the log and the imported packages, so they can be thrown away and rebuilt.
- **Everything works offline.** Studying never waits for iCloud.

## Layers

```mermaid
flowchart TD
    App["App<br/>screens, web view, audio, startup"]
    Infra["Infrastructure<br/>packages, database, FSRS, sync folder"]
    Application["Application<br/>use cases and ports"]
    Domain["Domain<br/>study rules and data types"]
    App --> Application
    App -. "startup code only" .-> Infra
    Infra --> Application
    Application --> Domain
```

Arrows show who may import whom. Nothing points outward.

| Layer | Holds | May import |
|---|---|---|
| **Domain** | Data types and rules, as plain values and functions. No files, clock or database | Foundation |
| **Application** | One type per thing the user can do, and the protocols ("ports") those types need | Domain |
| **Infrastructure** | The code behind the ports. The only layer that uses third-party libraries | Application, Domain, libraries |
| **App** | SwiftUI screens, view models, and iPhone services such as audio and notifications | Application, Domain. Startup code also imports Infrastructure |

### Rules

1. **The compiler checks the package layers.** Each is its own target, and importing an undeclared one fails the build. The startup-only rule for the app is checked in review.
2. **A protocol exists only where an inner layer needs an outer one.** There are four. Everything else is a concrete type.
3. **Time is passed in.** Domain and Application never read the clock or the time zone.
4. **Library types stay in Infrastructure.** An FSRS `Card` or a GRDB `Row` never appears in another layer.
5. **Infrastructure parts do not call each other.** A use case connects them.

## Folders

So far Home, Today, Manage Decks, Import, Ready, Study, Problems, Settings with New Cards, Appearance, Sound, Ask AI, Reminder, Sync and About, the package reader, the log and database, scheduling, and the sync folder exist. The other folders inside `App/` and `Infrastructure/` come with the first feature that needs them.

```text
Makefile                     every command; run `make` to list them
project.yml                  app settings; `make generate` turns it into DeckSmash.xcodeproj
App/                         iPhone and iPad app
  DeckSmashApp.swift         startup: creates everything and connects it
  AppModel.swift             the current screen, the decks, and startup problems
  RootView.swift  SideMenu.swift
  Words.swift                text that depends on values
  NumbersView.swift          New, Learning and Due, in their colours
  AppIcon.icon/              app icon, in every iOS look; edit it in Icon Composer
  Library/ Study/ Settings/  one folder per area: views and view models
  Device/                    audio, card web view, reminders, expiry warning
AppTests/                    tests that need the simulator
assets/sample-decks/         made-up decks for the tests and for trying the app
Packages/DeckSmashKit/
  Sources/
    Domain/
    Application/
    Infrastructure/
      DataFolder.swift       where everything is stored, and the fresh start
      Packages/  Database/  Scheduling/  Folder/
  Tests/                     one test target per layer
```

## Domain

| Part | Job |
|---|---|
| `PackageContents` | The decks, note types, notes and cards of one deck file |
| `DeckFileError` | Why a deck file is refused |
| `CardID` | Deck name, note `guid` and card number. The same on every device, and different for a [repeated word](research/study-experience.md#repeated-words) in another unit |
| `LogEntry`, `LogLine` | One review, import, removal or setting change, and how it is written as a line of JSON |
| `ImportPreview` | What importing some files would do: the decks, the questions about renamed decks, the renames to record, and whether earlier progress comes back |
| `DeckGroups` | Which decks and files are [deleted together](phase-1/milestone-14-managing-decks-architecture.md#which-decks-go-together) |
| `LogState` | What all entries add up to: the packages in use, the present deck names and the settings |
| `Moment`, `StudyDay` | A time with its UTC offset, and the study day it belongs to. A day starts at 04:00 local time. The [fix for UTC days](research/cards-and-scheduling.md#scheduling) lives here and nowhere else. A review never counts as earlier than the one before it, even after a flight west |
| `Schedule` | Whether a graded card is learning or in review, when it is due, and the days of its first and last grade. A new card has none. FSRS's separate state for relearning counts as learning |
| `DeckSummary` | The three numbers, the cards studied today, and when the next cards come |
| `Problem` | One reason why cards are not shown or heard in full, with its files and decks |
| `Sibling` | Makes the [sibling key](phase-1/milestone-10-scheduling-architecture.md#siblings) of a card |
| `StudyQueue` | Chooses the next card of one deck, and counts what is left |
| `CardRenderer` | Fills a template and adds the [page defaults](ux-design.md#how-cards-look) for light or dark mode and text size. Returns the HTML, the sounds in order, and a list of anything unsupported. [Details](phase-1/milestone-09-showing-cards-architecture.md#the-renderer) |
| `Settings` | The current settings, taken from the log |
| `CardWord` | Extracts plain text from the chosen field of a note |
| `PromptTemplate` | Fills the word and selected text into an [AI prompt](research/ai-prompts.md) |

**Queue rules**

The user picks one deck at a time. Its cards come in this order:

1. Learning cards that are due now.
2. Review cards due today or earlier, most overdue first.
3. New cards, until the daily limit is reached. The user chooses whether it counts for each deck or for all decks together. It includes new cards from the other device, once synced. Two devices used offline on the same day can each reach it.
4. If nothing else is left, learning cards due within the next 20 minutes, as Anki does. Otherwise study would end with cards still waiting.

New cards come in deck order.

In steps 2 and 3, skip a card if a **sibling** in any deck was already studied today. Siblings are cards of the same note, or the same word in the opposite direction. Every import or rename works out the [sibling keys](phase-1/milestone-10-scheduling-architecture.md#siblings) again, so the queue needs no knowledge of deck names. In the owner's decks, removing the direction from the deck name and matching `Headword`, the first field, pairs all 852 words.

**Today includes grades dated tomorrow,** for the limit and for siblings. That happens after a flight west. [Details](phase-1/milestone-10-scheduling-architecture.md#the-queue)

**Counts use the same rules**, so the [three numbers](ux-design.md#the-numbers) always match the cards that follow. The totals for all decks count a pair of siblings once, and a daily limit for all decks once, so they can be lower than the sum of the decks. Tomorrow's counts include cards skipped today because of a sibling.

## Application

| Use case | What it does |
|---|---|
| `ImportDeck` | Checks one or more files and returns one preview, then saves them once the user confirms |
| `RemoveDeck` | Deletes the files of one or more decks on every device, all in one transaction. Their reviews stay in the log. Asks again if more decks have joined since the question |
| `StudySession` | For one deck: gives the next card, the three numbers, tomorrow's counts and the next due date. Says when the deck is done, or was renamed or deleted on another device. Records a grade, which is final |
| `FindProblems` | Looks through all decks for missing media, clips that cannot be played and unsupported features. [Details](phase-1/milestone-11-studying-architecture.md#problems) |
| `SyncWithFolder` | Exchanges entries and packages with the iCloud Drive folder |
| `ChangeSetting` | Records a new daily limit, what it counts, a choice for other apps' sound or word field. The reminder time is not one of these: each device keeps its own |
| `BrowseLibrary` | Lists decks with their three numbers, the totals for all decks, the first study day with cards, the details of a deck, the files that are not ready, and the note types used by cards. Sorts decks by the numbers in the name, then by the name, because sorting as text would put `unit-31` before `unit11` |

All changes go through one shared type, `Journal`. In a single database transaction it saves the entries, updates the tables they affect, and recalculates the affected cards. Grading, import and sync therefore cannot disagree about what an entry means. It is an actor, and no change contains an `await`, so changes run one at a time.

| Port | Offers | Implemented with |
|---|---|---|
| `PackageLibrary` | Keeps package files; reads their cards and media | `PackageFolder`, `PackageReader` and `MediaReader`, with ZIPFoundation, zstd and GRDB |
| `Store` | Reads, and transactions that save entries and calculated tables | GRDB |
| `Scheduler` | Turns a card's reviews into a `Schedule` | swift-fsrs |
| `SyncFolder` | Lists, reads, writes and deletes files in the picked folder | Foundation, with the [file coordination Apple requires](https://developer.apple.com/documentation/uikit/providing-access-to-directories) for picked folders |

## App

- **View models** are `@Observable`, run on the main actor, and call use cases. Views hold no study logic.
- **Audio** plays through `AVAudioPlayer` from memory, one clip after another. Showing the answer, grading, opening the side menu or leaving the card stops it. It starts by itself unless the deck turns autoplay off. The `playback` category makes it play on silent.
- **Other apps' sound** follows the [user's choice](ux-design.md#sound). [StudyModel](phase-1/milestone-16-sound-architecture.md#when-the-choice-takes-effect) reads it on entry and keeps it through clip changes. The app activates its audio session at Study Now, not at the first clip. When the deck is done, or the user leaves the Study screen or the app, it stops its own clip, then deactivates the session with `notifyOthersOnDeactivation`, so that other apps can continue. Each choice is a set of session options:

  | Choice | Options |
  |---|---|
  | Pause everything | None. This interrupts every session that does not mix with others |
  | Lower music, pause talk | [`duckOthers`](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/duckothers) and [`interruptSpokenAudioAndMixWithOthers`](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/interruptspokenaudioandmixwithothers) |
  | Lower everything | `duckOthers` |
  | Leave alone | [`mixWithOthers`](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/mixwithothers) |

- **Cards** are shown in SwiftUI's `WebPage`. Images load through a private `deck://` address, answered by `PackageLibrary`.
- **The open card outlives the Study screen.** The app holds it, not the view, so the user can visit Today or Settings and come back to the same side. It is not saved: if iOS closes the app, it opens on Home.
- **Play buttons inside a card** are ordinary links such as `play:2`. The app catches the tap, so the card needs no script.
- **Ask AI** reads bundled prompt templates and opens a fixed ChatGPT link with the filled prompt. Longer prompts go to the clipboard. Settings shares the choice of word field for each note type through the log. See the [Ask AI design](phase-1/milestone-15-ask-ai-architecture.md).
- **Appearance** is kept in `UserDefaults`, because each device has its own. The log holds only what devices share.
- **The end of the weekly install** is read from the signing profile in the app. [Problems and About](phase-1/milestone-17-install-expiry-architecture.md) show it.
- **Reminders and the 7-day expiry warning** are local notifications. iOS runs no code when one appears, so the app cannot check for cards at that moment. Each time the user leaves it or changes the reminder, the app [plans everything again](phase-1/milestone-18-notifications-architecture.md): one reminder a day from the first day with cards until the expiry date, and the warning 48 hours before it. The switch and time are in `UserDefaults`.
- **Two layouts.** A wide window shows Home and Study in a `NavigationSplitView`. Everything else, and every narrow window, uses a `NavigationStack`. The state is the same for both, and the open card's `WebPage` [moves between them](phase-1/milestone-13-ipad-layout-architecture.md#the-page-moves).
- **One window on iPad.** Two windows could show the same card twice.

These have no ports, because no inner layer needs them.

## Main flows

**Import**

1. `PackageLibrary` makes a temporary copy of each file, names it by its SHA-256 hash and reads it. The copy is deleted when its `PackageReader` is released, so cancelling needs no extra step.
2. The user sees one preview for all files: the decks, card count, unsupported features, files already imported, and progress from Anki that will be ignored. If a new deck shares most of its notes with an existing one, the app asks whether it is the same deck renamed.
3. On confirmation, `Journal` records an import entry for each file and saves the cards. Before that, nothing has changed.
4. If the new files replace every note of an older file, `Journal` finds that out and records in the same transaction that the older file is [replaced by them](architecture/data-and-sync.md#removing-files).

**Study**

1. The user picks a deck and taps Study Now. `StudySession` picks its next card and `CardRenderer` prepares it.
2. The app shows the HTML and plays the sounds.
3. The user grades. `Journal` adds a review entry and recalculates that card from its full history.

Grading and sync use the same recalculation. There is no second, faster path that could give another answer.

FSRS runs with [these settings](research/cards-and-scheduling.md#settings). Changing any of them, or the FSRS library, can change every due date. Both devices then need the same app version to agree, so the project names one exact version of `swift-fsrs`.

**Sync** runs when the app opens, after imports, deletions and settings changes, when the user leaves the app, and on request. While the app is on screen, it [repeats](architecture/data-and-sync.md#sync-steps). Study also requests sync on completion, when going Home, when closing or changing decks, and when tapping Study Now. The app checks the saved review IDs against the current folder’s publication markers off the main actor. The app [asks iOS for extra time](https://developer.apple.com/documentation/uikit/extending-your-app-s-background-execution-time) to finish when it leaves the foreground. The steps are in [Data and sync](architecture/data-and-sync.md#sync-steps).

## Untrusted decks

A deck is a file from a stranger. These limits apply to every card:

| Risk | Protection |
|---|---|
| Card runs code | JavaScript is off for cards. `hint:` uses the HTML `<details>` element |
| Card contacts the internet | A content policy at the top of every page allows only `deck:` and `data:` addresses. A WebKit content rule also blocks every web address, because the policy alone still lets a card open a connection |
| Card opens a page | The app decides on every page load, not only on taps, and cancels automatic redirects. Web links open in Safari, only when tapped |
| Card stores data | The web view keeps nothing |
| Huge or malformed file | [Size limits](phase-1/milestone-06-reading-deck-files-overview.md#decided-by-the-owner) on the database, each media file, the media list and the number of files, checked while unpacking |
| Harmful file names | Names are only looked up inside the package, never used as a path |
| Harmful database | Opened read-only from a temporary copy. Only known tables are read, after a damage check, and never views or calculated columns |

## When something fails

Studying continues whenever the card itself can be shown.

| Failure | Result |
|---|---|
| Damaged or unknown package, even with one broken card | Import is refused with a reason. Nothing is saved |
| Missing media, unsupported feature | The card is shown, with a note about what is missing |
| Sync folder unavailable | Studying continues on local data. The app asks for the folder again |
| File not downloaded from iCloud yet | Shown as waiting, never as deleted |
| Sync fails for another reason | The Sync screen says so. The next sync tries again |
| Database write fails | The grade is not accepted and the card stays on screen |

## Concurrency

Swift 6 language mode. Domain types are `Sendable` values. Screens run on the main actor. Files, database and sync work run off it. Reading media is an actor, because an open ZIP archive cannot be shared between threads. Only one sync runs at a time, which `SyncModel` ensures. A request that arrives while it is running makes it run once more afterwards, so new reviews are not left behind.

## Testing

Domain, Application and Infrastructure tests run on a Mac with `make test-kit`, without a simulator. [AGENTS.md](../AGENTS.md) says which tests to run when.

| Layer | How |
|---|---|
| Domain | Plain input and output: templates, day boundary, travel across time zones, queue rules |
| Application | Real use cases, with an in-memory database and temporary folders instead of mocks. These tests may import Infrastructure |
| Infrastructure | Small sample packages of all three versions, made with Anki's own library. Never the owner's decks, which come from a book |
| App | View models and links, in the simulator |

Two tests guard the central promises:

- **Any order, same result.** Apply the same entries, including renames and removals, shuffled and repeated. Every card and schedule must match.
- **Two devices agree.** Two app instances share one temporary folder, study offline, sync, and show the same due cards.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| One package with three layers | Folders in one app target, where nothing enforces the rules; or a package per feature, which is too much for this app; or two layers without ports | Types used across layers must be `public`, and each port has only one real implementation. The owner confirmed three layers on 2026-12-25 |
| A log, with everything else calculated | Saving each card's due date and merging it, which can lose reviews | The log format must stay readable forever |
| Settings in the same log | A settings file per device | None found; one format and one merge rule fewer |
| Packages stay zipped; media is read when needed | Unpacking every file | About 254 MB on each device for the owner's decks instead of 120 MB, because both directions repeat clips. The iCloud folder holds the same again |
| Replaced deck files are deleted | Keeping every file, which adds about 254 MB for each full re-export | One more kind of log entry |
| JavaScript off | Running card scripts in a sandbox | Decks that need scripts look incomplete. MathJax would need this to change |
| FSRS-6 | [FSRS-7](research/cards-and-scheduling.md#why-not-fsrs-7), released in November 2026 | Weaker predictions for reviews on the same day. The owner confirmed it on 2026-12-26; FSRS-7 comes later |
| FSRS "fuzz" (small random interval changes) off | Spreading reviews out | Cards learned together stay together. Both devices always agree |
| Four libraries: GRDB, ZIPFoundation, zstd, swift-fsrs | Writing these ourselves | Four dependencies to update. All are [MIT or BSD](research/publishing.md#licenses) |

## Checked

Run on a Mac on 2026-12-25 with throwaway code, against the owner's 20 decks where decks are involved.

| Check | Result |
|---|---|
| Open a package and index its files | 4 ms at most |
| Read one clip from the ZIP into memory | 0.2 ms at most; all 500 sampled clips were ready to play |
| Recalculate a card with 100 reviews | 4 ms, unoptimized build |
| Page with remote image, style sheet, import, CSS background and script | Without protection, 5 requests sent. With it, none, and the script did not run |
| `deck://` image and `play:` link with JavaScript off | Both work |
| Card with an automatic redirect (`<meta http-equiv="refresh">`) | The content policy alone let it load a web page without a tap. Deciding on every page load stopped it |
| Card with `<link rel="preconnect">` | The content policy alone let it open a connection. The content rule stopped it |
| Reviews in Seoul, then Los Angeles 3 hours later | Local time went back a day and stability came out 7% too low. Never counting backwards fixed it |
| Domain importing a library it did not declare | Build fails |
| Application importing Infrastructure, checked on 2026-12-26 | Build fails, both from scratch and after an earlier good build |

The redirect and connection checks used `WKWebView`. They were [repeated with SwiftUI's `WebPage`](phase-1/milestone-09-showing-cards-architecture.md#checked) in P1-M9, and automated tests now cover them.

These tests ran on a Mac. Folder access, automatic audio and the AI links were [tested on an iPhone](research/research-items.md#still-open) separately.

## Left out

Undo, statistics, card editing, pausing decks, a button that studies all decks together, saved FSRS tuning, and importing progress from Anki. A new kind of change is a new kind of log entry.
