# P1-M12 architecture: Sync

Status: Done

The parts that exchange log entries and deck files with the sync folder. It adds detail to [Data and sync](../architecture/data-and-sync.md), whose rules apply. The goal is in the [overview](milestone-12-sync-overview.md).

## From folder to card

```mermaid
flowchart LR
    Model["SyncModel"] -->|"when to sync"| Sync["SyncWithFolder"]
    Sync <-->|"log files, deck files"| Folder["SyncFolder<br/>PickedFolder"]
    Folder <--> Cloud["iCloud Drive"]
    Sync -->|"new entries, new files"| Journal
    Sync <-->|"install, log files read, published"| Store
    Sync -->|SyncStatus| Model
    Model --> Screens["Home, Settings, Sync"]
```

Entries and deck files go through `Journal`, like every other change. What only sync needs to remember goes straight to the `Store`, because it changes no deck, card or setting.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `SyncFolder` | Application, new | The last of the [four ports](../software-architecture.md#application). Lists the files, asks for missing ones, and reads, writes, adds and deletes one file |
| `SyncWithFolder` | Application, new | Runs the [sync steps](../architecture/data-and-sync.md#sync-steps) and returns a `SyncStatus`. Also sets and changes the folder |
| `SyncStatus` | Application, new | Not set up, stopped, or set up. Also whether the last sync failed, its time, and the number of files waiting, files without space and lines that cannot be read |
| `PickedFolder` | Infrastructure, `Folder/`, new | Implements `SyncFolder` with a bookmark and file coordination |
| `Journal` | Application | `merge` also marks its entries as published and saves which log files were read, in one transaction |
| `StoreTables` | Application | Reads and saves the install, the log files read and what is published. Says whether an entry needs a newer app |
| `PackageLibrary` | Application | Also gives the address of a kept file, so that it can be copied out |
| `LogState` | Domain | Also says which packages are removed and no longer needed |
| `StudySession` | Application | Also says when its deck is gone |
| `SyncModel` | App, `Settings/`, new | Starts sync at the right moments, never two at once, repeats it while the app is on screen, and holds the status for the screens |
| `SettingsView`, `SyncView` | App, `Settings/`, new | The two screens, the explaining sheet and the folder picker |
| `HomeView`, `SideMenu`, `Words` | App | The notices, "Waiting for your decks", the gear, and the texts |

## Database

**The log gets its first migration since P1-M7.** A new one is registered. The old one is never edited.

| Table | Change | Rebuildable |
|---|---|---|
| `log` | New column `published`, 0 for every existing entry, and an index of the unpublished ones | No |
| `install` | New, one row: install ID, device ID, bookmark, folder name, whether the whole folder was read since it was picked, and the last sync | No |
| `log_file` | New: path, size, date, and the number of lines that cannot be read | Yes |

- **`DatabaseTables.version` becomes 3,** so the app rebuilds the other tables once.
- **`reset` must spare `install`.** It now deletes every table except the log. Without this change, the next app update would forget the folder and the install ID.
- **`add` must name its columns.** It now relies on the log having exactly four.

## Install ID

`DeckSmashApp` reads `identifierForVendor` and passes it to `Services.open`. A new install ID is made only if there is none, or if the saved and the present device ID are both known and differ. iOS can return none before the first unlock after a restart, which must not count as a new device.

## The folder

- **One `PickedFolder` for each sync.** It opens the bookmark and starts access, and stops access when it is released. A stale bookmark is replaced at once.
- **Access is lost** if the bookmark cannot be opened, access is refused, the folder cannot be listed, or the folder is in the trash. Each sync tries again, so the notice also goes away by itself.
- **Only folders whose name starts with `log` or `packages` are searched.** If the user picks all of iCloud Drive, nothing else is listed or downloaded. Names such as `log 2` count too, because iCloud may make a second folder when two devices create one at the same moment.
- **This install's own log files are found the same way**, by install ID and month. A file that iCloud moved to `log 2` is therefore continued there.
- **A deck file counts only if its name is exactly a hash and `.apkg`.**

## Files that are waiting

A file is here only if iOS calls it current, or says nothing because the folder is not in iCloud. For any other file, `PickedFolder` asks for the download and reports it as waiting. A coordinated read of such a file would block until it arrives, perhaps forever without a network.

A hidden placeholder such as `.2026-12.jsonl.icloud`, which older systems show for a file that is not downloaded, counts as that file, waiting. Whether iOS 27 still uses them was not tested. If one looked absent, this install would write its log file anew, without the earlier entries.

The number of waiting files is: log files that are not here, plus packages in use whose file is not on this device. The second part also counts files that the folder does not list yet.

## One sync

The numbers are those of the [sync steps](../architecture/data-and-sync.md#sync-steps).

- **Reading (3):** all changed log files are merged at once, because each merge with an import makes all decks again. Size and date are taken inside the coordinated read, so a later change is noticed.
- **Writing (4):** reads the month's file, adds the unpublished lines, and replaces the file in one step. The entries are marked as published afterwards. If the app stops in between, the next sync finds them in the file and marks them.
- **Copying in (5):** `PackageLibrary.open` checks the file as an import does. A hash that differs from the name counts as damaged and is never kept. One bad file does not stop the others, but the sync then counts as not finished.
- **Deleting (7):** only after every log file was read and every deck file was copied out. A replaced file also stays until the file of its replacement is on this device, not only its cards. A file without any import entry stays, because its entry may still be on its way.
- **While sync is running,** another request sets a mark, and sync runs once more at the end. `SyncModel` does this. `SyncWithFolder` is a plain value, because an actor would not ensure it: other calls can enter at each `await`.
- **Cancelling** is checked between files, and also ends a coordinated listing, read or write that is waiting.

**After the user picks a folder**, one transaction saves the bookmark, marks all entries as unpublished, empties `log_file` and notes that the folder was not read yet. Step 4 waits until one sync has read every log file.

## The app

- **`SyncModel` syncs** when the app opens or comes back, when a deck is done or its card is closed, after an import, when the user leaves the app, on Sync Now, and after a folder is picked. While the app is on screen, it [repeats every 30 seconds](../architecture/data-and-sync.md#sync-steps).
- **When the user leaves the app,** a background task asks iOS for more time. When that time ends, the sync is cancelled, because iOS would otherwise close the app.
- **After a sync that changed something,** Home loads its decks again and Ready its numbers. Study notices nothing until its next card.
- **If the open deck is gone**, `StudySession` says so instead of giving a summary, and the app goes Home. The done screen would wrongly say that the deck is done.
- **"Update Deck Smash"** depends on the log, not on the last sync. It must not count its own older entries as unknown.

## When something fails

| Failure | Result |
|---|---|
| Access lost | "Sync has stopped" on Home and on the Sync screen. Studying continues |
| A log file cannot be read | It is not marked as read, and the next sync tries again |
| Broken line | Skipped and counted. If it is in this install's own file, it is kept there as it is |
| No space for a deck file | Counted. The other files continue |
| Any other failure in the folder | The sync ends, says that it did not finish, and is tried again at the next moment |
| The local database cannot be read or written | The same: the sync did not finish. The full screen for [startup problems](../ux/messages.md#startup) stays for the start of the app, so that a failed sync never closes a card |

## Known limit

Confirmed [below](#checked). Say unit 11 is renamed to 12 and unit 12 to 13 on the iPad. If the iPhone has not heard of it and grades a card of the old unit 12 later, the log reads that grade as the new unit 12. The card, now in unit 13, does not get the grade. Both devices still agree, and nothing else is affected.

It needs a chain of renames on one device and study of the same decks on the other before it syncs. A simple rename, such as A to B, is not affected. A fix needs a new field in the permanent log format, which this plan does not propose.

## Checked

Run on 2026-12-26 on a Mac with throwaway code.

| Check | Result |
|---|---|
| Download status of a file outside iCloud | None, so such files count as here. Tests can use a plain temporary folder |
| Bookmark after the folder was renamed | Opens at the new place, and is stale |
| Bookmark after the folder was put in the trash | **Opens inside the trash**, and is stale. The app must check for this |
| Bookmark after the folder was deleted | Fails |
| Coordinated write that replaces the file in one step | Works, and leaves no other file in the folder |
| Grade of an old name after a simple rename | Goes to the right deck |
| Grade of an old name after a chain of renames | Goes to the wrong deck: see [Known limit](#known-limit) |

Not checked: the same on an iPhone. [P1-M5](../research/icloud-sync.md#tested-on-an-iphone) covered only access, reading, writing and downloads there.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Sync writes its own notes straight to the `Store` | Sending them through `Journal` | Two parts write to the database, but never to the same tables, except for `published` |
| Merge all changed log files at once | One file at a time | All new lines are in memory together: about 15 MB for a year on the first sync |
| Repeat every 30 seconds while the app is on screen | Being told by iOS with `NSMetadataQuery` or a file presenter | A file or a change can wait up to 30 seconds longer |
| A small stand-in for `SyncFolder` in tests that need waiting files | Only real folders | One test double, because a Mac folder cannot imitate a missing download |
