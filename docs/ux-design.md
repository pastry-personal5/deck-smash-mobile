# UX design

Status: In review

What each screen of Deck Smash shows and does, on iPhone and iPad. Written 2026-12-25. The exact wording of every message is on its own page: [Messages](ux/messages.md). How the app is built is in the [software architecture](software-architecture.md).

## Overview

- **Made for studying on the move with one hand.** Every button used during study sits at the bottom of the screen.
- **Two main screens: Home and Study.** Import, deck details and Settings open on top of them and close again.
- **One design for both devices.** On iPad, Home is a list beside the card.
- **Standard iOS look.** System fonts, colours and controls, with one accent colour. The app is in English only.

## Screens and flow

```mermaid
flowchart LR
    Home -->|Study| Card["Study"]
    Card -->|Back, or nothing left| Home
    Home -->|"+"| Import["Import preview"]
    Files["Files or AirDrop"] -->|open a deck file| Import
    Home -->|tap a deck| Details["Deck details"]
    Home -->|gear| Settings
```

Import preview, Deck details and Settings are sheets. Opening one stops the audio. Closing it returns to the same place, even in the middle of a card.

## Home

```text
+--------------------------------------+
| Deck Smash                [+] [gear] |
|                                      |
| (a notice, only when needed)         |
|                                      |
| 65 cards left today                  |
| 45 review, 20 new                    |
| Synced at 19:42                      |
|                                      |
| Decks                                |
| book-unit11-english-to-korean        |
|   40 of 71 started                   |
| book-unit11-korean-to-english        |
|   38 of 71 started                   |
| book-unit12-english-to-korean        |
|   0 of 88 started                    |
|                                      |
| [              Study               ] |
+--------------------------------------+
```

