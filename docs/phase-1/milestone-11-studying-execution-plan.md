# P1-M11 execution plan: Studying

Status: Done

The order of work for studying, and how each step is checked. The goal and the checklist are in the [overview](milestone-11-studying-overview.md), the parts in the [architecture](milestone-11-studying-architecture.md).

## Order of work

Tests come before code in steps 1 to 5.

1. **`DeckSummary`**, in `DomainTests`: every row of the next cards wording, a limit of 0, a limit that is used up, siblings, and grades dated tomorrow.
2. **Grading**, in `ApplicationTests`: a grade is saved once, a failed save keeps the card, Again brings it back, and a reopened deck continues. Tests that used `next` to pass a card now grade it.
3. **`FindProblems`**, in `ApplicationTests`: each kind, a clip used by two decks, a missing deck file, and a deck without problems.
4. **`CardSound`**, in `AppTests`: order, stopping, a clip that cannot be played, and an interruption.
5. **`StudyModel` and `AppModel`**, in `AppTests`: double taps, the alert, autoplay off, and coming back to the same side silently.
6. **The screens:** Ready, the grades, the done screen, the Study item and Problems.
7. **The simulator:** every new screen in light mode, dark mode and the largest text size. Also whether a card keeps its place after a visit to another screen, and how Ready turns into Study.
8. **Finish:** the affected docs, the README, and `make check`.

## Easy to get wrong

- **A clip that is read after the user moved on** must not play.
- **The next cards line names a study day.** Format it in UTC, or it can be a day off.
- **The swipe from the left edge** must go back on Ready, not open the side menu.
- **An import from Files while Ready is open** must close Ready, whose numbers would be old.
