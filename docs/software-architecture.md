# Software architecture

Status: In review

How Deck Smash is built: its layers, the rules between them, and where each job lives. Written 2026-12-25. Product decisions come from the [research](research/research-items.md#decided-by-the-owner). Stored data and sync have their own page: [Data and sync](architecture/data-and-sync.md).

## Overview

- **Three layers in one Swift package, plus the app.** Study rules sit in the middle and know nothing about SwiftUI, SQLite or iCloud.
- **One log is the source of truth.** Reviews, undos, imports and setting changes are entries that are only ever added. Schedules and card tables are calculated from the log and the imported packages, so they can be thrown away and rebuilt.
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

```text
App/                         iPhone and iPad app
  DeckSmashApp.swift         startup: creates everything and connects it
  Library/ Study/ Settings/  one folder per area: views and view models
  Device/                    audio, card web view, reminders, expiry warning
Packages/DeckSmashKit/
  Sources/
    Domain/
    Application/
    Infrastructure/
      Packages/  Database/  Scheduling/  Folder/
  Tests/                     one test target per layer
```

## Domain

| Part | Job |
|---|---|
| `CardID` | Deck name, note `guid` and card number. The same on every device, and different for a [repeated word](research/study-experience.md#repeated-words) in another unit |
| `LogEntry` | One review, undo, import or setting change |
| `Moment`, `StudyDay` | A time with its UTC offset, and the study day it belongs to. A day starts at 04:00 local time. The [fix for UTC days](research/cards-and-scheduling.md#scheduling) lives here and nowhere else |
| `Schedule` | Whether a card is new, learning or in review, and when it is due |
| `StudyQueue` | Chooses the next card |
| `CardRenderer` | Fills a template. Returns the HTML, the sounds in order, and a list of anything unsupported |
| `Settings` | The current settings, taken from the log |
| `PromptTemplate` | Cleans the word and fills it into an [AI prompt](research/ai-prompts.md) |

**Queue rules**

1. Learning cards that are due now.
2. Review cards due today or earlier, most overdue first.
3. New cards, by unit number and then deck order, until the daily limit is reached. The limit counts across all decks and includes new cards studied on the other device.

In steps 2 and 3, skip a card if a **sibling** was already studied today. Siblings are cards of the same note, or the same word in the opposite direction. The import works out a sibling key once, so the queue needs no knowledge of deck names. In the owner's decks, removing the direction from the deck name and matching `Headword` pairs all 852 words.

## Application

| Use case | What it does |
|---|---|
| `ImportDeck` | Checks a file and returns a preview, then saves it once the user confirms |
| `StudySession` | Gives the next card, records a grade, undoes the last one |
| `SyncWithFolder` | Exchanges entries and packages with the iCloud Drive folder |
| `ChangeSetting` | Records a new daily limit, prompt template or word field |
| `BrowseLibrary` | Lists decks with their counts |

All changes go through one shared type, `Journal`. In a single database transaction it saves the entries, updates the tables they affect, and recalculates the affected cards. Grading, undo, import and sync therefore cannot disagree about what an entry means.

| Port | Offers | Implemented with |
|---|---|---|
| `PackageLibrary` | Keeps package files; reads their cards and media | ZIPFoundation, zstd, GRDB |
| `Store` | Reads, and transactions that save entries and calculated tables | GRDB |
| `Scheduler` | Turns a card's reviews into a `Schedule` | swift-fsrs |
| `SyncFolder` | Lists, reads and writes files in the picked folder | Foundation file access |

## App

- **View models** are `@Observable`, run on the main actor, and call use cases. Views hold no study logic.
- **Audio** plays through `AVAudioPlayer` from memory, one clip after another. Grading or leaving a card stops it.
- **Cards** are shown in SwiftUI's `WebPage`. Images load through a private `deck://` address, answered by `PackageLibrary`.
- **Play buttons inside a card** are ordinary links such as `play:2`. The app catches the tap, so the card needs no script.
- **AI prompts:** the app builds the ChatGPT or Claude link and opens it. All link formats sit in one file, because they can change without notice.
- **Reminders and the 7-day expiry warning** are local notifications.

These have no ports, because no inner layer needs them.

## Main flows

**Import**

1. `PackageLibrary` copies the file into the app, names it by its SHA-256 hash and reads it.
2. The user sees the decks, card count and unsupported features. If a new deck shares most of its notes with an existing one, the app asks whether it is the same deck renamed.
3. On confirmation, `Journal` records an import entry and saves the cards. Before that, nothing has changed.

**Study**

1. `StudySession` picks a card and `CardRenderer` prepares it.
2. The app shows the HTML and plays the sounds.
3. The user grades. `Journal` adds a review entry and recalculates that card from its full history.

Grading, undo and sync all use the same recalculation. There is no second, faster path that could give another answer. The intervals on the grade buttons come from the same function, given one imagined extra review.

**Sync** runs when the app opens, after a study session and on request. The steps are in [Data and sync](architecture/data-and-sync.md#sync-steps).

## Untrusted decks

A deck is a file from a stranger. These limits apply to every card:

| Risk | Protection |
|---|---|
| Card runs code | JavaScript is off for cards. `hint:` uses the HTML `<details>` element |
| Card contacts the internet | A content policy at the top of every page allows only `deck:` and `data:` addresses |
| Card opens a page | The app decides on every link. Web links open in Safari, only when tapped |
| Card stores data | The web view keeps nothing |
| Huge or malformed file | Size limits on the database and each media file, checked while unpacking |
| Harmful file names | Names are only looked up inside the package, never used as a path |
| Harmful database | Opened read-only from a temporary copy, and only known tables are read |

## When something fails

Studying continues whenever the card itself can be shown.

| Failure | Result |
|---|---|
| Damaged or unknown package | Import is refused with a reason. Nothing is saved |
| Missing media, unsupported feature | The card is shown, with a note about what is missing |
| Sync folder unavailable | Studying continues on local data. The app asks for the folder again |
| File not downloaded from iCloud yet | Shown as waiting, never as deleted |
| Database write fails | The grade is not accepted and the card stays on screen |

## Concurrency

Swift 6 language mode. Domain types are `Sendable` values. Screens run on the main actor. Files, database and sync work run off it. Package reading is an actor, because an open ZIP archive cannot be shared between threads. Sync is an actor that ignores a request while one is running.

## Testing

Domain, Application and Infrastructure tests run on a Mac with `swift test`, without a simulator.

| Layer | How |
|---|---|
| Domain | Plain input and output: templates, day boundary, queue rules |
| Application | Real use cases, with an in-memory database and temporary folders instead of mocks. These tests may import Infrastructure |
| Infrastructure | Small sample packages of all three versions, made with Anki's own library. Never the owner's decks, which come from a book |
| App | View models and links, in the simulator |

Two tests guard the central promises:

- **Any order, same result.** Apply the same entries shuffled and repeated; every schedule must match.
- **Two devices agree.** Two app instances share one temporary folder, study offline, sync, and show the same due cards.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| One package with three layers | Folders in one app target, where nothing enforces the rules; or a package per feature, which is too much for this app | Types used across layers must be `public` |
| A log, with everything else calculated | Saving each card's due date and merging it, which can lose reviews | The log format must stay readable forever |
| Settings in the same log | A settings file per device, as [first proposed](research/icloud-sync.md#how-it-works) | None found; one format and one merge rule fewer |
| Packages stay zipped; media is read when needed | Unpacking every file | About 254 MB on each device for the owner's decks instead of 120 MB, because both directions repeat clips. The iCloud folder holds the same again |
| JavaScript off | Running card scripts in a sandbox | Decks that need scripts look incomplete. MathJax would need this to change |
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
| Domain importing a library it did not declare | Build fails |

Nothing here has run on an iPhone. The [open device checks](research/research-items.md#still-open) still apply. If iCloud Drive access fails with a free account, only the `SyncFolder` implementation changes.

## Left out

Statistics, card editing, deck deletion, saved FSRS tuning, and importing progress from Anki. A new kind of change is a new kind of log entry.
