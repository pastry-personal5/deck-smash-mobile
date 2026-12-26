# P1-M14 architecture: Managing decks

Status: Active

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
| `DeckGroups` | Domain, new | A pure function: [which decks and files go together](#which-decks-go-together) |
| `LogState` | Domain | Also gives a deck's new name if it was renamed since an earlier state, and the replacements that a removed file still waits for |
| `ImportPreview` | Domain | New effect for a deck that is not here, if at least one of its cards in the file has a grade |
| `CardLook` | Domain | Also holds the scale of answers, 85% at first |
| `RemoveDeck` | Application, new | Finds the group for some decks or for one file, which may have no known decks. Then has `Journal` delete it |
| `Journal` | Application | One new method: checks that the group has not grown, then records its `remove` entries |
| `ChangeSetting` | Application, new | Records one setting, unless the value is already in force. Also reads the present settings |
| `BrowseLibrary` | Application | Also gives today's total, the details of a deck, the groups for the selection, and the files that are not ready |
| `StudySession` | Application | Says whether its deck is here, renamed or deleted |
| `SyncStatus` | Application | Also says which files are damaged in the sync folder and which do not fit, by hash |
| `StoreTables` | Application | Two new reads: the decks in each file, under their present names, and all cards that have grades |
| `ManageDecksView`, `DeckDetailsView`, `TodayView` | App, `Library/`, new | The screens, and one model for the selection |
| `NewCardsView`, `AppearanceView` | App, `Settings/`, new | The two settings |
| `AppModel`, `SideMenu` | App | Two new screens. Closes the card and Ready of a deleted deck. Loads the open screen again after a sync |
| `RootView` | App | Applies Appearance, and shows the alert for a setting that was not saved. The New Cards screen can be gone by then |

## Which decks go together

`DeckGroups` starts with the selected decks, or with one file. It repeats these steps until nothing is added:

1. Every file that holds one of the decks, and every deck in those files. All files that are shown count, also replaced ones that are still waiting.
2. For a replaced file, every replacement it still waits for, also through a chain of replacements.
3. For a replacement, every replaced file that still waits for it.

**Without step 3, a deck would disappear without a warning.** A replaced file is shown only while it waits. Once its replacement is removed, it waits for nothing and goes too. Deleting `unit11.apkg` from Files not ready would then take a deck that the question never mentioned.

## Deleting

1. The screen shows the group and asks.
2. `Journal` finds the group again and compares it with the one that the user saw. If it has grown, nothing is deleted, and the question is asked again with the new group. If something in it is already gone, the rest is deleted.
3. Otherwise it records a `remove` entry without `replacedBy` for each file, in one transaction. It then makes the decks again and deletes the files from this device.
4. `AppModel` closes the card or Ready of a deleted deck before it loads the decks again. Otherwise the deleted screen would appear on the device that deleted the deck.
5. The app asks for a sync at once, as after an import. It deletes the files from the sync folder.

**Step 2 belongs in `Journal`,** because a sync may have changed the decks while the question was open. `Journal` is an actor and no change in it contains an `await`, so nothing can come between the check and the entries. A check in `RemoveDeck` would leave a gap.

**A replaced file that waits for its replacement** is still shown, although the log has removed it. Deleting such a deck also removes the replacements it waits for. Otherwise the deck would come back when the new file arrives. The owner decided this on 2026-12-26. The replacement may hold other decks that nobody has seen on this device. They go too, and importing the file again brings them back.

**Known limit: a file that is waiting without replacing anything** can hold a deleted deck too. Nobody knows until it arrives, and the deck then comes back. The user can delete it again, or delete the file from Files not ready before.

## Renamed or deleted

`StudySession` keeps the renames from its first read. Later it looks at those that are new since then:

| New renames | Decks | Result |
|---|---|---|
| Lead from this deck to another name | That name is here | Renamed: goes Home |
| Lead from this deck to another name | That name is not here | Deleted |
| None for this deck | Its name is here | Goes on |
| None for this deck | Its name is not here | Deleted |

**Renames are looked at first, not only when the name is gone.** After `11→12` with `12→13`, there is still a deck 12, but it is another one. Study would go on in the wrong deck. `hasDeck` had this mistake before. The check therefore comes before the next card is chosen, not only when none is left.

Comparing times instead would fail: a rename made on the iPad an hour ago can arrive in the middle of a session that began ten minutes ago. Only a rename made before this deck took over its name is left out, because it is about the deck that had the name earlier.

**A deck that is gone before the first read** goes Home, because nobody knows what happened to it.

**The deleted screen counts as no open card,** like the done screen. The Study item disappears, a hidden list comes back, and visiting another screen closes it. If the done screen is already open, it stays. `AppModel.loadDecks` asks the session before it closes Ready.

## Today

`StudyQueue` gets the cards of all decks at once, in the order of Home. It already counts each pair of directions and the daily limit once, so no new counting rule is needed.

## Files not ready

A file in use is not ready if it or its cards are not on this device. "In use" comes from `LogState.inUse`, because the `package` table also holds replaced files that still wait. Those are not listed.

| Reason | When |
|---|---|
| Damaged | The last sync could read the file in the sync folder, but refused it or found that its content does not match its name |
| Not enough space | The last sync could not save it here |
| Missing on this iPhone | There is no sync folder, or sync has stopped |
| Waiting for iCloud | Everything else |

**A truncated file is refused before its hash is compared,** because `PackageReader` unpacks it first. So every `DeckFileError` except `notEnoughSpace` counts as damaged. Any other error, such as a failed read, only means that sync did not finish.

The first two reasons are not saved. After a restart, such a file counts as waiting until the first sync.

## Appearance

Two values in `UserDefaults`, read with `@AppStorage`. The text size is a whole number of percent, so that steps of 5 stay exact, and it changes answers only. `RootView` gets `preferredColorScheme`, which was [tried in the simulator](../ux-design.md#settings). `StudyView` already makes the page again when its `CardLook` changes, without repeating the sound.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Appearance stays on the device | Two new setting keys in the log | Set twice for two devices. Sharing it later is possible; taking a key out of a permanent format is not |
| Deleting also removes a waiting replacement | Letting the deck come back | Decks in that file that were never seen here go too |
| Damaged files are remembered only until the app closes | A new column | Shown as waiting for a moment after a restart |
| A damaged file in the sync folder is not replaced | Comparing every file in the folder with its hash again | Each device has to import it, or the user deletes it once and imports it again |
