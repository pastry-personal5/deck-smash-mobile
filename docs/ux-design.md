# UX design

Status: Done

What each screen of Deck Smash shows and does, on iPhone and iPad. Written 2026-12-25. The exact wording of every message is on its own page: [Messages](ux/messages.md). The words used here and in the app are defined in [UX terms](ux-terms.md). How the app is built is in the [software architecture](software-architecture.md).

## Overview

- **Home is the list of decks.** Tapping a deck opens its Ready screen, where Study Now starts it.
- **A side menu leads everywhere else:** Today, Manage Decks, Import, Problems and Settings.
- **Made for studying on the move with one hand.** Study Now, Show Answer and the grades are large and sit at the bottom of the screen.
- **One design for both devices.** On iPad, Home is a list beside the card.
- **Standard iOS look**, with one picture of our own, on the Menu button. The app is in English only.

## Screens and flow

```mermaid
flowchart LR
    Home -->|tap a deck| Ready
    Ready -->|Study Now| Study
    Study -->|Go Back Home| Home
    Home -->|Menu button| Menu["Side menu"]
    Ready -->|Back| Home
    Study -->|Menu button| Menu
    Menu --> Home
    Menu --> Today
    Menu --> Decks["Manage Decks"]
    Menu --> Import
    Menu --> Problems
    Menu --> Settings
    Menu -->|while a card is open| Study
    Decks -->|tap a deck| Details["Deck Details"]
    Settings --> Sub["New Cards, Appearance, Sound, Reminder, Sync, About"]
    Import -->|Choose Files| Preview["Import preview"]
    Files["Files or AirDrop"] -->|open a deck file| Preview
    Preview -->|decks imported| Home
```

**What is at the top left:**

| Button | Where |
|---|---|
| **Menu button** | Home, Study, Today, Manage Decks, Import, Problems and Settings. Home is two taps away from each |
| **Back** | Ready, Deck Details and the five Settings screens |
| **Cancel** | The import preview, and Manage Decks while decks are being selected |

## Home

```text
+--------------------------------------+
| [menu]  Deck Smash                   |
|                                      |
| (a notice, only when needed)         |
|                                      |
| Name               New Learning  Due |
| ------------------------------------ |
| book-unit11-        20     0      33 |
| english-to-korean                    |
| book-unit11-        20     0      12 |
| korean-to-english                    |
| book-unit12-        20     0       0 |
| english-to-korean                    |
| book-unit12-        20     0       0 |
| korean-to-english                    |
+--------------------------------------+
```

