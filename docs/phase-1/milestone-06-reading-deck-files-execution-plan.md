# P1-M6 execution plan: Reading deck files

Status: Done

How the package reader is built. The goal and the checklist are in the [overview](milestone-06-reading-deck-files-overview.md).

## Approach

- **One entry point**, `PackageReader.open`, an actor in `Infrastructure/Packages`. It copies the file to a temporary folder, hashes it, picks the version and reads the contents. The copy is deleted when the reader is released, or when opening fails.
- **No `PackageLibrary` protocol yet.** Nothing in Application needs it until `ImportDeck` does, in P1-M8.
- **Plain values in Domain:** `PackageContents`, with `Deck`, `NoteType`, `Note` and `Card`, and `DeckFileError`, whose cases match the [messages for refused files](../ux/messages.md#import).
- **Exact library versions:** the three [approved libraries](../research/publishing.md#licenses) this needs. `Package.resolved` is in git.

## Parts

| Part | What it does |
|---|---|
| `PackageReader` | Opens a file, holds its contents, reads media |
| `PackageArchive` | Unpacks ZIP entries and zstd data, and stops at a limit |
| `PackageDatabase` | Reads both database schemas |
| `ProtobufMessage` | Reads the few Protobuf fields needed |

## Rules that are easy to get wrong

- `meta` decides the version, so the [decoy database](../research/anki-formats.md#traps) is never read.
- Limits count the bytes actually unpacked, not the size the ZIP states. Media stays zipped until requested.
- ZIP entries are not kept in memory, because a 1 MB file can make them take 2.6 GB. Each read finds its entry again, which took 0.1 seconds at most with 20,000 files.
- ZIPFoundation stops without an error at a broken entry, so the number of entries is compared with the one the ZIP states.
- A media file whose stated size is over the limit refuses the deck. If the stated size was false, reading stops at the limit and the file counts as missing.
- Decoding JSON can take many times its size in memory, so each JSON text of a legacy database has its own limit.
- Only real tables are read, never views or calculated columns, which could take endless time or memory.
- A value of the wrong type refuses the file. It must not crash the app.
- A media name with a folder in it is ignored. Missing media does not refuse the deck.
- New cards keep deck order. Cards with progress from Anki follow, by card ID. Cards in a filtered deck belong to their home deck.

## Order of work

1. Make the test decks.
2. Add the libraries and the Domain types, and remove the placeholders they replace.
3. Write the tests, then the reader.
4. Read the owner's 20 decks with a test that is not committed.
5. Update the docs, run `make check` and build for the iPhone.
