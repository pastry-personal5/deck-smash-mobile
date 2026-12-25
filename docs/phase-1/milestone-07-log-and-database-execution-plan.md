# P1-M7 execution plan: Log and database

Status: Done

How the log and database are built. The goal and the checklist are in the [overview](milestone-07-log-and-database-overview.md).

## Approach

- **`LogState` in Domain** turns entries into the packages in use, the final deck names and the settings. It is a pure function.
- **`Journal` in Application** is the only way to change anything. It is an actor whose changes contain no `await`, so they run one at a time.
- **Two ports:** `Store` runs transactions, and `PackageLibrary` keeps deck files. Startup code creates both.
- **One way to choose winners.** Each package's notes and cards are stored. Every import, removal and rebuild chooses the winning notes again from those tables with the same code.

## Parts

| Part | What it does |
|---|---|
| `LogEntry`, `LogLine` | One entry, and its line of JSON |
| `LogState`, `Settings` | What the entries add up to |
| `Journal` | Records changes, merges entries from elsewhere, rebuilds |
| `DatabaseStore` | The tables, their migration and version |
| `PackageFolder` | The folder of deck files, built on `PackageReader` |
| `DataFolder` | Where both live, and the fresh start |

## Rules that are easy to get wrong

The rules for combining entries are in [Data and sync](../architecture/data-and-sync.md#how-entries-combine). The rest:

- The original log line is stored unchanged. A line that cannot be applied is kept.
- A deck file is saved before its import entry, and deleted only after its removal is saved. Startup deletes leftovers.
- The log table changes only through migrations. A different version number rebuilds the other tables, in one transaction with the new number.
- A replaced package waits for its replacement's cards, not its file. After a restored backup the cards are there and the files are not. A deck deleted by hand waits for nothing.
- A package hash from a log line becomes a file name, so only 64 hexadecimal digits are accepted.
- A full disk or a locked file is not damage.

## Order of work

1. Refuse the same card twice in one deck in `PackageReader`. The same word in two decks of one file is allowed.
2. The Domain types, tests first.
3. The database and package folder.
4. Time a full rebuild with a test that is not committed. Over the limit, change the design first.
5. `Journal`, then the test "Any order, same result".
6. Update the docs, run `make check` and build for the iPhone.
