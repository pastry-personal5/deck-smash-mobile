# P1-M14 overview: Managing decks

Status: Done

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

## Decided for this milestone

Proposed in this plan, and accepted when the owner had it carried out on 2026-12-26.

| Topic | Decision |
|---|---|
| Light or dark mode, and answer text size | One screen, "Appearance", below New Cards. Its row shows Auto, Dark or Light |
| Range of the answer text size | 70% to 100% of the deck's size in steps of 5, 85% at first. The [iOS text size](../ux-design.md#how-cards-look) still enlarges it. A line of sample text shows the result |
| New cards a day | Saved when editing ends, the screen closes or the user leaves the app, not at each digit. Every change stays in the log forever. The number pad has no Return key, so a Done button sits above it. An empty field brings the old value back, and more than three digits cannot be typed |
| A deck that came from several files | Deck Details lists every file, and the date of the latest import. The heading becomes "Also in these files". Decks that go only because of another deck are listed under "Also deleted with it" |
| Deck renamed on another device | Still goes Home, as now. This includes a name that another deck has taken over. Only a deleted deck gets the deleted screen, also if it was renamed first |
| Deleted screen on Ready in a narrow window | Keeps Ready's Back button instead of the Menu button in the [sketch](../ux-design.md#deleted-on-another-device), because it still lies over Home |
| Deleting a file that is not ready and whose decks are unknown | New title: **Delete "*unit11.apkg*"?** The text is the one for a deck |
| Deleting a file that is not ready, but whose decks are here or wait for it | The question for those decks, which are selected in the list behind it. They [go with the file](milestone-14-managing-decks-architecture.md#which-decks-go-together) |
| The question, if a replacement that has not arrived is deleted too | One more sentence: "A newer file that has not arrived yet is deleted too." Its other decks cannot be named |
| Other reasons why a file is not ready | "*unit11.apkg*: not enough space", and "*unit11.apkg*: missing on this iPhone" without a working sync folder, where "waiting for iCloud" would be wrong |
| Manage Decks without decks, but with files that are not ready | Only the list of files, without "No decks yet" |
| After deleting | Manage Decks stays open, with nothing selected. Deck Details goes back to it |
| Sync line on Today after a failed sync | The words of the Sync screen: "Sync did not finish. Deck Smash will try again." Before the first sync: "Not synced yet" |
| Several sync lines apply on Today | Only the first is shown: working, stopped, no folder, not enough space, waiting, did not finish, not synced yet, finished |

## In scope

- Manage Decks with Select, Files not ready, Deck Details and deleting.
- The deleted screen, during study and on Ready.
- Today, with its sync line.
- New Cards and Appearance in Settings.
- "Your earlier progress comes back" in the import preview.
- All of it in the [iPad layout](milestone-13-ipad-layout-overview.md) too.

## Out of scope

- Deleting progress, and undoing a deletion other than by importing again.
- Recognizing a deleted deck that is imported under a new name. It starts as new, because there is no deck left to compare it with.
- Repairing a damaged file in the sync folder. Import Again repairs it only on this device. Deleting it and then importing it repairs it for all.
- Pausing, renaming or merging decks.
- Ask AI (P1-M15), Sound (P1-M16), About (P1-M17) and Reminder (P1-M18).

## Completion checklist

- [x] Deleting one or several decks removes all of their files in one step, or none. After a sync, they are gone on the second device too.
- [x] Decks that share a file, directly or through another deck, are selected together, and deselected together. The question counts all of them, and the screen behind it shows their names.
- [x] Importing a deleted deck brings its progress back, and the import preview says so.
- [x] A deleted deck stays deleted when a replacement file arrives later. Deleting only the waiting replacement never makes a deck disappear without naming it.
- [x] Deleting the deck being studied closes its card and Ready, on both layouts. It never shows the deleted screen on the device that deleted it.
- [x] A deck deleted on another device shows the deleted screen after the current grade, which is saved. A renamed one goes Home.
- [x] Files not ready lists every file with the right reason: waiting, damaged, no space, or missing. Import Again and Delete work for all. The [simulator check](milestone-14-managing-decks-execution-plan.md#verification) confirmed Import Again through the iOS file picker.
- [x] A sync while Today, Manage Decks or Deck Details is open updates it. Decks that are gone are no longer selected, and the details of a deck that is gone close.
- [x] Today's numbers count a pair of directions and the daily limit once. They are tested against decks where the sum on Home is higher.
- [x] New cards a day accepts 0 to 999 and changes Home, Ready and Today at once. The open card keeps its numbers, and Study follows from the next card on. One edit adds one log entry.
- [x] If a deletion or a setting cannot be saved, nothing changes and the right alert appears, also if the screen has closed meanwhile.
- [x] Appearance changes every screen and the open card, and survives a restart. Auto follows iOS.
- [x] Every new screen was reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [x] `make check` passes, and the affected docs are up to date.
