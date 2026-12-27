# Messages

Status: Done

Every empty screen, notice, question and error in Deck Smash, with its exact wording. Part of the [UX design](../ux-design.md). The words follow the [UX terms](../ux-terms.md). Written 2026-12-25.

## Rules

- Say what happened, then what to do. No error codes and no blame.
- **Alerts are only for two things:** a choice that deletes something, and a failure to save. Everything else is shown in place and never blocks studying.
- Buttons name their action: "Delete", not "Yes".
- Text in *italics* is filled in by the app. Dates and times follow the device's region.
- "iPhone" becomes "iPad" on an iPad.
- Words follow the number: "1 card", "2 cards".

## Startup

A full screen in place of Home, when the app cannot open its data.

| When | Text | Button |
|---|---|---|
| Damaged database | **Deck Smash cannot read its data.** You can start again with an empty app. The damaged data is kept on this iPhone. | Start Fresh |
| Database from a newer app | **Update Deck Smash on this iPhone.** Its data was saved by a newer version. | None |
| Storage is full | **Deck Smash cannot open its data.** Free some space on this iPhone, then try again. | Try Again |
| Anything else | **Deck Smash cannot open its data.** Try again, or restart this iPhone. | Try Again |

## Home

**Empty screen**

> **No decks yet**
> Import Anki decks, or choose the folder you already use on another device.
> [Import Decks] [Choose Sync Folder]

If a folder is chosen but its decks have not arrived yet:

> **Waiting for your decks**
> *20* files are still coming from iCloud. Keep the app open.

**Notices** appear at the top of Home. If several apply, they are shown in this order. None can be closed; each goes away when its cause does.

| When | Text | Button |
|---|---|---|
| Access to the sync folder is lost | **Sync has stopped.** Choose your sync folder again. You can keep studying. | Choose Sync Folder |
| Another device wrote entries this version does not know | **Update Deck Smash on this iPhone.** Some changes from another device are waiting for a newer version. | None |
| There are decks but no sync folder | **Your progress is only on this iPhone.** Choose a folder in iCloud Drive to keep a copy and to sync. | Choose Sync Folder |

**In a wide window, before a deck is tapped**, beside the list:

| When | Text |
|---|---|
| There are decks | Choose a deck to study |
| No decks | Import a deck to begin |
| No decks yet, and deck files are still waiting for iCloud | Nothing. "Import a deck to begin" would contradict "Waiting for your decks" in the list |

## Today

| When | Text |
|---|---|
| Cards left | *65* cards left today, then New: *20*, Learning: *0* and Due: *45*, each on its own line |
| Nothing left | Nothing left today, without the three numbers |
| No decks | No decks yet. [Import Decks] |

**Sync line**, the last line. Only the first that applies:

| When | Text |
|---|---|
| Working | Syncing… |
| Folder access lost | Sync has stopped |
| No folder picked | Not synced. Choose a sync folder in Settings, under Sync |
| No room for files | Not enough space for *3* files from iCloud |
| Files not downloaded yet | Waiting for *2* files from iCloud |
| Sync failed | Sync did not finish. Deck Smash will try again. |
| Before the first sync | Not synced yet |
| Finished | Synced at *19:42*, or Synced on *24 Dec* |

## Import

**Files that are refused.** Each is named, with one reason:

| Cause | Text |
|---|---|
| Broken ZIP or database | This file is damaged. |
| Not a deck | This is not an Anki deck. |
| Unknown package version | This deck was made by a newer version of Anki. In Anki, export it with "Support older Anki versions" on. |
| Over a size limit | This deck is too large. |
| Storage is full | There is not enough space. Free *40 MB* on this iPhone. |
| iOS cannot open the file, for example because it is still in iCloud | This file could not be opened. Try again. |

If every file is refused or already imported, the only button is Cancel.

**Lines under a deck**

