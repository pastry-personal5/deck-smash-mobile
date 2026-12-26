# P1-M18 execution plan: Notifications

Status: Draft

Use the optional date from [P1-M17](milestone-17-install-expiry-architecture.md) to plan the reminder and warning. See the [overview](milestone-18-notifications-overview.md#completion-checklist) for the checklist and the [architecture](milestone-18-notifications-architecture.md) for the parts.

## Order of work

Write the tests before the code in steps 1 to 3.

1. **First day with cards.** In `ApplicationTests`, check `BrowseLibrary` with cards left now, a deck done for today, different next days across decks, only new cards with a daily limit of 0, and no decks.
2. **Dates.** In `AppTests`, give `ReminderPlan` fixed dates and time zones. Check the [daily and warning cases](milestone-18-notifications-overview.md#completion-checklist), including study after midnight, the 04:00 boundary, a clock change and a reminder exactly at expiry. Open on the last day and check that a missed warning stays out of the plan while the notice in Problems remains.
3. **Permission and replacement.** Supply a test notification centre to `ReminderModel` so automated tests never ask for permission. Cover permission granted, refused, changed in iOS and still pending when the user leaves. Change the time, turn reminders off and simulate a new install with a different date. Check the full set of pending requests each time.
4. **Connect the app.** Add the Reminder row and screen. Connect the model to iOS, the settings changes and the app leaving the foreground. Check that sync and scheduling can each finish their background work.
5. **Simulator.** Review both layouts as in the checklist, including the link to iOS Settings after refusal. With permission and cards left, set a reminder one minute ahead and leave the app. Check that it arrives once.
6. **Owner's iPhone.** Run `make install`, turn on the reminder with cards left, close the app and check delivery at the chosen time. Use made-up dates for the reinstall and expiry checks.
7. **Finish.** Update [Settings](../ux-design.md#settings) and [Messages](../ux/messages.md#notifications) with accepted proposals. Remove the line about missing Settings rows. Update the [software architecture](../software-architecture.md#app), [README](../../README.md) and [Phase 1](phase-1.md). Record departures in the [changelog](changelog.md), run `make check` and record the results.
