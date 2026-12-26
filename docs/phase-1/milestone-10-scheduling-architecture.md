# P1-M10 architecture: Scheduling

Status: Done

The parts that turn grades into due dates, the next card and the three numbers. It adds detail to the [software architecture](../software-architecture.md), whose rules apply. The goal is in the [overview](milestone-10-scheduling-overview.md).

## From grade to number

```mermaid
flowchart LR
    Entries["Review entries"] --> Journal
    Journal -->|"all reviews of a card"| Scheduler["Scheduler<br/>swift-fsrs"]
    Scheduler -->|Schedule| Journal
    Journal --> Tables["Store<br/>schedule, card"]
    Tables --> Queue["StudyQueue"]
    Queue -->|"next card, numbers"| Session["StudySession"]
    Queue -->|numbers| Browse["BrowseLibrary"]
```

Schedules are saved. The queue and the numbers are calculated each time they are needed, because they change with the clock.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `StudyDay` | Domain, new | A day as a whole number: local time minus 4 hours, divided by 24 hours and rounded down |
| `Schedule` | Domain, new | Learning until a time, or in review until a `StudyDay`. Also the days of the first and the last grade. A new card has none |
| `Sibling` | Domain, new | Makes the sibling key from deck name, `guid` and first field |
| `StudyQueue`, `StudyNumbers`, `StudiedToday` | Domain, new | Pure functions from one deck's cards, the time, what is left of the limit and the sibling keys studied today, to the next card and New, Learning and Due |
| `DeckCard` | Moves from Application to Domain | Gains its sibling key and its `Schedule`, because the queue needs both |
| `Scheduler` | Application, new | The third of the [four ports](../software-architecture.md#application): `schedule(_ reviews: [Review]) throws -> Schedule?`. Only `SyncFolder` is left, for P1-M12 |
| `FSRSScheduler` | Infrastructure, `Scheduling/`, new | The only file that imports `FSRS` |
| `Journal` | Application | Gets the `Scheduler`, and saves a schedule for each card whose reviews it saves |
| `StoreTables` | Application | Saves and deletes schedules. For a pair of days, reads how many cards were started and which sibling keys were studied. `cards(in:)` returns the new fields |
| `StudySession` | Application | `next(at:)` replaces `next()` and asks the queue again for every card. `StudyCard` carries the numbers |
| `BrowseLibrary` | Application | `decks(at:)` replaces `decks()` and returns each deck with its numbers, all read in one transaction |
| `NumbersView` | App, new | The three numbers with their colours, for Home and Study |

## The schedule

`FSRSScheduler` replays a card's reviews, sorted by time and entry ID, with `next`:

1. **Shift** each time by its own UTC offset and minus 4 hours. The library's UTC day is then the local study day.
2. **Never go back.** If the result is earlier than that of the previous review, use the previous one.
3. **Read the result:**
   - Learning or relearning: the review's real time plus the minutes of the step.
   - In review: the shifted day of the review plus the interval in days. No time is shifted back.

The days of the first and the last grade are those of the shifted times, after step 2. The due day and the day of the last grade therefore never contradict each other.

The parameters name the weights `defaultWv6`, the steps, 90% and no fuzz, even where they equal the library's defaults.

## The queue

**Today** is the study day of the present moment. A card was *studied* or *started today* if the day of its last or first grade is today **or tomorrow**. Tomorrow happens only after a flight west, or with a slightly fast clock. Later days come from a wrong clock and do not count.

The queue goes through one deck once and builds three lists:

| List | Cards | Order |
|---|---|---|
| Learning | In short steps, due within 20 minutes | Due time, then deck order |
| Due | In review, due today or earlier, without a blocked sibling | Due day, then deck order |
| New | Without a schedule or a blocked sibling, up to what is left of the limit | Deck order |

- **A sibling is blocked** if its key was studied today in any deck, or if an earlier card of these lists has it. Without the second rule, a deck with both directions would promise two cards and give one.
- **Next card:** the first learning card if it is due now, else the first due, the first new, or the first learning card.
- **Numbers:** the lengths of the lists. They match the cards that follow because there is only one calculation.
- **Left of the limit:** the setting minus all cards started today, never below 0. It is counted in the schedules, not in the cards, so a deleted deck still counts.

## Siblings

| Deck name | Key |
|---|---|
| Contains `x-to-y` | The name with the two languages in alphabetical order, and the first field. `unit11-english-to-korean` and `unit11-korean-to-english` get the same key; unit 12 gets another |
| Anything else, or an empty first field | The note's `guid` |

- **If `x-to-y` appears more than once**, the last one counts. In `how-to-talk-english-to-korean`, the first is part of the title.
- **The key is saved in the `card` table** by `show`, after renames are applied. An import or a rename therefore renews it.
- **A deleted deck blocks no sibling**, because its cards and keys are gone. If a deck is studied and deleted on the same day, its words can appear in the other direction that day.

## Database

`DatabaseTables.version` becomes 2, so the app rebuilds these tables at the first start. The log needs no migration.

**From now on, the version must also rise when a calculation changes:** the library, its parameters, the start of the day, or the sibling key. Saved schedules would otherwise stay as the old app calculated them, and two devices would disagree. The comment beside `version` must say so.

| Table | Change |
|---|---|
| `card` | New column `sibling` |
| `schedule` | New: deck, `guid`, number, learning due time or review due day, day started, day last studied |

This departs from [Data and sync](../architecture/data-and-sync.md#local-database), which puts state and due time into `card`. Every import makes `card` again, and would then have to replay every graded card. A schedule of its own also covers a card whose deck has not arrived yet.

`Journal` already goes through the affected reviews: the added ones, or all after a rename or rebuild. It collects their cards and recalculates exactly those, in the same transaction.

## The app

- **Time** comes from the existing `Moment.now`, passed in with each call.
- **Home loads its numbers again** when it appears, also after an import, and when the app returns to the foreground. If a slower, older load ends last, its result is dropped. If Home stays open past 04:00, it keeps the old numbers until then.
- **Next Card** calls `next(at:)`, which first puts a made-up schedule for the card before it into a dictionary in `StudySession`: started today, due tomorrow. These cards must be added to all three inputs of the queue, because the store knows nothing about them: their own schedule, the cards started today, and the sibling keys studied today. P1-M11 replaces the dictionary with a real grade.
- **The headings on Home** New, Learning and Due [stay in place](../ux-design.md#home) while the list scrolls.
- **At the largest text sizes**, from `xxLarge` on, Home drops the headings and shows labelled numbers [below the name](../ux-design.md#accessibility).
- **A tapped row** needs its own background, because the usual grey makes the numbers [too pale](../ux-design.md#the-numbers).

## When something fails

| Failure | Result |
|---|---|
| The library refuses a review | The whole change is refused, and nothing is saved. During a rebuild at startup, the app would not open until an update fixes it, but the log stays whole. We know one cause, time going back, and step 2 prevents it. Skipping the review instead would hide a wrong due date |
| A review far in the future, from a wrong clock | It is kept. Its card comes back after that date. It uses up no limit and blocks no sibling |
| The database cannot be read | The existing full screen for [startup problems](../ux/messages.md#startup) |

## Checked

Run on 2026-12-26 on a Mac with throwaway code, `swift-fsrs` 6.0.0 and the FSRS-6 weights.

| Check | Result |
|---|---|
| All 20 combinations in the [table of steps](../research/cards-and-scheduling.md#settings), until now only read from the code | All as in the table |
| Seoul, then Los Angeles 3 hours later | Without step 2, `next` throws `invalidDeltaT`. With it, the result equals two reviews on one day in Seoul |
| 10:00, then 08:00 the next day in Korea, after 4 earlier reviews | Stability 44.9 with UTC days, 48.5 with local days |
| 24 hours across the start of daylight saving time | One study day |
| Long and extreme histories: 100 to 1,000 reviews of one card, only Again or only Easy, gaps from 0 seconds to 100 years. 4,200 histories | No error. The longest step was 15 minutes |
| 1,700 cards with 15 random reviews each, in 5 time zones | No error. The longest step was 15 minutes. 0.6 s unoptimized, 0.5 s optimized |
| Stability and difficulty in 7 histories, compared with Anki 26.11's own library | Equal to 0.0001. Only a review at exactly 04:00:00 differs, because Anki counts it as the day before |
| Sibling keys in the 4 decks now in `data/` | All 162 words found exactly one partner |

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| A `schedule` table | Columns in `card` | One more join, and a version to raise when a calculation changes |
| Calculate the queue for every card | Keeping a list and updating it | Reads the whole deck after every grade |
| One calculation for queue and numbers | Counting in SQL | Home reads all cards of all decks |
| Pair decks by name | Asking the user which decks belong together | Only names with `x-to-y` are recognised |
