# P1-M18 execution plan: Notifications

Status: Active

Use the optional date from [P1-M17](milestone-17-install-expiry-architecture.md) to plan the reminder and warning. See the [overview](milestone-18-notifications-overview.md#completion-checklist) for the checklist and the [architecture](milestone-18-notifications-architecture.md) for the parts.

## Order of work

Write the tests before the code in steps 1 to 3.

1. **First day with cards.** In `BrowseLibraryTests`, check cards left now, a deck done for today, different next days across decks, a pair of directions in two decks, only new cards with a daily limit of 0, and no decks. Run `make test-kit ONLY='BrowseLibraryTests'`.
2. **Dates.** In a new suite `ReminderPlanTests` in `AppTests`, give `ReminderPlan` fixed dates and calendars. Run `make test-app ONLY='ReminderPlanTests'`. Check:
   - A chosen time already past today, study after midnight, and times just before and at 04:00.
   - A time that summer time skips and one that occurs twice.
   - A reminder just before and exactly at expiry, no expiry, and a distant one.
   - The warning just before, at and after its time, with the reminder on, with it off and with no cards. On the last day, a missed warning stays out of the plan while the notice in Problems remains.
3. **Permission and replacement.** Move `BackgroundTime`. In a new suite `ReminderModelTests`, pass a made-up `NotificationCentre` and `UserDefaults`, so tests never ask for permission or share state. Compare all pending requests after each case:
   - Permission granted, refused, changed in iOS, and still pending when the user leaves.
   - The reminder turned off, the time changed several times in a row, and a change during a replacement.
   - A new install with a later date, and with none.
   - A typed daily limit of 0 when the user leaves, and decks that cannot be read.
   - The switch and time after creating the model again.
4. **Connect the app.** Add the delegate, the Reminder row and the screen. Connect `ReminderModel` to `AppModel`, including `fail`. Run `make test-app ONLY='ReminderPlanTests ReminderModelTests AppModelTests SyncModelTests'`.
5. **Simulator, screens.** Review both layouts as in the checklist, including the message after refusal and its link to iOS Settings.
6. **Simulator, delivery.** With permission and cards left:
   - Set the reminder one minute ahead and leave the app. It arrives once. Tap it.
   - Set it again and stay in the app. Nothing appears.
   - Copy in a made-up profile that ends in 48 hours and 3 minutes, as in [P1-M17, step 6](milestone-17-install-expiry-execution-plan.md#order-of-work). Turn the reminder off, open and leave the app. The warning arrives and names the same time as About.
   - Repeat with a later date before the warning is due. The old warning does not arrive.
7. **Owner's iPhone.** Run `make install`, turn on the reminder with cards left, close the app and check delivery at the chosen time.
8. **Finish.** Update the docs below, run `make check` and record the results. Record departures in the [changelog](changelog.md).

## Docs to update

- [UX design](../ux-design.md#settings): the accepted proposals. Remove the line about missing Settings rows.
- [Messages](../ux/messages.md#notifications): the line "Only on this iPhone." and what happens while the app is open.
- [Software architecture](../software-architecture.md#app): the parts, and what is replaced when.
- [Overview](milestone-18-notifications-overview.md), [Phase 1](phase-1.md) and [README](../../README.md): the status and the new feature.

## Watch out for

- **Time passes in steps 6 and 7.** A reminder set for the current minute is planned for tomorrow.
- **Grades are permanent.** Do not grade the owner's cards for a check. Leaving the app is enough.
- **Force quitting** from the app switcher keeps pending notifications. Leave the app first, so that the plan is current.

## Results

Checked on 2026-12-27.

- **`make check`:** 263 package tests and 119 app tests passed.
- **Screens:** iPhone 18 Pro and iPad mini in the simulator, in light mode at the normal text size and in dark mode at the largest, after refusing permission. Allowing notifications in iOS removed the message.
- **Delivery in the simulator:** the reminder arrived once with the app in the background, and nothing appeared with the app open. With a made-up profile and the reminder off, the warning arrived 48 hours before the end. Tapping it opened the app. After a later profile, the old warning did not arrive.
- **Found in the review:** iOS cut off the date in the warning, so its [text is shorter](changelog.md#2026-12-27) than in Problems.
- **Link to iOS Settings:** iOS received the address of the notification settings of Deck Smash, but the simulator showed only the first page of Settings. Check it on the iPhone.
- **Still open:** one reminder on the owner's iPhone at the chosen time.