- **Study** stays at the bottom while the list scrolls. It is dimmed when nothing is left today.
- **Cards left** is the number of cards the [queue](software-architecture.md#domain) would still show today. Cards being learned appear as a third number when there are any.
- **Decks** are in study order, by the numbers in their names. Names are shown in full, on two lines if needed, because the owner's names differ only in the middle and at the end.
- **Tapping a deck opens its details.** It does not study that deck alone, because every deck is always studied.
- **Pulling the list down syncs.** So does a button in Settings.
- **Files still on their way** from iCloud are listed under the decks.

## Study

The sample card is made up. It is not from the owner's decks.

```text
Question                                 Answer
+-----------------------------------+    +-----------------------------------+
| <                         60 left |    | <                         60 left |
|                                   |    |                                   |
|              lantern              |    | n.                                |
|            /ˈlæntərn/             |    | (Korean meaning) (>)              |
|                (>)                |    | a light with a handle and a       |
|                                   |    | clear cover                       |
|                                   |    | (Korean example) (>)              |
|                                   |    | She hung a lantern by the         |
|                                   |    | door. (>)                         |
|                                   |    |                                   |
|                                   |    | lantern · /ˈlæntərn/              |
|                                   |    |                                   |
| Undo         Stop                 |    | Undo      Stop 2 of 3      Ask AI |
| [          Show Answer          ] |    | [ Again][ Hard ][ Good ][ Easy  ] |
|                                   |    |   1 min   6 min  10 min   8 days  |
+-----------------------------------+    +-----------------------------------+
```

### Showing and grading

- **Show Answer** covers the full width. The four grades then take its place.
- **All four grades look the same.** Each shows when the card would come back.
- **Tapping the card itself does nothing**, except on its play buttons, links and hints. A stray touch while scrolling cannot reveal or grade anything.
- **After a grade, the next card appears at once.** Nothing slides or flips.
- **A long answer scrolls behind the buttons**, and its last line can always be scrolled clear of them. The longest answers in the owner's decks have 637 characters, or 10 clips. A typical one has about 260 characters and 3 or 4 clips.
- **A card opens at the top.** If a deck marks where its answer starts with `id=answer`, the card opens there, [as in Anki](https://docs.ankiweb.net/manual/templates/styling.md).

### The row above the buttons

| Button | Does |
|---|---|
| **Undo** | Takes back the last grade and shows that card again with its answer, silently, ready for a new grade. Tapping again goes back further, within this session |
| **Replay / Stop** | Plays all sounds on this side again, in order. While sound plays, it stops it and shows which clip is playing |
| **Ask AI** | Opens a menu of the user's [prompt templates](research/ai-prompts.md). Only with the answer, because a prompt would reveal the word on Korean to English cards. Hidden until there is a template |

A button that is missing leaves its place empty, so the others never move.

### Audio

- Sound starts by itself when the question appears and again when the answer appears, unless the deck turns autoplay off.
- It plays **even when the iPhone is on silent**, also through the speaker.
- The next step always stops it: showing the answer, grading, undo, or leaving the card.
- A play button inside the card plays only that clip.
- **Unplugging headphones stops it**, [as Apple asks](https://developer.apple.com/documentation/avfaudio/responding-to-audio-route-changes). The next card plays through the speaker.
- A phone call or leaving the app stops it. It does not start again by itself.
- Music or a podcast in another app pauses when the first clip plays, and can continue after study. Apple advises [lowering other sound only for a few seconds](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/duckothers), and answers run about 15.

### Leaving and finishing

- **Stop at any time.** Every grade is saved when it is given. There is no fixed session length.
- **Coming back to the app shows the same card** on the same side. If iOS closed the app in the meantime, it opens on Home.
- **Sync never changes the card on screen.** New information counts from the next card.

When nothing is left:

```text
+--------------------------------------+
| <                                    |
|                                      |
|            Done for today            |
|           62 cards studied           |
|                                      |
|   Tomorrow: 58 reviews and up to     |
|             20 new cards             |
|                                      |
| Undo                                 |
| [               Done               ] |
+--------------------------------------+
```

Undo stays here, because the last grade can be wrong too. A new day starts at 04:00.

## iPad

```text
+------------------------+-----------------------------------------------+
| Deck Smash  [+] [gear] | [hide list]                           60 left |
|                        |                                               |
| 60 cards left today    |                    lantern                    |
| 42 review, 18 new      |                  /ˈlæntərn/                   |
| Synced at 19:42        |                      (>)                      |
|                        |                                               |
| Decks                  |                                               |
| book-unit11-english-   |                                               |
| to-korean              |                                               |
|   40 of 71 started     |                                               |
| book-unit11-korean-    |                                               |
| to-english             |                                               |
|   38 of 71 started     |     Undo           Stop                       |
|                        |     [            Show Answer            ]     |
| [       Study        ] |                                               |
+------------------------+-----------------------------------------------+
```

- **The list is the Home screen**, and can be hidden to give the card the full width. It stays beside the card in both orientations.
- **Study starts only with the Study button**, so opening the app is silent. Until then, the right side says how many cards are left. During study the button is dimmed.
- **The card and its buttons keep a readable width** in the middle. The owner's decks already limit their own text width.
- **A narrow window** shows one screen at a time, exactly like the iPhone.
- **There is no Back button**, because Home is already visible.

The iPhone app stays upright and does not turn sideways.

## Import preview

Opened with **+**, which allows several files at once, or by opening a deck file from Files or AirDrop. While files are read it shows "Reading 3 of 20" and Cancel.

```text
+--------------------------------------+
| Cancel       Import Decks     Import |
|                                      |
| 20 decks, 1,704 cards                |
|                                      |
| Needs an answer                      |
| book-unit-11-english-to-korean       |
|   Shares 68 of 71 notes with         |
|   book-unit11-english-to-korean.     |
|   Is it the same deck, renamed?      |
|   [ Same Deck ]   [ Different Deck ] |
|                                      |
| Can't be imported                    |
| unit13.apkg                          |
|   This file is damaged.              |
|                                      |
| Decks                                |
| book-unit12-english-to-korean        |
|   88 cards, new                      |
| book-unit21-english-to-korean        |
|   91 cards, updates your deck        |
+--------------------------------------+
```

- **Nothing is saved until Import.** Cancel leaves everything as it was.
- **Import is dimmed until every rename question has an answer.** A rename is recorded for good, so the app does not guess.
- **Problems come first**, above the ordinary decks. Good files can be imported even if others are refused.
- **Each deck says what is unusual about it**: new or updating, unsupported features, or progress from Anki that will not be used.
- After Import the sheet closes and the decks are on Home. There is no success message.

## Deck details

```text
+--------------------------------------+
|                                Close |
| book-unit11-english-to-korean        |
|                                      |
| Cards           71                   |
| Started         40                   |
| Imported        25 Dec 2026          |
| File            unit11.apkg          |
|                                      |
| Also in this file                    |
|   (other decks removed with it)      |
|                                      |
| Remove Deck                          |
+--------------------------------------+
```

- **Also in this file** appears only if removing this deck removes others too. It names all of them.
- **Remove Deck** asks once more. Progress is always kept, and importing the deck again brings it back.
- If the removed deck owns the card on screen, the next card takes its place.

## Settings

```text
+--------------------------------------+
| Settings                       Close |
|                                      |
| Study                                |
| New cards a day                   20 |
|   Across all decks                   |
| Daily reminder                  [on] |
| Time                           08:00 |
|   Only on this iPhone                |
|                                      |
| Sync                                 |
| Folder                    Deck Smash |
| Last sync                      19:42 |
| Sync Now                             |
| Change Folder                        |
|                                      |
| About                                |
| Version                          1.0 |
| Works until              1 Jan 2027  |
+--------------------------------------+
```

- **New cards a day** takes a whole number from 0 to 999 and applies at once. 0 stops new cards.
- **Daily reminder** is off at first. Turning it on asks for permission to send notifications. It is skipped on a day when this device has nothing left to study.
- **Works until** is the date when the [weekly install](research/publishing.md#cost) ends.
- **AI apps, templates and the word field** get a section here when that feature is planned.

## First use

1. **Home is empty** and offers two buttons: Import Decks and Choose Sync Folder. The second is for a device that joins later, because the folder brings all decks and progress.
2. **After the first import**, a notice on Home says that progress is only on this device, until a sync folder is picked.
3. **Choosing a folder** first explains what to pick, then opens the iOS folder picker.

Nothing else is asked at the start.

## How cards look

The owner's 20 decks set no colours at all and a fixed text size of 20 pixels. The app therefore supplies these defaults. A deck's own styling comes after them and wins.

| Part | Rule |
|---|---|
| **Colours** | System text and background colours, in light and dark mode |
| **Decks with their own colours** | In dark mode, cards carry [Anki's `nightMode` class](https://docs.ankiweb.net/manual/templates/styling.md). A deck that sets colours but has no `nightMode` rules is shown on a light page, so that black text never lands on black |
| **Text size** | The deck's sizes at the normal iOS setting. They grow with the user's setting, up to double |
| **Play buttons** | Replace each `[sound:…]` tag. They use Anki's class name `replay-button`, which the owner's decks already style |
| **Images** | Never wider than the screen |
| **Something missing** | One line above the card says what. Tapping it shows the names |

**One thing the app cannot fix:** answers in the English to Korean decks do not repeat the question at the top. The word is named only in the last line, which is off the screen at first on a long answer. Changing that belongs in ai-anki-deck-creator.

## Accessibility

- **Touch size:** buttons are at least 44 by 44 points, [Apple's standard size](https://developer.apple.com/design/human-interface-guidelines/accessibility). Play buttons inside a card are at least 28 by 28, Apple's minimum, because lines of text are close together.
- **Large text:** the app's own text grows with the iOS setting, and cards grow up to double. At the largest sizes the grades become two rows of two, and the row above them shows only icons.
- **VoiceOver:** sounds do not start by themselves, because the voice and the clip would talk over each other. Replay plays them. After Show Answer, reading starts at the answer.
- **Spoken names say everything:** "Good, back in 10 minutes", "Play sound 2 of 3".
- **Never colour alone:** every state also has words or an icon.
- **Motion:** there is no animation to turn off in Study.

## Decisions

| Choice | Instead of | Cost | Who |
|---|---|---|---|
| One home screen | Opening straight into a card, or tabs | One tap to start | Owner |
| Four grade buttons, no swipes | Two buttons, or swiping to grade | None for one hand; the buttons are within reach | Owner |
| One Ask AI menu | A button for each template | Two taps instead of one | Owner |
| Sound plays on silent | Following silent mode | The iPhone can speak out loud on a bus | Owner |
| English only | Korean, or both | None found | Owner |
| Deck list beside the card on iPad | One centred column | The list has little use during study, so it can be hidden | Owner |
| No prototype in this milestone | Trying three screens in the simulator | Problems with how cards look appear during coding | Owner |
| **Study button at the bottom of Home** | Under the counts at the top, as first described | Covers a little of the deck list | Proposed |
| Undo shows the answer again | Going back to the question | The user cannot test themselves again, but a wrong tap is fixed faster | Proposed |
| Undo works several times | Only once | None found; each undo is its own log entry | Proposed |
| Other apps' sound pauses | Playing on quietly underneath | Music stops while studying | Proposed |
| iPhone stays upright | Turning sideways | No wide view of long answers | Proposed |

## What this changes in the architecture

To be added there once this page is approved:

- `CardRenderer` adds the page defaults from [How cards look](#how-cards-look).
- `StudySession` also gives the number of cards left and tomorrow's counts.
- The `ImportDeck` preview also reports files already imported, and progress that will be ignored.

## To check once coding starts

Nothing on this page has been tried on a device or in the simulator. Check first, in this order:

1. A real card in the web view, in light mode, dark mode and the largest text size.
2. The longest answer: does its last line scroll clear of the buttons?
3. Opening a card at `id=answer` with JavaScript off.
4. Whether play buttons in neighbouring lines are easy to hit.
5. Whether the app can tell that a picked folder is really in iCloud Drive. Until then, only the [explanation](ux/messages.md#sync-and-settings) guides the user.

These come on top of the [checks that need an iPhone](research/research-items.md#still-open).

## Left out

App icon, custom branding, statistics, card editing, widgets, keyboard shortcuts, and a layout made for iPhone Duo.
