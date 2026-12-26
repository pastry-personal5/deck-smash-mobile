# P1-M12 overview: Sync

Status: Done

The user picks a folder in iCloud Drive, and decks, progress and settings travel through it between iPhone and iPad. The parts are in the [architecture](milestone-12-sync-architecture.md), the steps in the [execution plan](milestone-12-sync-execution-plan.md).

## Goal

Two devices with the same sync folder show the same decks and the same due cards. Until now, progress exists only on one iPhone and in its backup.

## Already decided

The [sync folder, the merge rules and the sync steps](../architecture/data-and-sync.md#sync-folder), when [sync runs](../software-architecture.md#main-flows), the [Sync screen](../ux-design.md#settings), the [first use](../ux-design.md#first-use) and the [wording](../ux/messages.md#sync-and-settings) are settled. This plan does not repeat them.

## Decided for this milestone

Proposed in this plan, and accepted when the owner had it carried out on 2026-12-26.

| Topic | Decision |
|---|---|
| Settings | The gear opens Settings, with only the Sync row. The other rows come with their milestones |
| Sync after an import | Also runs after decks are imported, not only at the [settled moments](../software-architecture.md#main-flows). A new deck then does not wait until the user leaves the app |
| Sync fails for a reason other than lost access | New line on the Sync screen: "Sync did not finish. Deck Smash will try again." The last sync keeps its old time |
| Sync folder in Recently Deleted | Counts as lost access, so Home says that sync has stopped. Otherwise the app would go on syncing into the trash |
| Folder outside iCloud Drive | If the iPhone can tell, a new line on the Sync screen: "This folder is not in iCloud Drive, so other devices cannot see it." The folder still works |
| The open deck is gone after a sync, because another device renamed it | The app goes Home after the grade, and Ready closes. The [deleted screen](../ux-design.md#deleted-on-another-device) comes with deleting, in P1-M14 |
| Grades after a chain of renames | The [known limit](milestone-12-sync-architecture.md#known-limit) is accepted |

## In scope

- Choosing, changing and losing the sync folder.
- All seven [sync steps](../architecture/data-and-sync.md#sync-steps), and the [install ID](../architecture/data-and-sync.md#install-id).
- Settings with its Sync screen.
- On Home: Choose Sync Folder, "Waiting for your decks", and the notices about stopped sync, a needed update, and progress that is only on this iPhone.
- The ["Two devices agree"](../software-architecture.md#testing) test.

## Out of scope

- Sync between two real devices, and the owner's tests on the iPhone. Both are [exempt](phase-1.md#exempt).
- The sync line on Today, "Files not ready" with Import Again and Delete, deleting decks, and the deleted screen (P1-M14). Until then, the Sync screen only counts files that are waiting.
- The other Settings rows (P1-M14 to P1-M16), and the notice about the app's expiry (P1-M16).
- The iPad layout (P1-M13). Until then, the iPad shows the iPhone's screens.
- Replacing a damaged deck file in the sync folder with a good copy from another device.
- Sync while the app is closed.

## Completion checklist

- [x] "Two devices agree" passes (`TwoDevicesTests`, 20 random histories): two libraries share a folder, study offline, import, rename and replace decks, then show the same decks, cards, schedules and settings.
- [x] Sync can be stopped after any step and repeated. No entry is lost or counted twice (`TwoDevicesTests`).
- [x] An app update keeps every log entry, and a rebuild of the tables keeps the install ID and the sync folder (`StoreTests`).
- [x] A file that is waiting is never treated as deleted, and sync never waits for a download.
- [x] A deck file is deleted from the sync folder only after its `remove` entry has arrived and its replacement is on this device (`SyncPackagesTests`).
- [x] Picking a new, a familiar and another device's folder each gives a complete folder without repeated lines (`SyncEntriesTests`).
- [x] Studying continues during sync, without a folder and after access is lost. The card on screen does not change.
- [x] Every line of the [Sync screen](../ux/messages.md#sync-and-settings) and every Home notice in scope has a test for when it appears (`SyncModelTests`).
- [x] Settings, Sync and the Home notices were reviewed in the simulator in light mode, dark mode and at the largest text size. See [Reviewed in the simulator](#reviewed-in-the-simulator).
- Exempt, not tested: on the owner's iPhone with a folder in iCloud Drive, the first sync, a sync after leaving the app during study, and access after a restart. See [Exempt](phase-1.md#exempt).
- [x] `make check SIMULATOR='iPhone 17'` passed with 227 package tests and 52 app tests, and the affected docs are up to date.

## Reviewed in the simulator

On 2026-12-26, with the iOS folder picker and a folder under On My iPhone:

| Seen | Light, normal text | Dark, largest text |
|---|---|---|
| Home, "Your progress is only on this iPhone" | Yes | No, but it is the same view as the next one |
| Home, "Sync has stopped", after the folder was put in the trash | Dark, normal text | Yes, with and without decks |
| Home without decks, and "Waiting for your decks" | Yes | Yes |
| The sheet before the folder picker | Yes | Yes |
| Settings, and Sync | Yes | Yes |

"Update Deck Smash" was not seen, only tested. It is the same view as the other notices.

The review found three faults at the largest text size, all fixed: the buttons of the sheet covered its text, the empty screen covered the notice, and the notice's button was not aligned.

A second simulator with a copy of the log files showed "3 files are still coming from iCloud". After the deck files were copied too, it showed the same decks and numbers as the first one within 45 seconds, without a tap.
