# P1-M10 overview: Scheduling

Status: Done

The app works out when each card comes back, which card is next, and how many are left today. The parts are in the [architecture](milestone-10-scheduling-architecture.md), the steps in the [execution plan](milestone-10-scheduling-execution-plan.md).

## Goal

Given any set of grades, every device calculates the same due dates, the same next card and the same three numbers. Home and Study show those numbers. Grading itself comes with P1-M11, so automated tests prove most of this milestone, not the iPhone.

## Already decided

This plan builds on these and does not repeat them:

- [FSRS-6 and its settings](../research/cards-and-scheduling.md#settings), and [local study days from 04:00](../research/cards-and-scheduling.md#days).
- The [queue rules](../software-architecture.md#domain): order, daily limit, both directions on different days.
- [What each number means](../ux-terms.md#the-three-numbers), and [how the numbers look](../ux-design.md#the-numbers).

## Decided for this milestone

Proposed in the plan. The owner had the plan carried out on 2026-12-26 without changing them.

| Topic | Decision | Consequence |
|---|---|---|
| Next Card until P1-M11 | It treats the card as graded Easy, but only while Study is open. Nothing is saved | The numbers drop as they will later. A deck ends after 20 new cards and starts again with the same 20 when reopened, so **later cards cannot be seen on the iPhone until P1-M11** |
| Recognising the other direction | Two decks belong together if their names differ only in a part like `english-to-korean` and `korean-to-english`, with hyphens. The word is the note's first field, which is `Headword` in the owner's decks | Decks named in another way are not paired. Cards of the same note still are |
| After a flight west | Grades given on what is locally "tomorrow" count as today | The new cards studied before the flight use up the limit on both local days |
| Where the numbers appear | On Home and above Show Answer | Ready follows in P1-M11, Today in P1-M14 |
| Home left open past 04:00 | It keeps yesterday's numbers until it is shown again or the app returns to the foreground | A small gap in the rule that a [new day starts at 04:00 while the app is open](../ux-design.md#leaving-and-finishing). Study has no gap: it asks for the time at every card |

## In scope

- `swift-fsrs` 6.0.0, the last of the [four approved libraries](../research/publishing.md#licenses).
- The study day, also across time zones and daylight saving time.
- A schedule for every graded card, recalculated from its full history after a grade, sync, rename or rebuild.
- The queue of one deck, with the daily limit and siblings.
- The three numbers on Home, under headings that stay in place, and above Show Answer. In their colours, up to the largest text size.

## Out of scope

- Grades, Ready, the final done screen, and the [next cards](../ux/messages.md#next-cards) line with tomorrow's counts (P1-M11).
- The totals on Today, and the setting for new cards a day (P1-M14). Until then the limit is 20.
- FSRS-7, tuning, fuzz, and progress from Anki.

## Completion checklist

- [x] Fixed histories give fixed due dates, for all [20 combinations of card and grade](../research/cards-and-scheduling.md#settings). A changed library or weight fails the test. `SchedulerTests` checks this. The arithmetic was [compared with Anki's own library](milestone-10-scheduling-architecture.md#checked).
- [x] Tests cover the start of the day at 04:00, a flight west and east, and both changes of daylight saving time. `StudyDayTests`, `SchedulerTests` and `BrowseLibraryTests` check this.
- [x] Tests cover each queue rule, and that the numbers always match the cards that follow. `StudyQueueTests` checks this, also with 50 random decks studied to their end.
- [x] The daily limit counts across all decks, and still counts cards of deleted decks. `BrowseLibraryTests` checks this.
- [x] A word studied in one direction is held back in the other until the next day. In the owner's decks, every word finds its other direction. `BrowseLibraryTests` and `SiblingTests` check the rule. In the 4 development decks, all 162 words have one partner.
- [x] The same entries in any order give the same schedules, also after a rename and a rebuild. `AnyOrderTests` compares them. `JournalTests` covers the rename alone.
- [x] A database from P1-M9 opens, keeps its log and gets the new tables. `JournalRecoveryTests` checks this. The databases of P1-M9 in the simulator and on the owner's iPhone were also upgraded. Their logs still hold one import for each deck file.
- [x] Next Card changes the numbers in Study, and saves nothing. `StudySessionTests` checks this.
- [x] In the simulator, Home and Study show the numbers in light mode, dark mode and the largest text size. Looked at on 2026-12-26, with a tapped row too. At the second largest ordinary size, columns made the names of two units look the same, so Home drops them from there on.
- [x] On the owner's iPhone, the imported decks are still there after the update, and Home shows their numbers. A screenshot from the iPhone on 2026-12-26 shows all 4 decks, each with 20, 0 and 0. The owner accepted it.
- [x] `make check` passes.
