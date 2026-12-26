# P1-M18 architecture: Notifications

Status: Active

One plan covers the daily reminder and the expiry warning. See the [overview](milestone-18-notifications-overview.md) for the decisions and the [execution plan](milestone-18-notifications-execution-plan.md) for the checks.

## When the user leaves the app

```mermaid
flowchart LR
    Leave["User leaves the app"] --> Model["ReminderModel"]
    Settings["Reminder setting changes"] --> Model
    Browse["BrowseLibrary"] -->|first study day with cards| Model
    Expiry["AppExpiry from P1-M17"] -->|optional date| Model
    Model --> Plan["ReminderPlan"]
    Plan -->|reminders and warning| Center["Pending iOS notifications"]
```

## Parts

| Part | Layer | What it does |
|---|---|---|
| `BrowseLibrary` | Application | Given a `Moment`, returns the first `StudyDay` with cards across all decks, or none |
| `ReminderPlan` | App, `Device/` | A pure function of the current time, calendar, reminder setting, first study day and optional expiry. Returns the notifications to plan as plain values, so tests can compare them |
| `NotificationCentre` | App, `Device/` | A struct of closures around `UNUserNotificationCenter`: read permission, ask for it, list, add and remove pending requests. Tests pass their own closures |
| `ReminderModel` | App, `Settings/` | Keeps the switch and time, reads and requests permission, and replaces what is pending |
| `BackgroundTime` | App, `Device/` | Moves out of `SyncModel`, where it is private. Its task name becomes a parameter |
| `AppModel` | App | Owns `ReminderModel`, passes on the [expiry date](milestone-17-install-expiry-architecture.md#using-the-date), and tells it when the app opens and when the user leaves |
| `ReminderView`, `SettingsView`, `Words` | App | The Reminder screen, its Settings row and the [notification texts](../ux/messages.md#notifications). The warning names the same day and time as Problems. Its text is shorter, because iOS shows one line of title and two of text |

`NotificationCentre` is not a protocol, because [only an inner layer may need one](../software-architecture.md#rules). `Services` passes `study` as a closure in the same way.

## The first day with cards

`BrowseLibrary` makes one `DeckSummary` from the cards of all decks, as `today(at:)` does with `StudyQueue`. This applies the daily limit and the sibling rule across decks.

| The summary says | First day |
|---|---|
| Any of the three numbers is above 0 | Today |
| `.tomorrow` | The next study day |
| `.later(day)` | That day |
| No next cards | None |

`newCards` in this summary describes only one deck, so it is not used.

## Two independent decisions

**Daily reminders.** Without further study, cards stay due, so every day from the first one has cards. If the reminder is off or there is no such day, there are no daily reminders.

For each calendar day:

1. Let the calendar turn the chosen time into a real instant. When summer time skips that time, take the next one that exists. When it occurs twice, take the first.
2. Find the study day of that instant with the [Domain rule](../software-architecture.md#domain), using the UTC offset at that instant. Before 04:00 it is the previous study day.
3. Keep it if its study day is not before the first one, it lies in the future, it is before expiry, and it is within the [limit](milestone-18-notifications-overview.md#decided-for-this-milestone), counted from now.

**Expiry warning.** Use the expiry instant and the [lead time](milestone-18-notifications-overview.md#decided-for-this-milestone). Leave the warning out if the date is unknown or the warning time has passed. The [owner's decision](milestone-18-notifications-overview.md#decided-by-the-owner) applies regardless of the reminder setting or the first day with cards.

| Notification | Identifier | Trigger |
|---|---|---|
| Reminder | One per calendar day, made from its date | `UNCalendarNotificationTrigger` with month, day, hour and minute from step 1. It has no time zone, so it follows the device's clock when the user travels. The year is left out, because it depends on the kind of calendar set in iOS |
| Warning | One fixed identifier | `UNTimeIntervalNotificationTrigger`, because expiry is the same instant everywhere |

Neither repeats. At most 31 requests are pending. iOS keeps 64.

## Settings and permission

- **Kept on each device.** The switch, and the time as minutes after midnight, live in `UserDefaults`. A `Date` would shift with the time zone. Tests pass their own `UserDefaults`.
- **Permission is read from iOS and never saved.** Read it when the app opens or comes back, when Settings opens, and before each replacement.
- **Only turning on the reminder asks,** for alerts and sound. If iOS has never asked, for example after moving to a new iPhone from a backup, the switch can be on without permission. The screen then shows the same message as after a refusal. Turning the switch off and on asks.
- **Without permission, nothing stays pending.**
- **The link** uses `UIApplication.openNotificationSettingsURLString`, which opens the notification settings of Deck Smash.

## Replacing what is pending

Replace when the user leaves the app, when a Reminder setting changes and when a permission request ends.

- **One replacement at a time.** A request during a replacement makes it run once more, as `SyncModel.request()` does. Each run reads the settings again, so an old plan cannot win and turning the time wheel does not start many runs.
- **Add first, then remove.** Adding a request replaces the pending one with the same identifier. Afterwards remove the identifiers that are not in the new plan. If iOS stops the app halfway, no notification is lost. Removing everything first could lose the warning, and Apple documents removal as asynchronous.
- **After New Cards has saved.** Leaving the app also saves a typed daily limit, which can change the first day. Plan after `newCards.save()` in the same task.
- **Background time** is requested in `AppModel`, before New Cards saves, and ends after the replacement. Sync asks for its own.
- **If the decks cannot be read,** leave everything pending as it is. With the reminder off, the decks are not read at all.
- **After a startup problem,** `ReminderModel` lets go of `BrowseLibrary` like the other models, because a fresh start needs the database closed.

Leaving also starts a sync. Cards that arrive after the library was read count the next time the user opens and leaves the app.

## While the app is open

Apple's documentation says that without a delegate, iOS shows a notification over the open app. With a delegate that does not implement [`willPresent`](https://developer.apple.com/documentation/usernotifications/unusernotificationcenterdelegate/usernotificationcenter(_:willpresent:withcompletionhandler:)), it stays silent. So an empty delegate is enough for the [behaviour we want](milestone-18-notifications-overview.md#decided-for-this-milestone). Set it in `DeckSmashApp.init`, before launch ends, and keep a reference, because iOS holds it weakly.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| One request per calendar day | One that repeats every day | Reminders run out if the app stays closed beyond the plan. In return, they skip days without cards and stop before expiry |
| Replace both kinds together | Changing only what differs | Each replacement must also consider the warning, even with reminders off |
| Keep `ReminderPlan` in the app | Domain | The device calendar determines notification times, and Domain never reads it. Its tests run in `AppTests` |
