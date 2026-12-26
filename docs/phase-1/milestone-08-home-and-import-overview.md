# P1-M8 overview: Home and import

Status: Done

The app opens on the list of decks, and deck files can be imported from the file picker, Files or AirDrop. This is the first milestone with something to see. The work is described in the [execution plan](milestone-08-home-and-import-execution-plan.md).

## Goal

The owner's 4 development decks, in `data/`, are on the iPhone, imported through the [import preview](../ux-design.md#import), and ready for showing cards (P1-M9) and scheduling (P1-M10).

## Decided by the owner

Decided on 2026-12-26.

| Topic | Decision |
|---|---|
| Home | Deck names only. The table with New, Learning and Due comes with scheduling (P1-M10) |
| Unfinished menu items | Today, Manage Decks and the Settings button are dimmed until their milestones. Only Home and Import work |
| Deleting | Not before P1-M14. Until then, a wrong import or a wrong Same Deck answer cannot be undone in the app |
| Damaged database | A full screen offers Start Fresh, which takes one tap. The damaged data is kept |
| Question about a renamed deck | Asked when more than half of a new deck's notes are in one existing deck |
| File with an old deck name | Its cards go to the [renamed deck](../architecture/data-and-sync.md#renamed-decks), and the preview says so |
| Files opened during a preview | Added to it. Answers already given are kept |
| Decks | This milestone imports only the 4 decks in `data/`. The finished app must still [handle all 20](milestone-07-log-and-database-overview.md#decided-by-the-owner) |
| AirDrop | The owner's test on the iPhone [waits until P1-M17](phase-1.md#milestones) |
| AnkiMobile | Not on the owner's iPhone, so using both apps side by side is not tested |

## New wording

The texts for [startup problems](../ux/messages.md#startup), a missing file, an old deck name and a file that cannot be opened are in [Messages](../ux/messages.md#import).

## In scope

- Startup, with a screen for each problem above.
- Home: the empty screen and the sorted deck list.
- The Menu button with its picture, and the side menu.
- New looks for two icons, asked for by the owner on 2026-12-26: a blue background for the app icon, and a simple, abstract picture on the Menu button.
- Import, the import preview, the question about renamed decks, and the alert when saving fails.
- Opening deck files from Files and AirDrop.
- Removing older files that an import [replaces](../architecture/data-and-sync.md#removing-files).

## Out of scope

- The preview's line about unsupported card features (P1-M9).
- The numbers on Home (P1-M10) and the Ready screen (P1-M11). Until then, tapping a deck does nothing.
- Choose Sync Folder, which is dimmed on the empty Home, and the notice that progress is only on this iPhone (P1-M12).
- The iPad layout (P1-M13). Until then, the iPad shows the iPhone's screens.
- Deleting decks, and the preview's line about earlier progress (P1-M14).
- The owner's test of AirDrop (P1-M17). The code for it is in place, but not confirmed on a device.

## Completion checklist

- [x] Tests cover new, updated, renamed, refused, repeated and missing files, and names that shift, such as 11 to 12 while 12 becomes 13. Cancelling saves nothing. `ImportPreviewTests`, `ImportDeckTests` and `ImportModelTests` check this.
- [x] An import that replaces every note of an older file removes that file in the same transaction. One that leaves a note out keeps it. `ImportDeckTests` checks this.
- [x] A failed save changes nothing and shows the alert. Each startup problem shows its screen, and Start Fresh keeps the old data. `ImportDeckTests`, `ImportModelTests` and `AppModelTests` check this. Only the screen for damaged data was also seen in the simulator.
- [x] Every new screen was checked in the simulator in light mode, dark mode and the largest text size. Done with the 4 decks, a broken file and a renamed copy. Not looked at: the other three startup problems and the alert.
- [x] On the owner's iPhone, the file picker and Files each open the import preview. The owner confirmed it on 2026-12-26.
- [x] On the owner's iPhone, the 4 decks are imported in one go: 324 cards, with the decks in the right order. The owner confirmed it on 2026-12-26.
- [x] On the owner's iPhone, the side menu opens and closes with its button and with a swipe, and is easy to read over the deck list. The owner accepted it on 2026-12-26, after its background was made more see-through.
- [x] The app icon has a blue background and the Menu button has a simple, abstract picture. Both were checked in light and dark mode. The owner accepted them on 2026-12-26.
- [x] `make check` passes.
