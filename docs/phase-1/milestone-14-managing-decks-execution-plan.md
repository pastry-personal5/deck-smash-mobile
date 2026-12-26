# P1-M14 execution plan: Managing decks

Status: Draft

The order of work for managing decks, and how each step is checked. The goal and the checklist are in the [overview](milestone-14-managing-decks-overview.md), the parts in the [architecture](milestone-14-managing-decks-architecture.md).

## Order of work

Tests come before code in steps 1 to 6. Each step leaves the app working.

1. **`DeckGroups` and `LogState`,** in `DomainTests`: one file with several decks, a chain of files, a renamed deck, a rename that arrives late, and waiting replacements.
2. **`RemoveDeck`,** in a new suite `RemoveDeckTests` in `ApplicationTests`: all or nothing, progress that returns after a new import, a group that grew, a file without cards, and a replacement that arrives after the deletion.
3. **Two devices,** in `TwoDevicesTests`: add deletions to the random histories. Both libraries must still agree.
4. **`ChangeSetting` and `BrowseLibrary`,** in `ApplicationTests`: limits 0 and 999, the same value twice, today's total with both directions and a shared limit, details of a deck from two files, and files not ready.
5. **`StudySession`, `ImportPreview` and `CardLook`:** renamed or deleted, "earlier progress", and the page at 70% and 100%.
6. **The models,** in `AppTests`: the selection, closing the open deck, the deleted screen on Ready and during study, and every line of the [wording](../ux/messages.md#manage-decks) with its singular.
7. **The screens:** Manage Decks, Deck Details, Today, New Cards, Appearance and the deleted screen, on both layouts. The side menu's dimmed items come alive.
8. **The simulator,** as in the checklist. Use the [sample decks](../../assets/sample-decks/README.md), never the owner's.
9. **Finish:** the docs below and `make check`.

## Docs to change

- [UX design](../ux-design.md), [UX terms](../ux-terms.md) and [Messages](../ux/messages.md): Appearance, and the accepted proposals.
- [Data and sync](../architecture/data-and-sync.md#removing-files): deleting a deck that waits for its replacement.
- [Software architecture](../software-architecture.md): the new parts.
- [Research items](../research/research-items.md#still-open): two of the three open topics are settled.
- The [sample decks' README](../../assets/sample-decks/README.md), which says that decks cannot be deleted yet.
- [Phase 1](phase-1.md), the README, and the [changelog](changelog.md) if the work departs from this plan.

## Easy to get wrong

- **A deck whose notes all come from another file** still belongs to its own file too. Both files must go.
- **Files and cards are different things.** After a restored backup, a deck can be studied while its file is waiting. It then appears in both lists.
- **Select has Cancel in the place of the Menu button,** so the edge swipe must do nothing there.
- **Import Again** leads to the import preview, which must offer to restore the file, not call it new.
- **A new daily limit** must reach a Ready screen that is already open.
- **Leaving the app while typing** the daily limit must save it, once.
- **Sheets and the import preview** must follow Appearance too, also when it goes back to Auto.