- **Tapping a deck opens its [Ready screen](#ready).** There is no Study button on Home.
- **One entry for each deck:** the name, then its three numbers in one row, without words. Above them is one row of headings: Name, New, Learning and Due.
- **The numbers are centred vertically** in the entry, so they sit level with the middle of a two-line name. The text sketches cannot show this.
- **The headings stay in place** while the list scrolls.
- **Deck names are shown in full, on up to two lines**, in normal 17-point text. By measurement on a Mac, two lines have room for about 50 characters on a screen 375 points wide. The owner's longest name has 32. Anything longer than two lines is shortened in the middle, and Ready shows it in full.
- **Order:** by the numbers in the names, so `unit11` comes before `unit-31`.

### The numbers

The same three numbers appear on Home, Ready, Study and Today, always with these names, colours and this order. [UX terms](ux-terms.md#the-three-numbers) says what each one counts.

| Name | Colour | Light mode | Dark mode |
|---|---|---|---|
| **New** | Blue | `#0062CC` | `#4DA3FF` |
| **Learning** | Red | `#C9211E` | `#FF6961` |
| **Due** | Green | `#1A7F37` | `#30D158` |
| Any of them at zero | Grey | `#6C6C70` | `#98989D` |

- **They say what the deck would give you today.** Cards held back because of the other direction are not counted. During study, the card on screen is still counted until it is graded.
- **Size:** 15 points on Home, bold unless zero, each centred under its 11-point heading. 11 points on Study. They grow with the iOS text size, but Home's columns stop growing at `xLarge`, so that two lines have room for a long name.
- **These are not iOS's standard colours.** On white, the standard green has a contrast of only 2.2 to 1, too pale for such small text. All colours above reach at least 4.5 to 1 on white and on black.
- **A highlighted row must not break that.** Its background is no darker than `#F2F2F7` in light mode and no lighter than `#2C2C2E` in dark mode. On the usual iOS grey, `#D1D1D6`, the numbers drop to between 3.3 and 3.8 to 1.
- **The daily limit of new cards** is 20 for each deck at first. [Settings](#settings) can make it one limit for all decks together. New then drops in every deck at once, and becomes a grey 0 everywhere once the limit is used up.
- **Studying one direction can lower the numbers of the other.** Both directions of a word stay on [different days](research/study-experience.md#daily-workload).

## Side menu

```text
+--------------------------------------+
| [close]  Deck Smash                  |
|                                      |
| Home                                 |
| Today                                |
| Manage Decks                         |
| Import                               |
| Study                                |
|                                      |
|                                      |
|                    +------+ +------+ |
|                    | [!]  | |[gear]| |
|                    +------+ +------+ |
+--------------------------------------+
```

| Part | What it is |
|---|---|
| **Menu button** | At the top left of the screen. Three lines, an abstract stack of cards with the top one knocked loose. Drawn at 32 by 32 points, in the one colour that iOS gives toolbar buttons, and easy to hit at 44 by 44 |
| **Side menu** | Slides in from the left and lies over the whole screen, at full width and height. The screen behind stays where it is |
| **Close button** | An X in the place of the Menu button, so one spot opens and closes the menu |
| **Background** | The system background colour at 70%, so 30% of the screen behind shows through, slightly blurred. The owner found 80% with a strong blur not see-through enough. In the worst case, a black area behind it in light mode or a white one in dark mode, the text still has a contrast of 8 to 1. Solid when iOS's Reduce Transparency is on |
| **Problems button** | A warning triangle to the left of the Settings button. Opens [Problems](#problems). A small red dot at its corner says that something is listed there. It never causes a check |
| **Settings button** | A gear floating over the menu at its bottom right, within thumb reach |

- **Each item has the name of the screen it opens.** The current screen is highlighted. Ready counts as Home, and in a [wide window](#ipad) the card does too.
- **Study appears only while a card is open, and only in a narrow window.** It returns to the same card on the same side, silently, for example after a look at Today. It is the last item, so the others never move.
- **In a narrow window, as on the iPhone, going Home closes the card**, and the Study item goes with it. Every grade is already saved. In a [wide window](#ipad), Home shows the card.
- **To close the menu without choosing**, tap the Close button or swipe left anywhere. The swipe needs no reach to the top.
- **Opening the menu during study stops the sound.** Closing it returns to the same card, silently.
- **Swiping in from the left edge also opens it**, because the top left corner is hard to reach with one hand. On a screen with a Back button, that swipe goes back instead, as everywhere in iOS. On a screen with Cancel, it does nothing. In a wide window, it first [shows a hidden list](#ipad).

## Ready

The step between choosing a deck and studying it.

```text
+--------------------------------------+
| <                                    |
|                                      |
| book-unit11-english-to-korean        |
|                                      |
| New:           20                    |
| Learning:       0                    |
| Due:           33                    |
|                                      |
|                                      |
|                                      |
| [            Study Now             ] |
+--------------------------------------+
```

- **Back goes Home.** So does swiping in from the left edge.
- **The deck name is large**, at the top, and shown in full on as many lines as it needs.
- **Study Now** is a large button across the bottom. It opens the first card, and only then does sound start.
- **When all three numbers are 0**, Study Now is dimmed, and a line below the numbers says [when the next cards come](ux/messages.md#next-cards).

## Study

The sample card is made up. It is not from the owner's decks.

```text
Question                                 Answer
+-----------------------------------+    +-----------------------------------+
| [menu]                            |    | [menu]                   [Ask AI] |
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
|            20 + 0 + 33            |    |                                   |
| [          Show Answer          ] |    | [ Again][ Hard ][ Good ][ Easy  ] |
+-----------------------------------+    +-----------------------------------+
```

### Showing and grading

- **The small numbers above Show Answer** are New, Learning and Due for this deck, in their colours. They appear only with the question.
- **Show Answer** covers the full width. The four grades then take its place.
- **All four grades look the same** and show only their names. They are plain glass, not blue like Show Answer.
- **A grade cannot be taken back.** The grades therefore react only from 0.3 seconds after they appear, so that a double tap on Show Answer does not grade the card.
- **Show Answer waits 0.3 seconds too.** It sits where Study Now and the grades were, so a double tap on those would otherwise reveal the next answer.
- **Tapping the card itself does nothing**, except on its play buttons, links and hints. A stray touch while scrolling cannot reveal or grade anything.
- **A long press selects text**, for iOS's Copy, Look Up and Translate. Cards cannot be zoomed.
- **After a grade, the next card appears at once.** Nothing slides or flips.
- **A long card scrolls above the buttons**, never behind them. The longest answers in the owner's decks have 637 characters, or 10 clips. A typical one has about 260 characters and 3 or 4 clips.
- **A card opens at the top.** If a deck marks where its answer starts with `id=answer`, the card opens there, [as in Anki](https://docs.ankiweb.net/manual/templates/styling.md).

### Ask AI

On an answer with a word, the button at the top right opens a menu of [prompt templates](research/ai-prompts.md). Choosing a template shares the prompt with ChatGPT. Safari can submit it immediately. Explain uses selected text when there is a selection. If the prompt is too long, the app copies it and shows a message above the card.

### Sound

- Sound starts by itself when the question appears and again when the answer appears, unless the deck turns autoplay off.
- A clip that iOS cannot play is skipped. [Problems](#problems) names it.
- It plays **even when the iPhone is on silent**, also through the speaker.
- The next step always stops it: showing the answer, grading, opening the side menu, or leaving the card.
- **The play buttons inside the card are the only sound controls.** Each plays its own clip, and stops any other clip of the card.
- **Unplugging headphones stops it**, [as Apple asks](https://developer.apple.com/documentation/avfaudio/responding-to-audio-route-changes). The next card plays through the speaker.
- A phone call or leaving the app stops it. It does not start again by itself.

**Sound from other apps** follows the choice in [Settings, Sound](#settings):

| Choice | Music | Podcasts and audiobooks |
|---|---|---|
| **Pause everything** | Pauses | Pause |
| **Lower music, pause talk** (default) | Quieter | Pause |
| **Lower everything** | Quieter | Quieter |
| **Leave alone** | Plays on | Play on |

- **It lasts for all of study:** from Study Now until the deck is done, the user leaves the Study screen, or the user leaves the app. Coming back to the card applies it again. Opening the side menu changes nothing.
- **Afterwards, other sound returns** to its volume, and paused sound can continue. Not every app does that.
- **iOS decides how much quieter.** We found no way for an app to set the amount.
- **Lowering goes against Apple's advice**, which is to do it [for a few seconds only](https://developer.apple.com/documentation/avfaudio/avaudiosession/categoryoptions-swift.struct/duckothers). In return, music does not jump up and down between cards.
- **Pausing talk works only if the other app tells iOS that it plays speech.** Otherwise it gets quieter, like music.
- **iOS's own [Background Sounds](https://support.apple.com/en-my/guide/iphone/iphb2cfa052c/ios)**, such as rain, follow their own iOS settings, not this one.

### Leaving and finishing

- **Stop at any time.** Every grade is saved when it is given. There is no fixed length.
- **Study never waits.** When only Learning cards are left, they come at once, even if their minutes are not over. The last card can therefore appear twice in a row.
- **Study stays in the chosen deck.** To leave it, open the side menu and choose Home, where the numbers are up to date.
- **Other screens do not end study.** After Today, Manage Decks, Import, Problems or Settings, the Study item in the side menu leads back to the card.
- **Coming back to the app shows the same card** on the same side. If iOS closed the app in the meantime, it opens on Home.
- **Sync never changes the card on screen.** New information counts from the next card. If the deck was deleted on another device, the [deleted screen](#deleted-on-another-device) follows this card.

When the deck has nothing left, the done screen appears:

```text
+--------------------------------------+
| [menu]                               |
|                                      |
|     This deck is done for today      |
|             Syncing…                 |
|                                      |
|           62 cards studied           |
|                                      |
|   Tomorrow: 8 due and up to 20 new   |
|                                      |
| [           Go Back Home           ] |
+--------------------------------------+
```

- **The app never goes Home by itself** after the last card. Go Back Home waits 0.3 seconds, because it sits where the last button was.
- **Cards studied** counts every card of this deck graded today, once each.
- **If nothing comes tomorrow**, the screen names the next due date instead: "Next cards: Fri 1 Jan". The year follows if it is 12 months or more away.
- **A new study day starts at 04:00**, also while the app is open.
- **Sync starts when the deck is done**, as soon as the last grade is saved and the queue is found empty. Done shows [sync progress and any action needed](ux/messages.md#study-sync) while the summary loads. The sync panel disappears on success.
- **Returning Home, closing Study, choosing a deck and tapping Study Now also request sync.** Home and Ready can show details and actions. A compact status in Study leaves navigation and grading available. Progress received during sync applies when the next card is selected.

### Deleted on another device

If the open deck was deleted on another device, this screen appears. During study it takes the place of the next card. On [Ready](#ready) it replaces the screen at once:

```text
+--------------------------------------+
| [menu]                               |
|                                      |
|        This deck was deleted         |
|                                      |
|   It was deleted on another device.  |
|   Your progress is kept, and         |
|   importing the deck again brings    |
|   it back.                           |
|                                      |
| [           Go Back Home           ] |
+--------------------------------------+
```

- **During study, the card on screen stays until it is graded**, and that grade is saved.
- **In a wide window, beside the list, there is no button**, as on the done screen.
- **Ready in a narrow window keeps its Back button** instead of the Menu button.
- **A deck renamed on another device** goes Home instead, without this screen.

## iPad

```text
+-----------------------------------+-----------------------------------------+
| [menu]  Deck Smash                | [hide list]                             |
|                                   |                                         |
| Name            New Learning  Due |                 lantern                 |
| --------------------------------- |               /ˈlæntərn/                |
| book-unit11-     20     0      33 |                   (>)                   |
| english-to-korean                 |                                         |
| book-unit11-     20     0      12 |                                         |
| korean-to-english                 |                                         |
| book-unit12-     20     0       0 |                                         |
| english-to-korean                 |               20 + 0 + 33               |
|                                   |    [          Show Answer          ]    |
+-----------------------------------+-----------------------------------------+
```

This is a **wide window**, one [with room for both](phase-1/milestone-13-ipad-layout-architecture.md#sizes). Every full-screen iPad window is wide, in both orientations.

- **The list is the Home screen**, and can be hidden to give the card the full width. The same button brings it back. It also comes back by itself when no Ready screen and no card is open any more.
- **Tapping a deck shows its Ready screen on the right**, and Study Now replaces that with the card. The deck's row stays highlighted.
- **Tapping a deck during study**, the same one or another, leaves the current card and shows that deck's Ready screen. Grades already given are saved.
- **If a grade is still being saved**, the tap waits for it. If saving fails, the card stays open with its message.
- **After each grade**, the numbers in the list follow.
- **Until a deck is tapped**, the right side asks to choose one. It is [empty while deck files are waiting](ux/messages.md#home).
- **The Menu button is above the list.** When the list is hidden, it moves to the top left of the card.
- **Swiping in from the left edge** on Home and Study shows the list if it is hidden. Otherwise it opens the side menu, also on Ready, which has no Back there.
- **Ready has no Back button** beside the list. In a narrow window it does.
- **The side menu** covers the whole window, as on the iPhone. Today, Manage Decks, Import and Settings fill the window and stop the sound. Going Home shows the same card again, so there is no Study item.
- **Ready, the card and its buttons are at most 700 points wide**, in the middle. The owner's decks already limit their own text width.
- **The done screen has no Go Back Home button**, because the list is already there.
- **A narrow window** shows one screen at a time, exactly like the iPhone, with the Study item. Changing the width keeps the deck, the card and its side.

The iPhone app stays upright and does not turn sideways.

## Manage Decks

```text
Manage Decks                             After tapping Select
+-----------------------------------+    +-----------------------------------+
| [menu]  Manage Decks       Select |    | Cancel      2 selected            |
|                                   |    |                                   |
| book-unit11-english-to-korean   > |    | (x) book-unit11-english-to-korean |
|   71 cards                        |    |     71 cards                      |
| book-unit11-korean-to-english   > |    | (x) book-unit11-korean-to-english |
|   71 cards                        |    |     71 cards                      |
| book-unit12-english-to-korean   > |    | ( ) book-unit12-english-to-korean |
|   88 cards                        |    |     88 cards                      |
|                                   |    |                                   |
| Files not ready                   |    |                                   |
| unit21.apkg: waiting for iCloud   |    | [        Delete 2 Decks         ] |
+-----------------------------------+    +-----------------------------------+
```

- **Tapping a deck opens Deck Details.**
- **Select** lets the user select several decks, then delete them together. The app asks once, and either all of them are deleted or none. Without decks there is no Select.
- **Decks that share a file are selected together**, directly or through another deck, because deleting one deletes the file. The user therefore sees every deck that will go.
- **Progress is always kept.** Importing a deck again brings it back.
- **Files that are not ready** are listed below the decks, each with [its reason](ux/messages.md#manage-decks). Tapping one offers Import Again and Delete. Without decks, only this list is shown.
- **Deleting a file that is not ready** also deletes the decks that wait for it or come from it. They are selected behind the question.
- **After deleting**, Manage Decks stays open with nothing selected. Deck Details goes back to it.

### Deck Details

```text
+--------------------------------------+
| <        Deck Details                |
|                                      |
| book-unit11-english-to-korean        |
|                                      |
| Cards           71                   |
| Started         40                   |
| Imported        25 Dec 2026          |
| File            unit11.apkg          |
|                                      |
| Also in this file                    |
|   (other decks deleted with it)      |
|                                      |
| Delete Deck                          |
+--------------------------------------+
```

- **Also in this file** appears only if there are other decks in it. It names all of them.
- **A deck from several files** lists every file and the date of the latest import. The heading is then "Also in these files".
- **Also deleted with it** names decks that go only because of another deck.
- **Deleting the deck being studied closes its card.** The Study item disappears, and on iPad the right side asks to choose a deck again.

## Import

```text
Import                                   Import preview
+-----------------------------------+    +-----------------------------------+
| [menu]  Import                    |    | Cancel         Import      Import |
|                                   |    |                                   |
| Choose one or more Anki deck      |    | 20 decks, 1,704 cards             |
| files (.apkg or .colpkg).         |    |                                   |
|                                   |    | Needs an answer                   |
|                                   |    | book-unit-11-english-to-korean    |
|                                   |    |   Shares 68 of 71 notes with      |
|                                   |    |   book-unit11-english-to-korean.  |
|                                   |    |   Is it the same deck, renamed?   |
|                                   |    |   [ Same Deck ][ Different Deck ] |
|                                   |    |                                   |
|                                   |    | Can't be imported                 |
|                                   |    | unit13.apkg                       |
|                                   |    |   This file is damaged.           |
|                                   |    |                                   |
|                                   |    | Decks                             |
|                                   |    | book-unit12-english-to-korean     |
| [          Choose Files         ] |    |   88 cards, new                   |
+-----------------------------------+    +-----------------------------------+
```

- **Choose Files** opens the iOS file picker, which allows several files at once. While files are read, the screen shows "Reading 3 of 20" and Cancel.
- **Opening a deck file from Files or AirDrop** goes straight to the import preview.
- **Another file opened during the preview** is added to it. Answers already given are kept.
- **Nothing is saved until Import.** Cancel leaves everything as it was. It returns to the first step or, for a file opened from Files or AirDrop, to the screen that was open before. A card that was open is still there.
- **While the decks are saved**, both buttons are dimmed.
- **If there is nothing to import**, because every file is refused or already imported, the only button is Cancel.
- **The question about a renamed deck** appears when more than half of a new deck's notes are in one existing deck. If names shifted, such as 11 to 12 while 12 becomes 13, answering Different Deck removes the questions that depended on that answer.
- **Import is dimmed until every rename question has an answer.** A rename is recorded for good, so the app does not guess.
- **Problems come first**, above the ordinary decks. Good files can be imported even if others are refused.
- **Each deck says what is unusual about it**: new or updating, unsupported features, or progress from Anki that will not be used.
- **After Import the app goes Home**, where the decks are listed. There is no success message.

## Today

```text
+--------------------------------------+
| [menu]  Today                        |
|                                      |
| 65 cards left today                  |
|                                      |
| New:           20                    |
| Learning:       0                    |
| Due:           45                    |
|                                      |
| Synced at 19:42                      |
+--------------------------------------+
```

- **All decks together.** This is not the sum of the numbers on Home, because both directions of a word stay on different days, and the daily limit can be [shared by all decks](#settings).
- **Same names, colours and order as on Ready.**
- **The last line** also says when sync is working, waiting or stopped. If several apply, it shows [the first](ux/messages.md#today).

## Problems

```text
+--------------------------------------+
| [menu]  Problems                     |
|                                      |
| Deck Smash stops opening on          |
| Sat 2 Jan at 00:30                   |
|   Install it again with ...          |
|                                      |
| Last checked 19:42                   |
| 12 clips cannot be played (.opus)  v |
|   24 cards affected. In Anki,        |
|   replace them with MP3, then        |
|   import the deck again.             |
|                                      |
| [           Check Decks            ] |
+--------------------------------------+
```

- **It opens at once** with what is already known. Only Check Decks, always at the bottom, looks through the decks. This can take a while. The list can be used meanwhile.
- **The app is about to expire:** from two days before, this comes first, with the day and time. It appears only here, not on Home. If the date is unknown, nothing is shown.
- **One entry for each reason**, over all decks. A clip that several cards or both directions use counts once.
- **Each entry says what to do.** Tapping it shows the decks and the files.
- **A missing deck file is one problem**, not one for each of its clips and images.
- **What can be listed:** missing deck files, clips that cannot be played, missing clips and images, images on the web, and [unsupported features](ux/messages.md#unsupported-features) except scripts. The [exact texts](ux/messages.md#problems) are in Messages.
- **The results of the last check stay until the app closes**, with its time, because imports and deletions since then can have changed them. Leaving the screen stops a check and keeps the old results. Leaving the app pauses it, because iOS can refuse to play clips in the background.

## Settings

Settings is a short list. Each row opens a screen of its own and can show its current value.

```text
Settings                                 Sync
+-----------------------------------+    +-----------------------------------+
| [menu]  Settings                  |    | <  Sync                           |
|                                   |    |                                   |
| New Cards                   20  > |    | Sync folder            Deck Smash |
| Appearance                Auto  > |    | Last sync                   19:42 |
| Ask AI                          > |    |                                   |
| Sound  Lower music, pause talk  > |    |                                   |
| Reminder                 08:00  > |    | Sync Now                          |
| Sync                     19:42  > |    | Change Sync Folder                |
| About                    1.0.0  > |    |                                   |
|                                   |    | iCloud Drive copies the files to  |
|                                   |    | your other devices. This can take |
|                                   |    | a few minutes.                    |
+-----------------------------------+    +-----------------------------------+
```

```text
New Cards                                Reminder
+-----------------------------------+    +-----------------------------------+
| <  New Cards                      |    | <  Reminder                       |
|                                   |    |                                   |
| New cards a day                20 |    | Daily reminder               [on] |
|                                   |    | Time                        08:00 |
| Daily limit                       |    |                                   |
|   Per deck                    (x) |    | Only on this iPhone.              |
|   All decks together              |    |                                   |
|                                   |    |                                   |
| Each deck gives up to 20 new      |    |                                   |
| cards a day.                      |    |                                   |
+-----------------------------------+    +-----------------------------------+
```

```text
Appearance
+-----------------------------------+
| <  Appearance                     |
|                                   |
| Light or dark mode                |
|   Auto                        (x) |
|   Dark                            |
|   Light                           |
|                                   |
| Answers                           |
|   Text size          85%  [-][+]  |
|                                   |
| Appearance is only for this       |
| iPhone.                           |
+-----------------------------------+
```

```text
Sound
+-----------------------------------+
| <  Sound                          |
|                                   |
| Other apps during study           |
|   Pause everything                |
|   Lower music, pause talk     (x) |
|   Lower everything                |
|   Leave alone                     |
|                                   |
| Music gets quieter. Podcasts and  |
| audiobooks pause. Both return     |
| when you leave study.             |
+-----------------------------------+
```

| Screen | Holds |
|---|---|
| **New Cards** | New cards a day: a whole number from 0 to 999. 0 stops new cards. Tapping it selects the number, so typing replaces it. It is saved when editing ends, the screen closes or the user leaves the app. An empty field brings the old value back. Below it, whether the limit is per deck, as at first, or for all decks together. A [text](ux/messages.md#sync-and-settings) explains the current choice. Both are shared by the user's devices |
| **Appearance** | Auto, Dark or Light. Auto follows iOS and is the default. Also the text size of answers: 70% to 100% of the deck's size in steps of 5, 85% at first. Each device keeps its own |
| **Ask AI** | The word field for each kind of note in the library. Tapping a field opens its choices. The first field is used by default. Shared by the user's devices |
| **Sound** | What happens to [sound from other apps](#sound) during study: one of four choices, "Lower music, pause talk" at first. The text below explains the current choice. Shared by the user's devices |
| **Reminder** | On or off, and the time. Off at first. 08:00 at first. Turning it on asks for permission to send notifications. It is skipped on a day when this device has nothing left to study, as far as the app knew when it was last open. Each device keeps its own |
| **Sync** | The sync folder, the last sync, Sync Now and Change Sync Folder. Before a folder is picked, only Choose Sync Folder |
| **About** | The version, and "Works until": the day and time when the [weekly install](research/publishing.md#cost) ends |

- **Each of these screens has a Back button** to Settings instead of the Menu button.
- **Changes apply at once**, except New Cards while typing. There is no Save button.
- **[Notifications](ux/messages.md#notifications)** make the default sound. None appears while the app is open. Tapping one opens the app where the user left it.
- Reminder shows "Off" when disabled, and while iOS does not allow notifications. Sync shows "Stopped" or "Not set up" when it has no time to show. Ask AI leads to a list of word fields.
- **To keep light and dark mode right,** take it only from SwiftUI's `colorScheme` or from colours that adapt by themselves, never from the iOS setting directly.

## First use

1. **Home is empty** and offers two buttons: Import Decks, which opens Import, and Choose Sync Folder. The second is for a device that joins later, because the folder brings all decks and progress.
2. **After the first import**, a notice on Home says that progress is only on this device, until a sync folder is picked.
3. **Choosing a sync folder** first shows a small sheet that explains what to pick, then opens the iOS folder picker.

Nothing else is asked at the start.

## How cards look

The owner's 20 decks set no colours at all and a fixed text size of 20 pixels. The app therefore supplies these defaults. A deck's own styling comes after them and wins.

| Part | Rule |
|---|---|
| **Colours** | System text and background colours, in light and dark mode |
| **Decks with their own colours** | In dark mode, cards carry [Anki's `nightMode` class](https://docs.ankiweb.net/manual/templates/styling.md). A deck that sets colours but has no `nightMode` rules is shown on a light page, so that black text never lands on black. Colours inside a single note do not count, so black text pasted into a note can be unreadable in dark mode |
| **Text size** | The deck's sizes at the normal iOS setting. Answers are shown at 85% of them, so 20 pixels become 17, the usual iOS size. Appearance in [Settings](#settings) changes that share. Both grow with the user's setting, up to double, and never shrink below its normal level |
| **Play buttons** | Replace each `[sound:…]` tag. They use Anki's class name `replay-button`, which the owner's decks already style |
| **Images** | Never wider than the screen |
| **Something missing** | A card warning, one line above the card, says what. Tapping it shows the names. Scripts are mentioned only in the [import preview](#import), because many decks have them on every card |

**One thing the app cannot fix:** answers in the English to Korean decks do not repeat the question at the top. The word is named only in the last line, which is off the screen at first on a long answer. Changing that belongs in ai-anki-deck-creator.

## Accessibility

**[Exempt in version 1.0.0](phase-1/phase-1.md#exempt):** VoiceOver and Reduce Motion. The app is not designed or tested for them yet. The rules below still apply.

- **Touch size:** buttons are at least 44 by 44 points, [Apple's standard size](https://developer.apple.com/design/human-interface-guidelines/accessibility). Play buttons inside a card are at least 28 by 28, Apple's minimum, because lines of text are close together.
- **Large text:** the app's own text grows with the iOS setting, and cards grow up to double. At the largest sizes the grades become two rows of two. On Home, at the accessibility sizes only, the headings disappear and each deck shows its numbers below the name, each with its own label.
- **Never colour alone:** the numbers have headings on Home and labels on Ready and Today. Above Show Answer they are always in the same order, and zero is shown rather than left out.

## Decisions

| Choice | Instead of | Cost | Who |
|---|---|---|---|
| **Study one deck at a time** | All decks together, as decided earlier on 2026-12-25 | When many decks have cards due, each needs its own tap | Owner |
| A Ready screen before study, with Study Now | Starting as soon as a deck is tapped | One more tap, but sound never starts by surprise | Owner |
| Back on Ready | The Menu button | The side menu is one step further away | Owner |
| The Menu button on Study | A Back button | Leaving a deck takes two taps instead of one | Owner |
| No Study button on Home | A button that studies everything | None beyond the first row | Owner |
| Home is only the deck list, with a side menu for the rest | Today's counts on Home, and tabs or icons for the rest | iOS has no ready-made side menu for iPhone, so we build it. The total for today is two taps away | Owner |
| Today as an item in the side menu, not an icon | An Info icon beside the gear | None found | Owner |
| A Problems button beside the gear | Saying nothing about clips that cannot be played | One more icon in the menu | Owner |
| Problems checks the decks only when asked | Checking each time it opens, as before 2026-12-27 | The list can be out of date | Owner |
| The expiry notice in Problems, with a dot on its button | A notice on Home, as designed before 2026-12-27 | It is missed by anyone who does not open the side menu | Owner |
| A Study item in the side menu while a card is open | Going back through Home, the deck and Study Now | The menu gains an item that comes and goes | Owner |
| A table on Home, with New, Learning and Due in colour | Numbers in two rows without headings | None found | Owner |
| The table on Home at every ordinary text size, with bold numbers in narrow columns | Numbers below the name from `xxLarge` on, as before 2026-12-26 | The columns stop growing at `xLarge` | Owner |
| The same three names on every screen | Anki's pairs: Learn and Learning, Due and To Review | A slightly wider column on Home | Owner |
| Manage Decks as the name in the menu too | "Decks" in the menu | None found | Owner |
| Deck names in full, on up to two lines | One line, shortened | Fewer decks fit on the screen at once | Owner |
| A separate screen for each group of settings | One long Settings screen | One more tap to change something | Owner |
| A daily limit per deck, or for all decks together | One limit for all decks, as before 2026-12-27 | With many decks, far more new cards a day unless the limit is changed | Owner |
| No sample text for the text size of answers | A sample sentence, and the line "100% is the deck's own size", as before 2026-12-27 | The effect shows only on a card | Owner |
| Delete several decks at once | One at a time | None found | Owner |
| Four grade buttons, no swipes | Two buttons, or swiping to grade | None for one hand; the buttons are within reach | Owner |
| Grade buttons without blue | Blue like Show Answer, as before 2026-12-27 | None found | Owner |
| Long cards scroll above the buttons | Behind them, as before 2026-12-27 | A little less of the card is visible at once | Owner |
| No Undo | Taking back the last grade | A wrong tap stays, and changes when the card comes back | Owner |
| No Replay or Stop button | A row of buttons above the grades | Clips are replayed one by one. A long answer is silenced only by moving on | Owner |
| An app icon of one card cut in two | Cards that double in width, a card shaped like a D, a fan of cards, or a stack with one card knocked out | None found | Owner |
| A blue background for the app icon | Orange, as before 2026-12-26 | None found | Owner |
| A simple, abstract picture on the Menu button | A detailed stack of cards in colour, as before 2026-12-26 | It looks more like an ordinary menu button | Owner |
| Selecting text on a card, without zoom | Zoom as well, or neither | Small images cannot be enlarged | Owner |
| Answers at 85% of the deck's text size, later adjustable in Settings | The deck's own size, as before 2026-12-26, or one fixed size | Text that a deck already made small gets smaller still, and Settings gets one more row | Owner |
| Typed answers left out completely | Showing the correct answer as text | A card whose answer is only the typed field has an empty answer | Owner |
| Grades without times | Showing when the card would come back | The effect of a grade is not visible | Owner |
| One Ask AI menu, at the top right | A button for each template | Two taps instead of one, and out of the thumb's reach | Owner |
| Sound plays on silent | Following silent mode | The iPhone can speak out loud on a bus | Owner |
| VoiceOver and Reduce Motion exempt in version 1.0.0 | Supporting them from the start | The app may be hard or impossible to use with VoiceOver | Owner |
| English only | Korean, or both | None found | Owner |
| Deck list beside the card on iPad | One centred column | The card gets less width, so the list can be hidden | Owner |
| No prototype in this milestone | Trying three screens in the simulator | Problems with how cards look appear during coding | Owner |
| Side menu over the whole screen, with a semi-transparent background | Most of the width, beside the current screen | Nothing outside to tap, so it needs a Close button | Owner |
| Side menu also opens with a swipe | Only with the Menu button | None found | Owner |
| Decks that share a file are selected together | Naming them only in the question | Selecting one deck can select many | Owner |
| Grades and Show Answer wait 0.3 seconds | Reacting at once | None you would notice; without Undo, a double tap would otherwise grade the card | Owner |
| Four choices for other apps' sound, with "Lower music, pause talk" as the default | One fixed rule | One more setting | Owner |
| Other apps' sound changes for all of study | Only while a clip plays | Goes against Apple's advice on lowering | Owner |
| iPhone stays upright | Turning sideways | No wide view of long answers | Owner |
| A done screen after the last card | Going Home at once | One more tap to leave | Owner |
| The done screen names the next due date | Saying only that tomorrow is free | One more date to look up | Owner |
| Going Home closes the card in a narrow window | Keeping it open behind the deck list | Study starts again with the next card, not always the same one | Owner |
| No Go Back Home button on the iPad's done screen | The same screen as on iPhone | None found | Owner |
| A screen that says the deck was deleted on another device | Going Home without a message | None found | Owner |

## To check once coding starts

Checks 1 to 3, a real card in every look, the last line of a long answer, and opening at `id=answer`, passed in the simulator [in P1-M9](phase-1/milestone-09-showing-cards-overview.md#completion-checklist). Check 4, whether the play buttons look easy to hit, was confirmed by the owner on the iPhone. Still to check, in this order:

5. Whether the app can tell on an iPhone that a picked folder is really in iCloud Drive. The [Sync screen says so](ux/messages.md#sync-and-settings) if it is not. In the simulator, a folder under On My iPhone was recognized on 2026-12-26. A folder in iCloud Drive was not tried, and that check is now [exempt](phase-1/phase-1.md#exempt).
6. The side menu over a long deck list, in light and dark mode: is its text easy to read?
7. Each of the four Sound choices with music, a podcast, a video and Background Sounds: is a clip easy to understand, and does the other sound return after study?

These come on top of the [checks that need an iPhone](research/research-items.md#still-open).

## Left out

A button that studies all decks together, undo, statistics, card editing, widgets, keyboard shortcuts, and a layout made for iPhone Duo.