| When | Text |
|---|---|
| New | *71* cards, new |
| Updates a deck | *71* cards, updates your deck. Progress stays. |
| Same file as before | Already imported. Nothing changes. |
| Same file as before, but it is missing on this device, for example after a backup is restored | *71* cards. Restores the missing file. |
| The file uses an old name of the deck | Named *book-unit11* in this file. |
| Deleted earlier | *71* cards. Your earlier progress comes back. |
| Contains progress from Anki | Progress from Anki is not used. |
| Unsupported features | *32* cards use *typed answers*, which Deck Smash cannot show. The rest of each card is shown. One line for each [feature](#unsupported-features) |
| Scripts | *500* cards use scripts, which Deck Smash cannot run. |

**Question about a renamed deck**

> Shares *68* of *71* notes with *book-unit11-english-to-korean*. Is it the same deck, renamed?
> [Same Deck] [Different Deck]

Under the choice, one line says what follows:

| Choice | Text |
|---|---|
| Same Deck | Progress moves to the new name. |
| Different Deck | All its cards start as new. If a deleted deck had this name: Your earlier progress comes back. |

**Saving fails** (alert)

> **The decks were not imported.**
> Deck Smash could not save to this iPhone. Free some space, then try again.
> [OK]

## Ready

When the deck has nothing left, below the numbers, with Study Now dimmed:

> This deck is done for today. Tomorrow: *8* due and up to *20* new.

The second sentence is the [next cards](#next-cards) line.

## Next cards

One line on Ready and on the done screen says when this deck has cards again.

| What comes next | Text |
|---|---|
| Due and new cards tomorrow | Tomorrow: *8* due and up to *20* new |
| Only due cards tomorrow | Tomorrow: *8* due |
| Only new cards tomorrow | Tomorrow: up to *20* new |
| Nothing tomorrow | Next cards: *Fri 1 Jan*, with the year if it is 12 months or more away |
| Nothing at all, because only new cards are left and the daily limit is 0 | None, only the line below |

If the deck still has new cards, a second line can follow:

| When | Text |
|---|---|
| The daily limit is used up | Today's *20* new cards are used up. With a limit of 1: Today's new card is used up. |
| The daily limit is 0 | New cards are off. Turn them on in Settings, under New Cards. |

## Study

**Card warning**, one line above the card. Tapping it lists the names.

| When | Text |
|---|---|
| Missing media | Missing: *1 clip, 2 images* |
| Unsupported feature | Not shown: *typed answer* |

### Ask AI

- When a prompt is copied: "Too long for a link. The prompt was copied, so paste it in ChatGPT."

### Unsupported features

The same names are used in the import preview and in the card warning.

| Feature | Import preview | Card warning | What the card shows |
|---|---|---|---|
| `{{type:…}}` | typed answers | typed answer | Nothing in its place |
| `{{tts …}}` | spoken text | spoken text | Nothing in its place |
| `furigana:`, `kana:`, `kanji:` | furigana | furigana | The raw text |
| MathJax | maths | maths | The raw text |
| `[latex]` | LaTeX | LaTeX | The raw text |
| Image occlusion | image occlusion | image occlusion | The image without its masks, if the note has one |
| `{{Tags}}` | tags | tags | Nothing in its place |
| Any other filter | unknown filters | unknown filter | The field without the filter |
| Unknown field, or a condition that is not closed | broken templates | broken template | Whatever can be filled in |
| More than 5 million characters on one side | very long text | very long text | The text up to the limit |

**A grade cannot be saved** (alert). The card stays on screen with its answer.

> **Your grade was not saved.**
> Deck Smash could not save to this iPhone. Free some space, then grade the card again.
> [OK]

**Nothing left in this deck** (the done screen)

> **This deck is done for today**
> *62* cards studied
> Tomorrow: *8* due and up to *20* new
> [Go Back Home]

The last line of text is the [next cards](#next-cards) line. In a wide window, beside the list, there is no button.

**The deck was deleted on another device** (the deleted screen, during study or on Ready)

> **This deck was deleted**
> It was deleted on another device. Your progress is kept, and importing the deck again brings it back.
> [Go Back Home]

In a wide window, beside the list, there is no button.

## Problems

| Problem | Title | Below it |
|---|---|---|
| Two days or less before the app expires, always first | Deck Smash stops opening on *Sat 2 Jan at 00:30* | Install it again with make install, over this one. Do not delete it first. |
| The deck file is not on this device | *1* deck file missing | *71* cards without images and sound. Import it again. |
| The same, and its cards are [hidden](../architecture/data-and-sync.md) until the file is back | *1* deck file missing | Its cards are missing too. Import it again. |
| iOS cannot play a clip | *12* clips cannot be played (*.opus*) | *24* cards affected. In Anki, replace them with MP3, then import the deck again. |
| The deck file does not hold a clip or image | *2* clips missing, *1* image missing | *2* cards affected. The deck file does not hold them. In Anki, add them, then import the deck again. |
| An image has a web address | *1* image on the web | *2* cards affected. Cards cannot use the internet. In Anki, add it to the deck, then import it again. |
| An [unsupported feature](#unsupported-features) | *Typed answers* | *32* cards affected. Deck Smash cannot show this. The rest of each card is shown. |

On iPad, the expiry message uses `make install-ipad`.

Under an open entry: "In these decks" and "Files", each with its names.

| When | Text |
|---|---|
| Button that starts a check | Check Decks |
| A check is running, in place of the button | Checking your decks… |
| Above the results, before the first check | Your decks have not been checked yet. |
| Above the results, after a check | Last checked *19:42*, or the date if it was not today |
| The check found nothing, and the app does not expire soon | **No problems.** Everything in your decks can be shown and played. |

## Manage Decks

**Empty screen**

> **No decks yet**
> [Import Decks]

**Files not ready**, listed under the decks with that heading. Import Again opens the iOS file picker.

| When | Text | On tap |
|---|---|---|
| Refused, or its content does not match its name | *unit11.apkg*: damaged in the sync folder | Import Again, Delete |
| No room on this device | *unit11.apkg*: not enough space | Import Again, Delete |
| No sync folder, or sync has stopped | *unit11.apkg*: missing on this iPhone | Import Again, Delete |
| Not downloaded yet | *unit11.apkg*: waiting for iCloud | Import Again, Delete |

**Deleting** (alert), from Manage Decks or Deck Details:

> **Delete *2* decks?**
> They are deleted from all your devices. Your progress is kept, and importing the decks again brings them back.
> [Cancel] [Delete]

| When | Difference |
|---|---|
| One deck | **Delete "*book-unit11-english-to-korean*"?** It is deleted from all your devices. Your progress is kept, and importing the deck again brings it back. |
| A file that is not ready, with no known decks | **Delete "*unit11.apkg*"?** The text is the one for a deck |
| A replacement that has not arrived is deleted too | One more sentence before "Your progress is kept": A newer file that has not arrived yet is deleted too. |
| More decks or files have joined since the question | Nothing is deleted yet. The question is asked again |
| No sync folder | The first sentence is left out |
| From Deck Details, and the file holds other decks | The title counts them all, and their names are on the screen behind the alert |
| Saving fails | A second alert: **Nothing was deleted.** Deck Smash could not save to this iPhone. Free some space, then try again. |

## Study sync

Done, Home and Ready show active sync and any applicable action. During Study, only the title appears. The panel disappears after a successful sync. Home uses its existing notice when a folder is needed.

| Title | Detail | Action |
|---|---|---|
| Syncing… | Progress indicator | |
| Waiting to sync | Your study progress is saved on this device. | |
| Sync did not finish | Your study progress is saved on this device. | Retry |
| Sync folder needed | Your study progress is saved on this device. | Choose Sync Folder |

## Sync and settings

**Before the folder picker opens** (a sheet)

> **Choose a folder in iCloud Drive**
> Create one, such as "Deck Smash", or pick the one you already use. Choose the same folder on every device.
> [Choose Sync Folder] [Cancel]

**Sync screen**

| When | Text |
|---|---|
| The folder is in iCloud Drive, or none is picked | iCloud Drive copies the files to your other devices. This can take a few minutes. |
| The folder is not in iCloud Drive | This folder is not in iCloud Drive, so other devices cannot see it. |
| Sync failed, but not because access was lost | Sync did not finish. Deck Smash will try again. |
| Lines that cannot be read | *3* entries in the sync folder cannot be read. They were skipped. |

**New Cards screen**, under the heading "Daily limit". One text for the current choice, with the saved number:

| Choice | Text |
|---|---|
| Per deck | Each deck gives up to *20* new cards a day. |
| All decks together | All decks together give up to *20* new cards a day. |
| Either, with a limit of 0 | New cards are off. |

With a limit of 1, they say "1 new card".

**Sound screen**, under the heading "Other apps during study". One text for each choice:

| Choice | Text |
|---|---|
| Pause everything | Music, podcasts and videos pause when you tap Study Now. Most continue when you leave study. |
| Lower music, pause talk | Music gets quieter. Podcasts and audiobooks pause. Both return when you leave study. |
| Lower everything | Music and podcasts get quieter until you leave study. |
| Leave alone | Other apps play on at their own volume. |

Always, below it: Background Sounds have their own settings in iOS, under Accessibility, Audio & Visual.

**About screen:** Version, and "Works until" with the day and time, such as *Sat 2 Jan at 00:30*. Without a known date, only the version.

**A setting cannot be saved** (alert). The old value stays.

> **The setting was not changed.**
> Deck Smash could not save to this iPhone. Free some space, then try again.
> [OK]

The last sync, on the Sync screen and in its Settings row, uses the same words as the sync line on [Today](#today). The row shortens them to the time or date, "Stopped" or "Not set up". While sync is working or waiting, the row keeps the last time. Before the first sync has finished, both say "Not yet".

## Notifications

| When | Title | Text |
|---|---|---|
| Daily reminder | Time to study | Your cards are ready. |
| Two days before the app expires | Deck Smash stops opening soon | It works until *Sat 2 Jan at 00:30*. Run make install. Do not delete it first. |

On iPad, the expiry notification uses `make install-ipad`.

The app asks for permission only when the user turns on the daily reminder. Without permission, the expiry warning appears only in [Problems](#problems). While the app is open, neither notification appears.

The Reminder screen always says: Only on this iPhone.

If notifications are turned off in iOS, the Reminder screen shows:

> Notifications are off for Deck Smash.
> [Open iPhone Settings]
