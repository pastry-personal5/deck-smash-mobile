# P1-M16 overview: Sound and reminders

Status: Archived

The [P1-M16 to P1-M18 plans](../phase-1/phase-1.md#milestones) replace this draft.

Choose what other apps' sound does during study, get a daily reminder, and hear in time that the weekly install ends. The parts are in the [architecture](milestone-16-sound-and-reminders-architecture.md), the steps in the [execution plan](milestone-16-sound-and-reminders-execution-plan.md).

## Goal

The last features of version 1.0.0. After this milestone, only P1-M64 is left.

## Already decided

The [four choices for other apps' sound](../ux-design.md#sound), the [Sound, Reminder and About screens](../ux-design.md#settings), the [notifications](../ux/messages.md#notifications), the [notice on Home](../ux/messages.md#home) and the [warning two days before](../research/publishing.md#cost) are settled. This plan does not repeat them.

## Decided by the owner

On 2026-12-26, in answer to questions about this plan.

| Topic | Decision |
|---|---|
| Expiry warning while the daily reminder is off | Still sent, if notifications were allowed earlier. Without permission, the notice on Home remains |

## Proposed

Waiting for the owner. Accepted if the owner has the plan carried out without changing them.

| Topic | Proposal |
|---|---|
| Time of the reminder at first | 08:00 |
| Reminder turned on, but notifications not allowed | The switch stays on, and the text with Open iPhone Settings appears. The row in Settings shows "Off" until they are allowed |
| Time of the expiry warning | Exactly 48 hours before, so at the time of day of the install, when the owner was awake |
| No expiry date, as in the simulator | About leaves out "Works until", there is no warning, and reminders are planned 7 days ahead |
| Expiry far away, as with a paid account | Reminders are planned 30 days ahead at most |
| Version | Stays 0.1.0 until P1-M64 |

## In scope

- Sound, Reminder and About in Settings, on both layouts.
- The daily reminder and the expiry warning as local notifications.
- The first notice on Home: "Deck Smash stops opening on…".

## Out of scope

- Listening to the four choices with real music, podcasts and calls, which belongs to the [audio checks in P1-M64](../phase-1/phase-1.md#p1-m64-real-device-study-audio-checks).
- Waiting 7 real days for the warning, which is [exempt](../phase-1/phase-1.md#exempt).
- The number of cards in the reminder's text, a badge on the app icon, and buttons in notifications.
- Installing the app again automatically.

## Completion checklist

- [ ] Step 1 has a recorded result: the app can read its expiry date on the owner's iPhone, and it matches the one that Xcode shows.
- [ ] Each of the four choices sets its [session options](../software-architecture.md#app). A change applies when the user returns to the card, and reaches the second device.
- [ ] Turning the reminder on asks for permission, once. The app never asks at any other moment.
- [ ] With made-up dates, reminders start on the next day with cards, come once a day, and end before the app expires. This includes a time before 04:00, a change to summer time and a deck that is done for today.
- [ ] Turning the reminder off, or changing its time, replaces all planned reminders.
- [ ] The warning is planned 48 hours before the expiry, and never in the past.
- [ ] The notice on Home appears two days before and comes first. About shows the same date.
- [ ] Installing again replaces the old warning after the app was opened once.
- [ ] Every new screen was reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [ ] On the owner's iPhone, one reminder arrives at the chosen time with the app closed.
- [ ] `make check` passes, and the affected docs are up to date.
