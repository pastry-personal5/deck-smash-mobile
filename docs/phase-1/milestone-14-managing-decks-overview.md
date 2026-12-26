# P1-M14 overview: Managing decks

Status: Draft

Look decks up, delete them on every device, see today's total, and change three settings. The parts are in the [architecture](milestone-14-managing-decks-architecture.md), the steps in the [execution plan](milestone-14-managing-decks-execution-plan.md).

## Goal

A wrong import can be undone, and nothing in the side menu is dimmed any more.

## Already decided

[Manage Decks](../ux-design.md#manage-decks), [Deck Details](../ux-design.md#deck-details), [Today](../ux-design.md#today), the [deleted screen](../ux-design.md#deleted-on-another-device), [New Cards](../ux-design.md#settings), the [rules for removing files](../architecture/data-and-sync.md#removing-files) and the [wording](../ux/messages.md#manage-decks) are settled. The owner also decided that the answer text size and light or dark mode get a setting. This plan does not repeat them.

## Decided by the owner

On 2026-12-26, in answer to questions about this plan.

| Topic | Decision |
|---|---|
| Appearance on two devices | Each device keeps its own, because an iPhone and an iPad are read from different distances. The permanent log stays as it is |
| Deleting a deck that waits for a replacement file | The replacement is deleted too, with any other decks in it. Importing the file again brings them back, with progress |

## Proposed

Waiting for the owner. Accepted if the owner has the plan carried out without changing them.

| Topic | Proposal |
|---|---|
| Light or dark mode, and answer text size | One screen, "Appearance", below New Cards. Its row shows Auto, Dark or Light |
| Range of the answer text size | 70% to 100% of the deck's size in steps of 5, 85% at first. The [iOS text size](../ux-design.md#how-cards-look) still enlarges it. A line of sample text shows the result |
| New cards a day | Saved when editing ends or the screen closes, not at each digit. Every change stays in the log forever |
| A deck that came from several files | Deck Details lists every file, and the date of the latest import |
| Deck renamed on another device | Still goes Home, as now. Only a deleted deck gets the deleted screen |
| Deleting a file that is not ready and whose decks are unknown | New title: **Delete "*unit11.apkg*"?** The text is the one for a deck |
| Sync line on Today after a failed sync | The words of the Sync screen: "Sync did not finish. Deck Smash will try again." Before the first sync: "Not synced yet" |

## In scope

- Manage Decks with Select, Files not ready, Deck Details and deleting.
- The deleted screen, during study and on Ready.
- Today, with its sync line.
- New Cards and Appearance in Settings.
- "Your earlier progress comes back" in the import preview.
- All of it in the [iPad layout](milestone-13-ipad-layout-overview.md) too.

## Out of scope

- Deleting progress, and undoing a deletion other than by importing again.
- Pausing, renaming or merging decks.
- Ask AI (P1-M15), Sound, Reminder and About (P1-M16).

## Completion checklist

- [ ] Deleting one or several decks removes all of their files in one step, or none. After a sync, they are gone on the second device too.
- [ ] Decks that share a file, directly or through another deck, are selected together. The question counts and names all of them.
- [ ] Importing a deleted deck brings its progress back, and the import preview says so.
- [ ] A deleted deck stays deleted when a replacement file arrives later.
- [ ] Deleting the deck being studied closes its card and Ready, on both layouts.
- [ ] A deck deleted on another device shows the deleted screen after the current grade, which is saved. A renamed one goes Home.
- [ ] Files not ready lists waiting and damaged files. Import Again and Delete work for both.
- [ ] Today's numbers count a pair of directions and the daily limit once. They are tested against decks where the sum on Home is higher.
- [ ] New cards a day accepts 0 to 999 and changes Home, Ready, Study and Today at once. One edit adds one log entry.
- [ ] If a deletion or a setting cannot be saved, nothing changes and the right alert appears.
- [ ] Appearance changes every screen and the open card, and survives a restart. Auto follows iOS.
- [ ] Every new screen was reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [ ] `make check` passes, and the affected docs are up to date.
