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

The local database is part of the iPhone's own backup. Packages are marked as excluded, because of their size. Until a sync folder is picked, that backup is the only other copy of the user's progress, and the app says so.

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
- **Files are found by listing the whole folder**, not by expected path. If iCloud ever makes a second copy, such as `2026-12 2.jsonl`, its entries still count once.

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
{"v":1,"id":"…","at":1798176000500,"tz":540,"kind":"remove","package":"<sha256>"}
{"v":1,"id":"…","at":1798176001000,"tz":540,"kind":"setting","key":"newCardsPerDay","value":20}
```

A review takes about 200 bytes, so 200 reviews a day make about 15 MB a year.

**Setting keys:** `newCardsPerDay`, `otherSound`, `promptTemplate/<uuid>` and `wordField/<note type id>`. A `null` value removes the setting.

- **`otherSound`** is `pause`, `lowerMusic`, `lower` or `leave`. Without an entry it is `lowerMusic`.
- **`wordField`** holds a field name. A note type without that field uses its first field, because two decks can use the same note type ID for different things.
- **`promptTemplate`** holds one [pair of AI app and prompt text](../research/ai-prompts.md#decision). Its exact fields are planned with that feature.

**Reading rules**

- A line that is not valid JSON is skipped and counted. The file may be half written.
- An entry with an unknown `kind`, an unknown setting key or a newer `v` is kept but not applied, and the app asks for an update. A later app version applies it.

## How entries combine

The result does not depend on the order in which entries arrive.

| Kind | Rule |
|---|---|
| Review | Keep all. A card's schedule is FSRS run over its reviews, sorted by `at`, then `id` |
| Setting | For each key, the latest `at` wins, then the larger `id` |
| Import, same note in the same deck | The note with the newer modification time wins. If equal, the later import wins |
| Import, note missing from the newer package | The note stays |
| Import with `renamed` | Reviews of the old deck name count for the new one. Renames are applied in time order, so a chain of renames, or renaming back, also works. They stay even if the file is removed |
| Import and `remove` of the same file | The later one wins, then the larger `id`. Importing a removed file brings it back |

- **A review of an unknown card is kept.** Its deck may not have arrived yet.
- **A note keeps the note type and media of the package it came from.** Two decks can then use the same media name or note type ID for different things.
- **Progress inside a package is ignored.** Every card starts as new.
- **A `.colpkg` is imported like an `.apkg`.** It never replaces the library.
- **A wrong clock** on one device can put reviews in the wrong order. Both devices still agree.

## Removing files

A `remove` entry takes one package out of use. It is written in two cases:

- **Replaced:** an import replaces every note of an older package. A full re-export does this, unless a word was dropped from the deck. Then the older package stays, because that note still needs it.
- **By hand:** the user deletes one or more decks. This removes every package those decks came from, with one entry each, saved in one transaction. Decks that share a package, directly or through another deck, are deleted together. The app selects or names all of them before the user confirms.

**Reviews are never removed.** If the deck is imported again, its progress returns.

**A device waits before it removes.** It keeps a removed package, and its cards, until every package still in use has arrived. Otherwise a re-exported deck would disappear from the second device until the new file is downloaded.

## Local database

| Table | Main columns | Rebuildable |
|---|---|---|
| `log` | `id`, `at`, original line, `published` | **No** |
| `install` | install ID, device ID, saved folder access | No, but replaceable |
| `log_file` | path, size and date when last read | Yes |
| `package` | hash, file name, whether it is on this device | Yes |
| `deck` | name, autoplay on or off (from its latest import) | Yes |
| `note_type` | package, Anki ID, fields, templates, CSS | Yes |
| `note` | deck, `guid`, package, fields, modification time, sibling key | Yes |
| `card` | deck, `guid`, card number, position, state, due time or study day | Yes |
| `review` | entry ID, card, time, rating | Yes |
| `setting` | key, value | Yes |

`published` means the entry has been seen in, or written to, a file in the sync folder.

## Sync steps

1. **Open the folder.** If access fails, ask the user to pick it again and stop.
2. **List the files.** Ask iOS to download any that are missing, and show them as waiting.
3. **Read log files that changed.** Add unknown entries and recalculate the affected cards. Mark every entry found as published.
4. **Add unpublished entries** to this install's own log files, then mark them as published. The existing lines are kept exactly, and the file is replaced in one step.
5. **Copy in packages** that are in use and missing on this device. Check each against its hash, then save its cards.
6. **Copy out packages** that are in use and missing from the folder.
7. **Delete removed packages** from the folder and this device, unless a package is still waiting.

Reviews go out before the large packages, because iOS may stop the app soon after the user leaves it.

While a file is waiting and the app is open, sync runs again every 30 seconds. If a package never arrives, the user can import the file again or remove it.

A failure at any step is safe. The next sync repeats the work, and repeated entries are recognized by `id`. If this install's own file has not been downloaded, its entries wait for the next sync.

**When the user picks a folder**, all entries are first marked as unpublished. Step 4 then waits until every log file in the folder has been read. This fills an empty folder completely and adds nothing twice to a familiar one.

## Install ID

The install ID is a random UUID created with the database. The app creates a new one if the device's `identifierForVendor` differs from the saved value. That covers a backup restored to another device. Startup code reads the value and passes it in, because it needs UIKit and the package must run on a Mac.

Apple says this value [can also change after an install from Xcode](https://developer.apple.com/documentation/uikit/uidevice/identifierforvendor). That is harmless: the app starts a new log folder, and published entries are not written again.

| Situation | Result |
|---|---|
| Weekly reinstall over the app | Data stays; the install ID may change |
| App deleted and installed again | New ID. Picking the folder brings everything back, except entries never synced |
| Backup restored to a new device | New ID. Entries not yet synced are written from there. If the old device writes them too, they count once |
