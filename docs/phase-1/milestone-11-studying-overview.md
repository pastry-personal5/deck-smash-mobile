# P1-M11 overview: Studying

Status: Done

Tap a deck, see Ready, study with sound and four grades, and reach the done screen. A new Problems screen says what in the decks cannot be shown or played. The parts are in the [architecture](milestone-11-studying-architecture.md), the steps in the [execution plan](milestone-11-studying-execution-plan.md).

## Goal

The first version for real study. Every grade is saved permanently.

## Decided by the owner

On 2026-12-26, the owner asked for the Problems screen and had the rest of the plan carried out as proposed.

| Topic | Decision |
|---|---|
| Problems | A Problems button to the left of the Settings button opens the [Problems screen](../ux-design.md#problems). It names problems such as Opus clips that the iPhone cannot play, and never lists one twice |
| Other apps' sound | "Lower music, pause talk" until P1-M16 adds the [choice](../ux-design.md#sound) |
| Importing during study | Saving an import ends on Home, which closes the open card. Opening Import and leaving again keeps it |
| A clip that cannot be played | Skipped during study, without a message on the card. Problems lists it |
| Next cards | The date also gets its year if it is 12 months or more away |

## In scope

- [Ready](../ux-design.md#ready), and the [next cards](../ux/messages.md#next-cards) lines there and on the done screen.
- Grades, the 0.3-second waits, and the alert when a grade is not saved.
- [Sound](../ux-design.md#sound): by itself, from the play buttons, and everything that stops it.
- The Study item in the side menu, which returns to the open card.
- The Problems button and screen.

## Out of scope

- The [real-device study audio checks](phase-1.md#p1-m64-real-device-study-audio-checks) are deferred to P1-M64.

- Sync (P1-M12) and the iPad layout (P1-M13).
- The deleted screen, the daily limit setting, Today and Manage Decks (P1-M14).
- Ask AI (P1-M15), and choosing what other apps' sound does (P1-M16).
- Repairing problems inside the app, and a count on the Problems button.

## Completion checklist

- [x] A grade is saved once, survives a restart, and decides the next card. If it cannot be saved, the card stays and can be graded again.
- [x] `WordsTests.nextCards` and `WordsTests.nextDate` cover every row of the [next cards](../ux/messages.md#next-cards) wording.
- [x] `CardSoundTests` verify playback order, stopping, skipping repeated question clips on the answer, and silence when autoplay is off.
- [x] A double tap neither grades a card, reveals an answer nor skips the done screen.
- [x] `StudyModelTests.onlyHomeClosesTheCard` verifies that returning from Import and Problems preserves the card and answer. `CardSoundTests.soundOfACard` verifies that returning to the screen does not restart playback.
- [x] Problems lists each cause once, with its decks and files, and nothing for a deck that is fine.
- [x] Ready, the Study question and grades, the Study menu, Problems and Done were reviewed on the iPhone 17 simulator in light and dark mode at the largest text size.
- [x] `make check SIMULATOR='iPhone 17'` passed with 196 package tests and 41 app tests. The default iPhone 18 Pro simulator stalled in Xcode before reporting test results.
