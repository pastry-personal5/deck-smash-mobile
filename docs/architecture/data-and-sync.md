# Data and sync

Status: In review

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
- **Nothing is deleted** by the app.

## Log entries

One JSON object per line. Every entry has:

| Field | Meaning |
|---|---|
| `v` | Format version, now 1 |
| `id` | Random UUID. Two entries with the same `id` are the same entry |
| `at` | Time in milliseconds since 1970 |
| `tz` | UTC offset in minutes when it happened |
| `kind` | `review`, `undo`, `import` or `setting` |

```json
{"v":1,"id":"…","at":1766650000000,"tz":540,"kind":"review","deck":"v-book-unit11-english-to-korean","guid":"eb02…","ord":0,"rating":3}
{"v":1,"id":"…","at":1766650004000,"tz":540,"kind":"undo","review":"…"}
{"v":1,"id":"…","at":1766640000000,"tz":540,"kind":"import","package":"<sha256>","file":"unit11.apkg","renamed":{"old deck":"new deck"}}
{"v":1,"id":"…","at":1766640001000,"tz":540,"kind":"setting","key":"newCardsPerDay","value":20}
```

A review takes about 200 bytes, so 200 reviews a day make about 15 MB a year.

**Setting keys:** `newCardsPerDay`, `promptTemplate/<uuid>` and `wordField/<note type id>`. A `null` value removes the setting.

**Reading rules**

- A line that is not valid JSON is skipped and counted. The file may be half written.
- An entry with an unknown `kind` or a newer `v` is kept but not applied, and the app asks for an update. A later app version applies it.

## How entries combine

The result does not depend on the order in which entries arrive.

| Kind | Rule |
|---|---|
| Review | Keep all. A card's schedule is FSRS run over its reviews, sorted by `at`, then `id` |
| Undo | The named review is ignored, even if the undo arrives first |
| Setting | For each key, the latest `at` wins, then the larger `id` |
| Import, same note in the same deck | The note with the newer modification time wins. If equal, the later import wins |
| Import, note missing from the newer package | The note stays |
| Import with `renamed` | Reviews of the old deck name count for the new one |

- **A review of an unknown card is kept.** Its deck may not have arrived yet.
- **A note keeps the note type and media of the package it came from.** Two decks can then use the same media name or note type ID for different things.
- **Progress inside a package is ignored.** Every card starts as new.
- **A `.colpkg` is imported like an `.apkg`.** It never replaces the library.
- **A wrong clock** on one device can put reviews in the wrong order. Both devices still agree.

## Local database

| Table | Main columns | Rebuildable |
|---|---|---|
| `log` | `id`, `at`, original line, `published` | **No** |
| `install` | install ID, device ID, saved folder access | No, but replaceable |
| `log_file` | path, size and date when last read | Yes |
| `package` | hash, file name, whether it is on this device | Yes |
| `note_type` | package, Anki ID, fields, templates, CSS | Yes |
| `note` | deck, `guid`, package, fields, modification time, sibling key | Yes |
| `card` | deck, `guid`, card number, position, state, due time or study day | Yes |
| `review` | entry ID, card, time, rating, undone | Yes |
| `setting` | key, value | Yes |

`published` means the entry has been seen in, or written to, a file in the sync folder.

## Sync steps

1. **Open the folder.** If access fails, ask the user to pick it again and stop.
2. **List the files.** Ask iOS to download any that are missing, and show them as waiting.
3. **Read log files that changed.** Add unknown entries, and mark every entry found as published.
4. **Copy in packages** that an import entry names and this device lacks. Check each against its hash.
5. **Copy out packages** that the folder lacks.
6. **Add unpublished entries** to this install's own log files, then mark them as published. The existing lines are kept exactly, and the file is replaced in one step.
7. **Recalculate** the affected cards.

A failure at any step is safe. The next sync repeats the work, and repeated entries are recognized by `id`. If this install's own file has not been downloaded, its entries wait for the next sync.

**When the user picks a folder**, all entries are first marked as unpublished. Step 6 then waits until every log file in the folder has been read. This fills an empty folder completely and adds nothing twice to a familiar one.

## Install ID

The install ID is a random UUID created with the database. The app creates a new one if the device's `identifierForVendor` differs from the saved value. That covers a backup restored to another device.

Apple says this value [can also change after an install from Xcode](https://developer.apple.com/documentation/uikit/uidevice/identifierforvendor). That is harmless: the app starts a new log folder, and published entries are not written again.

| Situation | Result |
|---|---|
| Weekly reinstall over the app | Data stays; the install ID may change |
| App deleted and installed again | New ID. Picking the folder brings everything back, except entries never synced |
| Backup restored to a new device | New ID. Entries not yet synced are written from there. If the old device writes them too, they count once |
