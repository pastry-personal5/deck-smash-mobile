# Data and sync

Status: Done

What Deck Smash stores, where, and how two devices reach the same result. Part of the [software architecture](../software-architecture.md). Based on the [iCloud research](../research/icloud-sync.md). Written 2026-12-25.

## What is stored

| Data | Where | Can it be rebuilt? |
|---|---|---|
| **Log entries** | Local database, and the sync folder | No. This is the user's progress |
| **Packages** (`.apkg`, `.colpkg`) | App storage, and the sync folder | No, but the user can import them again |
| Notes, cards, schedules, current settings | Local database | Yes, from the two above |

When an app update changes a rebuildable table, the app deletes and rebuilds it. Only the log table ever needs a careful migration.

The local database is part of the iPhone's own backup. Packages are marked as excluded, because of their size. After a backup is restored, the cards are therefore still there, but their files count as waiting until they are imported or synced again. If an app update also rebuilds the tables, cards without a file disappear until then. Reviews are never lost. Until a sync folder is picked, that backup is the only other copy of the user's progress, and the app says so.

## Sync folder

```text
<folder the user picked>/
  packages/<sha256>.apkg
  log/<install id>/2026-12.jsonl
```

- **An install writes log files only inside its own folder.** iCloud therefore has no conflicting edits to resolve.
- **Package files never change.** The name is the hash of the content, so two devices importing the same file create the same file.
- **One log file per month**, by the UTC month of the entry. Earlier months are not uploaded again.
- **Log files are never deleted.** A package is deleted only after a [`remove` entry](#removing-files).
- **Files are found by listing**, not by expected path. Only folders whose name starts with `log` or `packages` are searched, so nothing else is touched if the user picks all of iCloud Drive. If iCloud ever makes a second copy, such as `2026-12 2.jsonl`, its entries still count once.

## Log entries

One JSON object per line. Every entry has:

| Field | Meaning |
|---|---|
| `v` | Format version, now 1 |
| `id` | Random UUID. Two entries with the same `id` are the same entry |
| `at` | Time in milliseconds since 1970 |
| `tz` | UTC offset in minutes when it happened |
| `kind` | `review`, `import`, `remove` or `setting` |

```json
{"v":1,"id":"…","at":1798186000000,"tz":540,"kind":"review","deck":"v-book-unit11-english-to-korean","guid":"eb02…","ord":0,"rating":3}
{"v":1,"id":"…","at":1798176000000,"tz":540,"kind":"import","package":"<sha256>","file":"unit11.apkg","renamed":{"old deck":"new deck"}}
{"v":1,"id":"…","at":1798176000500,"tz":540,"kind":"remove","package":"<sha256>","replacedBy":["<sha256>"]}
{"v":1,"id":"…","at":1798176001000,"tz":540,"kind":"setting","key":"newCardsPerDay","value":20}
```

A review takes about 200 bytes, so 200 reviews a day make about 15 MB a year.

Times lie between 1970 and the year 9999. `package` and the values in `replacedBy` are always 64 lowercase hexadecimal digits, because they become file names.

**Setting keys:** `newCardsPerDay`, `newCardsLimit`, `otherSound` and `wordField/<note type id>`. A `null` value removes the setting.

- **`newCardsLimit`** says what `newCardsPerDay` counts: `deck` or `all`. Without an entry it is `deck`.
- **`otherSound`** is `pause`, `lowerMusic`, `lower` or `leave`. Without an entry it is `lowerMusic`.
- **`wordField`** holds a field name. A note type without that field uses its first field, because two decks can use the same note type ID for different things.

**Reading rules**

- A line that is not valid JSON is skipped and counted. The file may be half written.
- An entry with an unknown `kind`, an unknown setting key, a value that makes no sense or a newer `v` is kept but not applied, and the app asks for an update. A later app version applies it.

## How entries combine

The result does not depend on the order in which entries arrive.

| Kind | Rule |
|---|---|
| Review | Keep all. A card's schedule is FSRS run over its reviews, sorted by `at`, then `id` |
| Setting | For each key, the latest `at` wins, then the larger `id` |
| Import, same note in the same deck | The note with the newer modification time wins. If equal, the later import wins |
| Import, note missing from the newer package | The note stays |
| Same `guid` in two decks of one file | Two separate notes. If a rename puts the decks together and both are equally new, the higher note ID wins |
| Import, order of cards | By position in the file each note came from, then by the time of that import |
| Import, autoplay | From the latest import in use that has the deck |
| Import with `renamed` | See [Renamed decks](#renamed-decks) |
| Import and `remove` of the same file | The later one wins, then the larger `id`. Importing a removed file brings it back |

- **A review of an unknown card is kept.** Its deck may not have arrived yet.
- **A note keeps the note type and media of the package it came from.** Two decks can then use the same media name or note type ID for different things.
- **Progress inside a package is ignored.** Every card starts as new.
- **A `.colpkg` is imported like an `.apkg`.** It never replaces the library.
- **A wrong clock** on one device can put reviews in the wrong order. Both devices still agree.
- **A new import, removal or setting is never dated before the latest one the device knows.** If its clock is behind, the change is dated 1 millisecond after that one. Otherwise it would do nothing. A rename can also be dated after a review, and a review after a rename: see [Renamed decks](#renamed-decks). All other reviews keep their real time.

## Renamed decks

`renamed` maps old deck names to new ones. Cards and reviews of the old name belong to the new one, also if they arrive later or come from an old file imported later.

- **Renames apply in time order,** so a chain of renames, or renaming back, works. They stay even if the file is removed.
- **All renames of one import apply at once.** `11→12` with `12→13` never turns 11 into 13. If several files are imported together, the entry of the first one holds the renames of all.
- **A name that was given to another deck starts anew.** After `A→B` and later `C→A`, an entry made after the second rename means the new A. One made before it still means B.
- **A grade that would go to the wrong deck gets another time.** If the clock is behind the last rename, a grade in the new deck 12 would be read as the old 12. It is dated just after that rename, and after the card's other reviews.
- **A rename comes after the grades it must move.** If the clock was ahead during study, a grade in the old deck 12 could be dated after `11→12` with `12→13` and be read as the new 12. The import is then dated just after that grade.
- **A grade after a chain of renames can still go to the wrong deck,** if the device that gave it had not heard of the renames. This [known limit](../phase-1/milestone-12-sync-architecture.md#known-limit) is accepted. Both devices still agree.
- **An import must not rename a name that its own file still uses,** unless another deck gets that name in the same import. The log could not tell the two decks apart. The [import preview](../ux-design.md#import) must not offer it.

## Removing files

A `remove` entry takes one package out of use. It is written in two cases:

- **Replaced:** an import replaces every note of an older package. A full re-export does this, unless a word was dropped from the deck. Then the older package stays, because that note still needs it.
- **By hand:** the user deletes one or more decks. This removes every package those decks came from, with one entry each, saved in one transaction. Decks that share a package, directly or through another deck, are deleted together. The app selects or names all of them before the user confirms.

**Reviews are never removed.** If the deck is imported again, its progress returns.

**A replaced package waits for its replacement.** Its `remove` entry lists the new packages in `replacedBy`. A device keeps the old package, and its cards, until the cards of all of these are there. Otherwise a re-exported deck would disappear from the second device until the new file is downloaded. If a new package was itself replaced before it arrived, the device waits for the next one. A removed package whose cards never arrived is not kept, and does not count as waiting.

**A deck deleted by hand disappears at once.** Its entries have no `replacedBy`.

**A deck that waits for its replacement** is deleted together with the replacement, or it would come back when the new file arrives. This includes other decks in that file. Deleting the waiting file itself also deletes the decks that wait for it. [How they are found](../phase-1/milestone-14-managing-decks-architecture.md#which-decks-go-together)

**Known limit:** a waiting file that replaces nothing can hold a deleted deck too. Nobody knows until it arrives, and the deck then comes back.

## Local database

| Table | Main columns | Rebuildable |
|---|---|---|
| `log` | `id`, `time`, `kind`, original line; `published` | **No** |
| `install` | install ID, device ID, saved folder access, folder name, whether the whole folder was read, last sync | No, but replaceable |
| `log_file` | path, size and date when last read, and the number of lines that cannot be read | Yes |
| `package` | hash, file name, latest import, whether the file is on this device | Yes |
| `package_saved`, `package_deck`, `package_card`, `note_type`, `note` | What each package holds, even where another package's note wins | Yes |
| `deck` | name, autoplay on or off | Yes |
| `card` | deck, `guid`, card number, position, the package and note that won, and the [sibling key](../phase-1/milestone-10-scheduling-architecture.md#siblings) | Yes |
| `review` | entry ID, card, time, grade | Yes |
| `schedule` | card; when a learning card is due, or the due day; the days of the first and the last grade. Kept for cards of deleted decks too, which still count for a daily limit that all decks share | Yes |

A rebuild of the tables leaves `install` alone. Settings have no table, because the log holds few of them.

Every import and removal chooses the winning notes again from the `package_…` and `note` tables, with the same code as a rebuild. A renamed deck also saves all reviews again.

A version number says which app made the rebuildable tables. If it differs, they are rebuilt at startup, in one transaction with the new number. The number must also change when the app learns to apply a new kind of entry or setting, and when a schedule or a sibling key comes out differently, for example after an update of the scheduling library. Otherwise saved schedules would stay as the old app made them.

`published` means the entry has been seen in, or written to, a file in the sync folder.

## Sync steps

1. **Open the folder.** If access fails, ask the user to pick it again and stop. A folder in the trash counts as failed, because iOS would still open it there.
2. **List the files.** Ask iOS to download any that are missing, and show them as waiting.
3. **Read log files that changed.** Add unknown entries and recalculate the affected cards. Mark every entry found as published.
4. **Add unpublished entries** to this install's own log files, then mark them as published. The existing lines are kept exactly, and the file is replaced in one step.
5. **Copy in packages** that are in use and missing on this device. Check each against its hash, then save its cards.
6. **Copy out packages** that are in use and missing from the folder.
7. **Delete removed packages** from the folder and this device, unless their replacement is still waiting. Nothing is deleted from the folder while a log file is unread, because it can hold an entry that brings the package back.

Reviews go out before the large packages, because iOS may stop the app soon after the user leaves it.

While the app is open, sync runs again every 30 seconds, so progress from another device appears without a tap. This shows as syncing only if a file is waiting. If a package never arrives, the user can import the file again or remove it.

- **During study too:** new grades go out at the next check. Each time, this month's log file is written again as a whole, and iCloud may upload it again.
- **Not for a file that is damaged or does not fit:** reading it again every 30 seconds would waste the battery. Unless another file is waiting, the next check then comes with the next [sync for another reason](../software-architecture.md#main-flows).

`SyncWithFolder` runs these steps. [How it is built](../phase-1/milestone-12-sync-architecture.md) has the details.

A failure at any step is safe. The next sync repeats the work, and repeated entries are recognized by `id`. If this install's own file has not been downloaded, its entries wait for the next sync.

**When the user picks a folder**, all entries are first marked as unpublished. Step 4 then waits until every log file in the folder has been read. This fills an empty folder completely and adds nothing twice to a familiar one.

## Damage

| Found at startup | Result |
|---|---|
| Damaged database | Reported as damaged, never reset by itself. A fresh start puts the whole data folder aside and creates an empty one. Nothing is deleted |
| Database from a newer app | Refused, without offering a fresh start. Updating the app fixes it |
| Full disk, locked file | Reported as such. Trying again may work |
| Deck file without an import entry, or half copied | Deleted. The app stopped during an import |
| Deck file missing, or found damaged when it is read again | Its package counts as waiting |

## Install ID

The install ID is a random UUID created with the database. The app creates a new one if the device's `identifierForVendor` differs from the saved value. That covers a backup restored to another device. Startup code reads the value and passes it in, because it needs UIKit and the package must run on a Mac.

Apple says this value [can also change after an install from Xcode](https://developer.apple.com/documentation/uikit/uidevice/identifierforvendor). That is harmless: the app starts a new log folder, and published entries are not written again.

| Situation | Result |
|---|---|
| Weekly reinstall over the app | Data stays; the install ID may change |
| App deleted and installed again | New ID. Picking the folder brings everything back, except entries never synced |
| Backup restored to a new device | New ID. Entries not yet synced are written from there. If the old device writes them too, they count once |
