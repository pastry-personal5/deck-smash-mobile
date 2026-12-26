# P1-M18 overview: Notifications

Status: Draft

Remind the user to study and warn when the install is about to expire. The [architecture](milestone-18-notifications-architecture.md) covers both notifications and the [execution plan](milestone-18-notifications-execution-plan.md) gives the checks.

## Goal

With permission, the user can get the [two notifications](../ux/messages.md#notifications) while the app is closed. Both use the expiry date from [P1-M17](milestone-17-install-expiry-overview.md). This is the last planned feature before [P1-M64](phase-1.md#milestones).

## Decided by the owner

On 2026-12-26, for the original P1-M16 plan.

| Topic | Decision |
|---|---|
| Expiry warning while the daily reminder is off | Still sent, if notifications were allowed earlier. Without permission, the [notice in Problems](../ux/messages.md#problems) remains. It was on Home until the owner [moved it](milestone-17-install-expiry-overview.md#decided-by-the-owner) |

## Proposed

These proposals await review. They are accepted if the owner asks to carry out the plan unchanged.

| Topic | Proposal |
|---|---|
| Initial reminder time | 08:00 |
| Reminder turned on, but notifications not allowed | The switch stays on and the [message with Open iPhone Settings](../ux/messages.md#notifications) appears. The Settings row shows "Off" until permission is granted |
| Time of the expiry warning | Exactly 48 hours before expiry, when Problems starts to show its notice. This is the time of day when the signing profile was made, so the owner was probably awake |
| No expiry date, as in the simulator | Skip the warning and plan reminders 7 days ahead |
| Expiry far away, as with a paid account | Plan reminders at most 30 days ahead |
| Sound | Both notifications use the iOS default sound |
| The app is open at that moment | Nothing appears, so study is not interrupted. The mark on Problems shows the expiry |
| Tapping a notification | Opens the app as its icon does, on the screen where the user left it |

## In scope

- [Reminder in Settings](../ux-design.md#settings) on both layouts, including the switch, time and notification permission.
- Finding the first study day with cards across all decks on this device.
- Scheduling and replacing both kinds of local notification.

## Out of scope

- Reading the signing profile, About and the notice in Problems belong to [P1-M17](milestone-17-install-expiry-overview.md).
- Card counts in the reminder, an app icon badge and buttons in notifications.
- Removing notifications that have already arrived.
- Reminders that know about study on another device before this one has synced.
- Automatic reinstall and [tests that take 7 real days](phase-1.md#exempt).

## Completion checklist

- [ ] The reminder starts off. Only turning it on asks for permission. The screen and Settings row reflect permission being granted, refused or changed later in iOS.
- [ ] The switch and time survive a restart. They are not in the log, so other devices keep their own.
- [ ] With fixed dates, reminders start on the first study day with cards, come once per calendar day and stop before expiry. Tests cover a time before 04:00, summer time, a deck done for today, no cards, and the proposed limits with missing or distant expiry dates.
- [ ] Turning the reminder off or changing its time replaces the pending reminders. Leaving the app while the permission prompt is open cannot restore an old plan.
- [ ] A daily limit typed just before leaving counts. If the decks cannot be read, the pending notifications stay.
- [ ] The warning is planned 48 hours before expiry and never in the past. It follows the [owner's decision](#decided-by-the-owner) even with no cards.
- [ ] After a reinstall, opening and leaving the app once replaces the old warning. A missing expiry date leaves no warning.
- [ ] In the simulator, a reminder and, with a made-up profile, the warning each arrive once with the app in the background. Neither appears while the app is open.
- [ ] The Reminder row and screen were reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [ ] On the owner's iPhone, one reminder arrives at the chosen time with the app closed.
- [ ] `make check` passes and the affected docs are up to date.
