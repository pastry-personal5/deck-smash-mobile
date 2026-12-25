# Messages

Status: In review

Every empty screen, notice, question and error in Deck Smash, with its exact wording. Part of the [UX design](../ux-design.md). Written 2026-12-25.

## Rules

- Say what happened, then what to do. No error codes and no blame.
- **Alerts are only for two things:** a choice that removes something, and a failure to save. Everything else is shown in place and never blocks studying.
- Buttons name their action: "Remove", not "Yes".
- Text in *italics* is filled in by the app. Dates and times follow the device's region.
- "iPhone" becomes "iPad" on an iPad.

## Home

**Empty screen**

> **No decks yet**
> Import Anki decks, or choose the folder you already use on another device.
> [Import Decks] [Choose Sync Folder]

**Notices** appear at the top of Home. If several apply, they are shown in this order. None can be closed; each goes away when its cause does.

| When | Text | Button |
|---|---|---|
| Two days or less before the app expires | **Deck Smash stops opening on *Fri 1 Jan*.** Install it again from Xcode, over this one. Do not delete it first. | None |
| Access to the sync folder is lost | **Sync has stopped.** Choose your sync folder again. You can keep studying. | Choose Folder |
| Another device wrote entries this version does not know | **Update Deck Smash on this iPhone.** Some changes from another device are waiting for a newer version. | None |
| There are decks but no sync folder | **Your progress is only on this iPhone.** Choose a folder in iCloud Drive to keep a copy and to sync. | Choose Folder |

**Sync line**, under today's counts:

| When | Text |
|---|---|
| Working | Syncing… |
| Finished | Synced at *19:42*, or Synced on *24 Dec* |
| Files not downloaded yet | Waiting for *2* files from iCloud |
| No room for files | Not enough space for *3* files from iCloud |
| No folder picked | Nothing; the notice says it |

**Files on their way**, listed under the decks:

| When | Text | On tap |
|---|---|---|
| Not downloaded yet | *unit11.apkg*: waiting for iCloud | Import Again, Remove |
| Content does not match its name | *unit11.apkg*: damaged in the sync folder | Import Again, Remove |

**iPad, before study starts**, beside the list:

| When | Text |
|---|---|
| Cards left | *65* cards left today |
| Nothing left | Nothing left today |
| No decks | Import a deck to begin |

## Import

**Files that are refused.** Each is named, with one reason:

| Cause | Text |
|---|---|
| Broken ZIP or database | This file is damaged. |
| Not a deck | This is not an Anki deck. |
| Unknown package version | This deck was made by a newer version of Anki. In Anki, export it with "Support older Anki versions" on. |
| Over a size limit | This deck is too large. |
| Storage is full | There is not enough space. Free *40 MB* on this iPhone. |

If every file is refused, the only button is Close.

**Notes on a deck**

| When | Text |
|---|---|
| New | *71* cards, new |
| Updates a deck | *71* cards, updates your deck. Progress stays. |
| Same file as before | Already imported. Nothing changes. |
| Removed earlier | *71* cards. Your earlier progress comes back. |
| Contains progress from Anki | Progress from Anki is not used. |
| Unsupported features | *32* cards use *typed answers*, which Deck Smash cannot show. The rest of each card is shown. |

**Question about a renamed deck**

> Shares *68* of *71* notes with *book-unit11-english-to-korean*. Is it the same deck, renamed?
> [Same Deck] [Different Deck]

Under the choice, one line says what follows:

| Choice | Text |
|---|---|
| Same Deck | Progress moves to the new name. |
| Different Deck | All its cards start as new. |

**Saving fails** (alert)

> **The decks were not imported.**
> Deck Smash could not save to this iPhone. Free some space, then try again.
> [OK]

## Study

**Line above a card.** Tapping it lists the names.

| When | Text |
|---|---|
| Missing media | Missing: *1 sound, 2 images* |
| Unsupported feature | Not shown: *typed answer* |

**A grade cannot be saved** (alert). The card stays on screen with its answer.

> **Your grade was not saved.**
> Deck Smash could not save to this iPhone. Free some space, then grade the card again.
> [OK]

**Undo cannot be saved** (alert)

> **The last grade was not undone.**
> Deck Smash could not save to this iPhone. Free some space, then try again.
> [OK]

**Nothing left**

> **Done for today**
> *62* cards studied
> Tomorrow: *58* reviews and up to *20* new cards

## Removing a deck

Alert after Remove Deck:

> **Remove "*book-unit11-english-to-korean*"?**
> It is removed from all your devices. Your progress is kept, and importing the deck again brings it back.
> [Cancel] [Remove]

| When | Difference |
|---|---|
| No sync folder | The first sentence is left out |
| The file holds other decks | Adds: *3* other decks from the same file are removed too. Their names are in the deck details behind the alert |
| Saving fails | A second alert: **The deck was not removed.** Deck Smash could not save to this iPhone. Free some space, then try again. |

## Sync and settings

**Before the folder picker opens**

> **Choose a folder in iCloud Drive**
> Create one, such as "Deck Smash", or pick the one you already use. Choose the same folder on every device.
> [Choose Folder] [Cancel]

**Settings**

| When | Text |
|---|---|
| Always, under Sync | iCloud Drive copies the files to your other devices. This can take a few minutes. |
| Lines that cannot be read | *3* entries in the sync folder cannot be read. They were skipped. |

**A setting cannot be saved** (alert). The old value stays.

> **The setting was not changed.**
> Deck Smash could not save to this iPhone. Free some space, then try again.
> [OK]

Losing the folder, waiting files and missing space use the same words as on [Home](#home).

## Notifications

| When | Title | Text |
|---|---|---|
| Daily reminder | Time to study | Your cards are ready. |
| Two days before the app expires | Deck Smash stops opening on *Friday* | Install it again from Xcode, over this one. Do not delete it first. |

The app asks for permission only when the user turns on the daily reminder. Without permission, the expiry warning appears only on Home.

If notifications are turned off in iOS, the reminder setting shows:

> Notifications are off for Deck Smash.
> [Open iPhone Settings]
