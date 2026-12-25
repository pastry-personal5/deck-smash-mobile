# P1-M7 overview: Log and database

Status: Done

Reviews, imports, removals and settings are saved permanently, and every other table can be deleted and rebuilt with the same result. Nothing is visible in the app yet. The work is described in the [execution plan](milestone-07-log-and-database-execution-plan.md).

## Goal

A tested log and database that import (P1-M8), scheduling (P1-M10) and sync (P1-M12) can build on without changing the permanent [log format](../architecture/data-and-sync.md#log-entries).

## Decided by the owner

Decided on 2026-12-26.

| Topic | Decision |
|---|---|
| Renamed decks | Words that exist only in the old file move to the new deck name. A file with the old name imported later goes there too, unless another deck has [since taken that name](../architecture/data-and-sync.md#renamed-decks) |
| Damaged database | The app offers a fresh start. It asks first, and keeps the damaged data |
| Deleted decks | A deck deleted by hand disappears at once. Only a replaced file waits, for [its replacement](../architecture/data-and-sync.md#removing-files) |
| Backup | Deck files stay out of the iPhone's backup |
| Decks | The 4 decks in `data/` are only for development. The finished app must handle all 20 |
| Tables | Each waits for its feature: `install`, `log_file` and `published` for sync (P1-M12), due dates and sibling keys for scheduling (P1-M10) |
| Time limit | A full rebuild with 20 decks and 100,000 reviews takes at most 5 seconds on the Mac in a debug build |

## In scope

- The log, its format, and the rules that turn it into decks, cards and settings.
- Keeping, finding and deleting deck files.
- Rebuilding, missing files, a damaged database, and one from a newer app.

## Out of scope

- The import preview, startup code, and the fresh start question with its wording (P1-M8).
- Reading media for cards (P1-M9), FSRS and study days (P1-M10), sync (P1-M12), prompt template settings (P1-M15).

## Completion checklist

- [x] Entries in any order, repeated or late, give the same result as a full rebuild. `AnyOrderTests` checks 20 shuffled orders, with renames, removals, late files, merged decks and ties.
- [x] After a restore without deck files, the cards remain, the files show as waiting, and no review is lost. `JournalRecoveryTests` checks this by deleting the files, not with a real iPhone backup.
- [x] A crash or failed write at any step loses no saved entry and leaves no half-built table. `StoreTests`, `PackageFolderTests` and `JournalRecoveryTests` check a failed write, an interrupted rebuild, a half-copied file and a leftover file.
- [x] A damaged database, one from a newer app, and a full disk each give their own result. A fresh start deletes nothing. `StoreTests` checks this.
- [x] The full rebuild is within the time limit: 1.6 seconds, with the 4 decks under 5 sets of names and 100,000 made-up reviews. Saving one more grade took 2 ms. The test was not kept.
- [x] `make check` passes and the app builds for the iPhone. It was not installed, because nothing in it is visible yet.
