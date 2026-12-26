# P1-M10 execution plan: Scheduling

Status: Done

The order of work for scheduling, and how each step is checked. The goal and the checklist are in the [overview](milestone-10-scheduling-overview.md), the parts in the [architecture](milestone-10-scheduling-architecture.md).

## Approach

- **From the inside out:** rules, then the library, the database, the use cases and the screens. Each step compiles and passes its tests alone.
- **Tests before code** in all three layers.
- **The risky questions are answered.** The library was [tried first](milestone-10-scheduling-architecture.md#checked), so there is no trial step.

## Order of work

**1. Days and siblings**, in `DomainTests`.

- `StudyDayTests`: 03:59 and 04:00, both changes of daylight saving time, offsets from −12 to +14 hours, and times near 1970.
- `SiblingTests`: both directions, two units, a repeated word in two units, a name without a direction, a name with two `x-to-y`, an empty first field.

**2. The queue**, in `DomainTests`. Move `DeckCard` to Domain. `StudyQueueTests` covers:

1. The order of the four steps, and ties.
2. The limit: partly used, used up, lowered below what was already studied, and 0.
3. Siblings: studied in another deck, both in one deck, and one of them learning.
4. The 20 minutes, a wrong clock, and a flight west.
5. **The numbers match the cards.** With made-up decks and grades from a fixed seed, go through a deck to its end. With only Easy, the sum of the numbers drops by one after each card. With any grades, the next card always comes from a number above 0, and there is none exactly when all three are 0.

**3. `FSRSScheduler`**, in `InfrastructureTests`. Add the library with `exact: "6.0.0"`, and commit `Package.resolved`. `SchedulerTests` covers:

- The 20 combinations, with exact intervals. These came from the library on 2026-12-26, each card graded exactly when it was due:

  | Card, after these grades | Again | Hard | Good | Easy |
  |---|---|---|---|---|
  | New | 1 min | 6 min | 10 min | 8 days |
  | Learning, first step (Again) | 1 min | 6 min | 10 min | 1 day |
  | Learning, second step (Good) | 1 min | 6 min | 2 days | 4 days |
  | Learned (Easy) | 10 min | 27 days | 39 days | 66 days |
  | Learned, after Again (Easy, Again) | 10 min | 15 min | 1 day | 2 days |

- The flight, and 10:00 then 08:00.
- Random histories, which must never throw or give a step over 20 minutes.

Compare the stability of a few histories once with Anki 26.11's own library, outside this repository, before fixing the expected values.

**4. Database and `Journal`.** Raise the version to 2 and extend its comment, add the table and the column, and pass a `Scheduler` to `Journal.open`. Its callers are `DeckSmashApp` and `TestLibrary`.

- `StoreTests`: a schedule is saved, replaced and deleted, and the cards started and siblings studied on a day are read.
- `JournalTests`: a grade, a late review that sorts before others, a rename, and a review that arrives before its deck.
- `JournalRecoveryTests`: tables of version 1 are rebuilt, and the log is unchanged.
- `AnyOrderTests`: `DeckCard` brings schedules and siblings into the snapshot without new code. Add the number of cards started on the day of the history. It is the only trace of a deleted deck's schedules, such as those of deck `R`.

**5. `StudySession` and `BrowseLibrary`**, in `ApplicationTests`. Both take the time. Grades go in through `Journal`. Two tests need changes: `StudySessionTests` expects both cards of a note in one pass, and `ImportDeckTests` calls `decks()`.

- Two decks in opposite directions over several days, with the limit shared between them.
- A deleted deck still counts for the limit.
- Next Card lowers New by one, holds back the sibling, ends after the daily limit, and saves nothing.

**6. The screens.** `NumbersView`, Home and Study, then `AppModel` loading again. The app tests need little:

- `SampleDeck.cards` passes the time. It returns 12 of the 13 cards in `1 Supported`, because the second cloze card is a sibling of the first. `CardClozeTests` covers what is lost. The other two decks have no siblings and fewer than 20 cards, so the counts in `StudyModelTests` stay.
- `ImportModelTests` and `AppModel` use the new result of `decks(at:)`.
- A new test in `AppModelTests`: Home loads its numbers again when it appears.

**7. Check and finish.**

1. In the simulator, import the 4 decks. Look at Home and Study in light mode, dark mode and the largest text size, and tap a row to see its background.
2. `make install` over the existing app. The owner checks that the decks are still there and that Home shows 20, 0 and 0 for each of the 4 decks.
3. Update the docs:
   - [Data and sync](../architecture/data-and-sync.md#local-database): the `schedule` table, the sibling key in `card` instead of the `package_…` tables, and when the version rises.
   - [Software architecture](../software-architecture.md): folders, `Schedule`, how siblings are found, and the days that count as today.
   - [Scheduling research](../research/cards-and-scheduling.md#scheduling): the library is added, the table was run, and the flight test is answered.
   - [Research items](../research/research-items.md#decided-by-the-owner): what the owner decided about this plan.
   - The [README](../../README.md), which says that there is no schedule yet.
   - The [phase page](phase-1.md#milestones) and the three plan docs: status, and the evidence for each item of the checklist.
4. `make check`.

## Easy to get wrong

- **Without weights, the library uses FSRS-5**, with no warning. The fixed intervals catch it.
- **Saved schedules do not follow the code.** A new library version, parameter or sibling rule does nothing on the iPhone until `DatabaseTables.version` rises, and the tests with their empty databases would not notice.
- **`Card()` takes the current time** if no date is given.
- **Each review has its own UTC offset.** The offset of the present moment is only for today.
- **Learning cards ignore the sibling rule and the limit.** Otherwise a started card could be stuck.
- **A deleted deck keeps its schedules.** Its cards are gone, but the limit still counts them.
- **After a rename, delete the schedules with the reviews.** Otherwise the old deck name keeps its own.
- **`show` makes all cards again**, so it must fill in the sibling key every time.
