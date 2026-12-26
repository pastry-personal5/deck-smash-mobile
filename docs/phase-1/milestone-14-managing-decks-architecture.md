# P1-M14 architecture: Managing decks

Status: Draft

The parts that delete decks, change settings and count all decks together. It adds detail to the [software architecture](../software-architecture.md) and to [Data and sync](../architecture/data-and-sync.md), whose rules apply. The goal is in the [overview](milestone-14-managing-decks-overview.md).

## From tap to log

```mermaid
flowchart LR
    Manage["Manage Decks,<br/>Deck Details"] --> Remove["RemoveDeck"]
    Settings["New Cards"] --> Change["ChangeSetting"]
    Remove -->|remove entries| Journal
    Change -->|setting entry| Journal
    Browse["BrowseLibrary"] --> Manage
    Browse --> Today
    Appearance -->|this device only| Defaults["UserDefaults"]
```

**The log format and the tables stay as they are.** `remove` and `newCardsPerDay` exist since P1-M7, and the present deck names of each file are already saved in `package_deck`. There is no migration, and the version of the tables does not change.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `DeckGroups` | Domain, new | A pure function: which decks and files go together, directly or through another deck |
| `LogState` | Domain | Also says whether a deck was renamed since an earlier state, and which replacements a removed file still waits for |
| `ImportPreview` | Domain | New effect for a deck that is not here but has grades |
| `CardLook` | Domain | Also holds the scale of answers, now a fixed 85% in `CardHTML` |
| `RemoveDeck` | Application, new | Finds the group, then records one `remove` entry for each file in a single call |
| `ChangeSetting` | Application, new | Records one setting, unless the value is already in force. Also reads the present settings |
| `BrowseLibrary` | Application | Also gives today's total, the details of a deck, and the files that are not ready |
| `StudySession` | Application | Says whether its deck is here, renamed or deleted |
| `SyncStatus` | Application | Also names the files that are damaged in the sync folder |
| `StoreTables` | Application | Two new reads: the decks in each file, and the decks that have grades |
| `ManageDecksView`, `DeckDetailsView`, `TodayView` | App, `Library/`, new | The screens, and one model for the selection |
| `NewCardsView`, `AppearanceView` | App, `Settings/`, new | The two settings |
| `AppModel`, `SideMenu` | App | Two new screens. Closes the card and Ready of a deleted deck |

## Deleting

1. `DeckGroups` starts with the selected decks, adds every file that holds one of them, then every deck of those files, until nothing is added.
2. `RemoveDeck` records a `remove` entry without `replacedBy` for each file, in one call of `Journal.record`. That is one transaction.
3. `Journal` makes the decks again and deletes the files from this device. The next sync deletes them from the sync folder.

Step 1 runs again when the user confirms, inside the same use case. A sync may have changed the decks while the question was open. If the group has grown, nothing is deleted and the question is asked again with the new decks.

**A replaced file that waits for its replacement** is still shown, although the log has removed it. Deleting such a deck also removes the replacements it waits for. Otherwise the deck would come back when the new file arrives. The owner decided this on 2026-12-26. The replacement may hold other decks that nobody has seen on this device. They go too, and importing the file again brings them back.

## Renamed or deleted

`StudySession` keeps the `LogState` it started with. If its deck is gone, it looks at the renames that are new since then. If one of them concerns the deck, it was renamed. Otherwise it was deleted.

Comparing times instead would fail: a rename made on the iPad an hour ago can arrive in the middle of a session that began ten minutes ago.

## Today

`StudyQueue` gets the cards of all decks at once, in the order of Home. It already counts each pair of directions and the daily limit once, so no new counting rule is needed.

## Files not ready

A file in use is not ready if it or its cards are not on this device. It is called damaged if the last sync found that its content does not match its name. This is not saved. After a restart, the file counts as waiting until the first sync.

## Appearance

Two values in `UserDefaults`, read with `@AppStorage`. `RootView` gets `preferredColorScheme`, which was [tried in the simulator](../ux-design.md#settings). `StudyView` already makes the page again when its `CardLook` changes, without repeating the sound.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Appearance stays on the device | Two new setting keys in the log | Set twice for two devices. Sharing it later is possible; taking a key out of a permanent format is not |
| Deleting also removes a waiting replacement | Letting the deck come back | Decks in that file that were never seen here go too |
| Damaged files are remembered only until the app closes | A new column | Shown as waiting for a moment after a restart |
