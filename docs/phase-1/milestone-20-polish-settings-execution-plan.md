# P1-M20 execution plan: Polish Settings

Status: Done

Change the rules with tests, then the screens. See the [overview](milestone-20-polish-settings-overview.md#completion-checklist) for the checklist and the [architecture](milestone-20-polish-settings-architecture.md) for the parts.

## Order of work

1. **The setting.** In `DomainTests`, check the default, both values, removing it and a value that makes no sense. Then add it to `Settings` and `LogEntry`.
2. **The rules.** Test both choices in `StudyQueueTests` and `DeckSummaryTests`: a used-up deck beside a fresh one, both directions of a word, and a limit of 0. Then change `StudiedToday`, `StudyQueue` and `DeckSummary`.
3. **The use cases.** In `StoreTests`, check the count by deck. In `ApplicationTests`, check Home, Today and Study for both choices, a deleted deck, a flight west and a change in the middle of a day. The present tests of the shared limit stay, with that choice set.
4. **New Cards.** In `AppTests`, check saving, a failed save, and a choice made while a number is being typed. Then add the two choices and the text below them.
5. **Appearance.** Remove the two texts. No test, because only text goes.
6. **Simulator.** Review both screens as in the checklist. Look at Home, Ready and Today after each choice.
7. **Finish.** Update the docs below, run `make check` and record the results.

## Docs to update

- [UX design](../ux-design.md): New Cards, Appearance, the three numbers, Today and the decisions.
- [UX terms](../ux-terms.md): Daily limit, New, and the names of the two choices.
- [Messages](../ux/messages.md#next-cards): check that the lines about the limit fit both choices.
- [Software architecture](../software-architecture.md#domain) and [Data and sync](../architecture/data-and-sync.md#log-entries): the queue rules and the new key.
- [Research items](../research/research-items.md#decided-by-the-owner) and [Daily workload](../research/study-experience.md#daily-workload): the limit is no longer always for all decks.

## Watch out for

- **More new cards at once.** After the update, every deck offers its full number. Tell the owner before installing.
- **Two devices.** Install on both, because an older app does not apply the choice.

## Results

Checked on 2026-12-27.

- **Simulator:** iPhone 18 Pro and iPad mini, New Cards and Appearance, in light mode at the normal text size and in dark mode at the largest. On the iPhone, with 7 decks, Today showed 20 new cards for all decks together and 110 per deck.
- **By tests only:** Home, Ready and Study after changing the choice, syncing it, a failed save and a restart.
- **`make check`:** 260 package tests and 107 app tests passed.
- **Not checked:** the owner's iPhone and iPad.
