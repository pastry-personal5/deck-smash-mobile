# P1-M11 architecture: Studying

Status: Done

The parts that record grades, play sound and find problems. It adds detail to the [software architecture](../software-architecture.md), whose rules apply. The goal is in the [overview](milestone-11-studying-overview.md).

## From tap to grade

```mermaid
flowchart LR
    Home -->|deck| Ready
    Ready -->|Study Now| Model["StudyModel"]
    Model -->|"next, grade"| Session["StudySession"]
    Session -->|review entry| Journal
    Session --> Summary["DeckSummary"]
    Summary --> Ready
    Summary --> Done["Done screen"]
    Model --> Sound["CardSound"]
```

The database, the log format and the libraries stay as they are.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `DeckSummary` | Domain, new | A pure function from one deck's cards to the three numbers, the cards studied today, when the next cards come, and why there are no new ones |
| `Problem` | Domain, new | One cause, with the files, decks and cards it affects |
| `StudySession` | Application | Gets the `Journal`. `grade(_:at:)` records a grade, `next(at:)` only reads, and `summary(at:)` serves Ready and the done screen |
| `StudyCard` | Application | Also says whether its deck plays sound by itself |
| `FindProblems` | Application, new | Goes through all decks and returns the problems |
| `CardSound` | App, `Device/`, new | Plays clips from memory, one after another, and owns the audio session |
| `StudyModel`, `StudyView` | App, `Study/` | Grades take the place of Next Card |
| `ReadyView` | App, `Study/`, new | The step before study |
| `ProblemsView` | App, `Library/`, new | The list of problems |
| `AppModel` | App | Holds Ready, the open card and the problems. Only Home closes the card |

## Grading

- **A card can be graded once.** `StudySession` forgets the open card before it waits for the `Journal`, and takes it back only if saving fails.
- **A failure to save** shows an alert and keeps the answer on screen. A failure to read the next card shows the [startup problem](../ux/messages.md#startup), and the grade is already safe.
- **Taps count from 0.3 seconds after a side is on screen.** `StudyModel` ignores earlier ones. The buttons are not dimmed, because that would flicker at every card.

## The next cards

`DeckSummary` runs `StudyQueue` again with the time 24 hours later, and with the cards that already count as studied on that day. Tomorrow's counts therefore follow the same rules as today's. If nothing comes tomorrow, the first due day after it is named.

## Sound

- **The session** is on while Study is on screen and the deck is not done. Turning it on and off is done one after the other, never at once. Otherwise other apps could stay quiet.
- **Sound starts once for each side**, when that side is on the page. A change of dark mode or text size makes the page again, but no sound.
- **Stopping also covers a clip that is still being read.** It must not start afterwards.
- **A phone call or unplugged headphones** stop the sound for good. The next clip turns the session on again.

## Problems

A button on the screen checks all decks. [Since P1-M17](milestone-17-install-expiry-overview.md#decided-by-the-owner), opening the screen shows only what is known already. Results are kept until the app closes.

| Problem | Found by |
|---|---|
| Deck file missing on this device | The package is in use, but its file is not here. Its media are then not listed one by one. If its cards are hidden too, it is listed without decks |
| Clips that cannot be played | iOS cannot open the clip |
| Missing clips, missing images | A card names a file that the deck file does not hold |
| Images on the web | The image has a web address, which [no card may load](../software-architecture.md#untrusted-decks) |
| Unsupported features | `CardRenderer`, except scripts, which many decks have on every card |

- **One entry for each cause**, over all decks. The same clip in both directions, or on several cards, counts once.
- **A file that is fine is read only once** while the app is open, because a kept deck file never changes. The check stops when the user leaves the screen.
- **`FindProblems` cannot know what iOS can play**, so the app passes in that test. The test turns the audio session on, so it first gets a category that leaves other apps' sound alone.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Check for problems on the Problems screen, since P1-M17 only when asked | Remembering what went wrong during study, which would miss cards not seen yet | A wait while all clips are read the first time. Each read searches the ZIP from its start: 1.5 s for 1,000 files on a Mac, and 40 s for 5,000. The owner's decks have under 500 each |
| Push Ready from Home | A screen of our own | None found. Back and the swipe from the left edge come with it |
