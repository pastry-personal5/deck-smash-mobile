# P1-M14 execution plan: Managing decks

Status: Done

The order of work for managing decks, and how each step is checked. The goal and the checklist are in the [overview](milestone-14-managing-decks-overview.md), the parts in the [architecture](milestone-14-managing-decks-architecture.md).

## Order of work

Tests come before code in steps 1 to 6. Each step leaves the app working.

1. **`DeckGroups` and `LogState`,** in `DomainTests`: one file with several decks, a chain of files, a renamed deck, a rename that arrives late, `11→12` with `12→13`, a deck renamed and then deleted, and waiting replacements. For those, start from the old deck, from the waiting file, and from a chain of two.
2. **`RemoveDeck`,** in a new suite `RemoveDeckTests` in `ApplicationTests`: all or nothing, progress that returns after a new import, a group that changed while the question was open, a file without cards, a waiting replacement deleted from Files not ready, and a replacement that arrives after the deletion.
3. **Two devices,** in `TwoDevicesTests`: the random histories already remove single files. Add `RemoveDeck`, which removes whole groups. Both libraries must still agree.
4. **`ChangeSetting` and `BrowseLibrary`,** in `ApplicationTests`: limits 0 and 999, the same value twice, today's total with both directions and a shared limit, details of a deck from two files, and files not ready for each of the four reasons. A truncated file and one with other content must both count as damaged.
5. **`StudySession`, `ImportPreview` and `CardLook`:** every row of the [table](milestone-14-managing-decks-architecture.md#renamed-or-deleted), "earlier progress" with and without a graded card in the file, and answers at 70% and 100% while questions stay the same.
6. **The models,** in `AppTests`: the selection, also when a sync removes a selected deck, closing the open deck without the deleted screen, the deleted screen on Ready and during study, the order of the sync lines on Today, an alert after its screen has closed, and every line of the [wording](../ux/messages.md#manage-decks) with its singular.
7. **The screens:** Manage Decks, Deck Details, Today, New Cards, Appearance and the deleted screen, on both layouts. The side menu's dimmed items come alive.
8. **The simulator,** as in the checklist. Use the [sample decks](../../assets/sample-decks/README.md), never the owner's.
9. **Finish:** the docs below and `make check`.

## Verification

- On 2026-12-27, imported `card-features.apkg` on the iPhone 17e simulator, then moved its saved package out of the app's simulator container to reproduce a missing file. After relaunch, Manage Decks showed “card-features.apkg: missing on this iPhone”. Import Again opened the iOS Files picker. Selecting the sample from On My iPhone produced the preview for three decks and 31 cards with “Restores the missing file.” Confirming the import restored the package byte for byte and cleared the Files not ready section.
- `make check SIMULATOR='iPhone 17'` passed format and lint, 263 package tests and 119 app tests.

## Docs to change

- [UX design](../ux-design.md), [UX terms](../ux-terms.md) and [Messages](../ux/messages.md): Appearance, and the accepted proposals. Settings then has six screens, not five, and "applied at once" no longer fits New Cards while typing.
- [Data and sync](../architecture/data-and-sync.md#removing-files): deleting a deck that waits for its replacement, deleting the waiting file itself, and the known limit.
- [Software architecture](../software-architecture.md): the new parts, and that a deletion starts a sync.
- [Research items](../research/research-items.md#still-open): two of the three open topics are settled.
- The [sample decks' README](../../assets/sample-decks/README.md), which says that decks cannot be deleted yet.
- [Phase 1](phase-1.md), the README, and the [changelog](changelog.md) if the work departs from this plan.

## Easy to get wrong

- **A deck whose notes all come from another file** still belongs to its own file too. Both files must go.
- **Files and cards are different things.** After a restored backup, a deck can be studied while its file is waiting. It then appears in both lists.
- **Select has Cancel in the place of the Menu button,** so the edge swipe must do nothing there. On Deck Details it goes back, as in Settings, and must not open the side menu too.
- **`package.time` has no time zone.** Show the import date in the zone of the device.
- **Different Deck** says "All its cards start as new." That is wrong if the new name belonged to a deleted deck with progress.
- **Import Again** leads to the import preview, which must offer to restore the file, not call it new.
- **A new daily limit** must reach a Ready screen that is already open.
- **Leaving the app while typing** the daily limit must save it, once.
- **Sheets and the import preview** must follow Appearance too, also when it goes back to Auto.
