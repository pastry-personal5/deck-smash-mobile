# P1-M8 execution plan: Home and import

Status: Active

How Home and import are built. The goal, the decisions and the checklist are in the [overview](milestone-08-home-and-import-overview.md).

## Approach

- **`ImportPreview` in Domain** is a pure function. From the files, the existing decks and the answers so far, it works out the rows, the questions, the totals and the renames to record. Each answer or added file calculates it again.
- **`ImportDeck` in Application** reads files, builds the preview and saves it. Before saving, nothing has changed.
- **`Journal` finds the replaced files itself**, inside the transaction of the import. No caller can forget it.
- **One preview for all three ways in.** It covers whatever screen is open, so Cancel returns there. After Import, the app goes Home.
- **No new library**, and no new port.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `ImportPreview` | Domain | Rows, questions, totals and renames |
| Deck order | Domain | Sorts by the numbers in the name, then by the name |
| `ImportDeck` | Application | Reads, previews and saves deck files |
| `BrowseLibrary` | Application | The sorted deck list. The numbers join it in P1-M10 |
| `Journal`, `StoreTables` | Application | Add the `remove` entries of replaced files. One new read gives the deck, `guid` and modification time of a package's notes |
| `PackageReader` | Infrastructure | Makes its temporary copy through a file coordinator, so that iOS first downloads a file that is only in iCloud |
| Startup | App | Opens the data off the main actor, and shows Home or the problem |
| Home, side menu, Import, import preview | App | Views, with view models where there is state to test |
| `project.yml` | App | Declares the two file types and that the app opens them |

## Rules that are easy to get wrong

**Renamed decks**

- Every deck name in a file first goes through `LogState.name(of:at:)`. A name that leads to another deck gets no question.
- An existing deck is offered for only one new deck, the one that shares most notes with it. Equal matches are settled by name, so that the result is always the same.
- A deck that has an existing name can still be a renamed one, if the names shifted. It gets no question if it shares more than half of its notes with the deck of that name.
- An existing deck whose name is still used by the chosen files can be renamed only if another deck takes that name in the same import. If Different Deck breaks such a chain, the questions that depended on it disappear, and their decks count as new or updated.

**Files**

- A file counts as already imported only if it is in use, on this device and its cards are there. If it is in use but something is missing, it is saved without a new log entry.
- The same file chosen twice counts once, by its hash.
- A replaced file is an older one whose every note is in the new files, in the same deck after renames, and equally new or newer there. Files of the same import never replace each other.
- Access to a picked file starts before reading and always ends after it, also after an error or Cancel.
- If iOS hands over a copy in the app's own Inbox folder, the app deletes that copy after reading. It never deletes the user's original.
- A file opened while the app is starting waits until startup is finished. One opened while decks are being saved gets its own preview afterwards.
- `.apkg` and `.colpkg` are declared as plain data, not as ZIP. Files might otherwise unpack them.

**The rest**

- Deck names come from strangers. Numbers in them can have any length, so they are compared as digits, not as `Int`.
- Before Start Fresh, the damaged store must be released.
- Reading and saving never run on the main actor. The time and its UTC offset are read in the app and passed in.

## Order of work

1. `ImportPreview` and the deck order, tests first.
2. Replaced files in `Journal`, then `ImportDeck` and `BrowseLibrary`, tests first. Existing `Journal` tests in which one file fully replaces another may need new expectations.
3. The file types, startup with its problem screens, and a plain import. Try Files, AirDrop and the file picker on the owner's iPhone now, because the simulator cannot fully show how iOS hands over files. If it differs from this plan, change the plan first.
4. The Menu button picture, Home and the side menu.
5. Import and the import preview.
6. Check every screen in the simulator with generated decks, then go through the checklist on the owner's iPhone.
7. Redraw the app icon's background in blue and the Menu button picture as abstract lines, then check both in light and dark mode.
8. Update the docs: the new wording in [Messages](../ux/messages.md), any new names in [UX terms](../ux-terms.md), the threshold for renamed decks in the [UX design](../ux-design.md#import), the folders in the [software architecture](../software-architecture.md#folders) and the [README](../../README.md). Run `make check`.
