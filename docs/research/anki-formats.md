# Anki deck formats

Status: Done

What is inside Anki's deck files and how to read them. Based on the source code of Anki 26.11 and on files exported by its official Python library, researched 2026-12-25.

## Conclusion

An `.apkg` or `.colpkg` file is a ZIP holding a SQLite database and numbered media files. There are three versions. A throwaway Swift reader opened all three, and its code compiled for iOS.

The new format needs one thing iOS lacks: a **zstd** decompressor. The official [zstd library](https://github.com/meta/zstd) works as a Swift package.

## The three versions

| | Legacy 1 | Legacy 2 | Latest |
|---|---|---|---|
| Real database | `collection.anki2` | `collection.anki21` | `collection.anki21b` |
| Database schema | 11 | 11 | 18 |
| `meta` file | Missing | Missing in old files; bytes `08 02` in new ones | Bytes `08 03` |
| Media list | JSON: `{"0":"clip.mp3"}` | JSON | Protobuf, zstd-compressed |
| Database and media files | Not zstd | Not zstd | zstd-compressed |
| Who writes it | ai-anki-deck-creator | Anki with "Support older Anki versions" on | Anki with that option off |

`.apkg` holds decks and is merged into a collection. `.colpkg` holds a whole collection and [replaces everything](https://docs.ankiweb.net/manual/exporting.md) in Anki. The contents have the same layout. A file named `collection.apkg` is an old collection package.

Anki also imports [text and CSV files](https://docs.ankiweb.net/manual/importing/text-files.md). They carry no media or progress, and are not proposed for the first version.

## How to open a package

1. Read `meta` if present. Its number is the version: 2 or 3. Reject 0 and unknown numbers.
2. Without `meta`, use Legacy 2 if `collection.anki21` exists, otherwise Legacy 1.
3. Open only the database for that version.
4. For the latest version, decompress the database, the media list and each media file.

## Traps

- **Decoy database.** Newer exports also contain a `collection.anki2` with one card that says "Please update to the latest Anki version". An app that opens it first shows only that card.
- **Missing sort rule.** The latest database uses a custom SQLite collation named `unicase`. Queries on names fail with `no such collation sequence` until the app registers it. Tested.
- **Write access.** The latest database is in WAL mode, which SQLite may refuse to open read-only. Copy it to a temporary file, then set bytes 18 and 19 to `1` to turn WAL off.
- **Leftover review data.** Decks exported without progress can still carry some values in `cards.data`. Ignore them when the card is new.
- **Media names.** Accept only a plain file name with no folders, as Anki does. Names can contain Korean and spaces.
- **Media can be missing.** Show the card anyway.
- **Filtered decks.** A card in one keeps its home deck in `cards.odid`. Use that when it is not 0, and `cards.odue` as its position. Tested with the [test decks](../../Packages/DeckSmashKit/Tests/InfrastructureTests/Decks/README.md).

- **Deck names.** Parent and child are joined with `::` in legacy databases and with `\x1f` in the latest one.
- **Extra note types and decks.** A `.colpkg` also holds unused ones. Keep only those that have cards.

## What the database holds

| Item | Legacy (schema 11) | Latest (schema 18) |
|---|---|---|
| Notes | `notes`; fields in `flds`, separated by `\x1f` | Same |
| Cards | `cards`; `ord` selects the template | Same |
| Review history | `revlog` | Same |
| Note types and templates | JSON in `col.models` | Tables `notetypes`, `fields`, `templates` with Protobuf settings |
| Decks | JSON in `col.decks` | Table `decks` with Protobuf settings |
| Deck options | JSON in `col.dconf` | Table `deck_config` with Protobuf settings |

Only a few Protobuf values are needed: the front and back templates (fields 1 and 2), the styling (field 3), whether the note type is cloze (field 1 is 1), and the deck options. A deck's `kind` holds a message in field 1, whose field 1 is the ID of its options. Field 23 of the options is 1 when autoplay is off. A reader of about 20 lines was enough for the media list and templates, so a Protobuf library is optional.

For cloze note types, `ord` is the cloze number minus one and there is only one template.

## Study progress

Progress is present only if the deck was exported with scheduling.

- `revlog.id` is the review time in milliseconds. `ease` is the button, 1 to 4; 0 means a manual change.
- `cards.data` can hold FSRS values: `s` stability, `d` difficulty, `dr` target retention, `lrt` last review time.
- `cards.due` changes meaning by queue: a position for new cards, a time for learning cards, and days since the collection was created for review cards.

FSRS can rebuild a card's state from its review history. If the history is incomplete and the card used Anki's older SM-2 method, a conversion is needed. `swift-fsrs` does not have one.

## Importing the same deck again

Follow Anki's rules so that progress survives, except across different decks, where they [lose content](study-experience.md#repeated-words):

- Match notes by `guid` within the same deck name, not by `id`. Match cards by note and `ord`.
- Update a note only if the incoming one is newer.
- Keep existing cards and their progress. Do not delete notes that are missing from the new file.

ai-anki-deck-creator already relies on these rules and [tested them in Anki Desktop](https://github.com/pastry-personal5/ai-anki-deck-creator/blob/main/docs/research/anki-apkg.md) (private repository).

## Evidence

| Test | Result |
|---|---|
| Six files from Anki 26.11: `.apkg` and `.colpkg`, legacy and latest, with and without progress | All read in Swift |
| Two 1,000-card decks from the ai-anki-deck-creator package writer, 30.6 MB each with 3,000 clips | Read in Swift as Legacy 1; Anki 26.11 imported all 2,000 cards |
| Same reader compiled for iOS | Passed |

The 1,000-card decks used made-up vocabulary and one repeated test tone. Nothing ran on an iPhone.

Source files: `rslib/src/import_export/package/`, `rslib/src/storage/` and `proto/anki/` in [ankitects/anki](https://github.com/ankitects/anki). We used them to learn the format. Do not copy their code; it is AGPL.
