# P1-M18 architecture: Notifications

Status: Draft

One plan covers the daily reminder and the expiry warning. See the [overview](milestone-18-notifications-overview.md) for the decisions and proposals and the [execution plan](milestone-18-notifications-execution-plan.md) for the checks.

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
| `BrowseLibrary` | Application | Given a `Moment`, returns the first `StudyDay` with cards across all decks, or none. Reuses `DeckSummary` and `StudyQueue` |
| `AppModel` | App | Passes on the [expiry date](milestone-17-install-expiry-architecture.md#using-the-date) and tells `ReminderModel` when the user leaves |
| `ReminderPlan` | App, `Device/` | A pure function of the current time, calendar, reminder setting, first study day and optional expiry. Returns the reminder dates and a separate optional warning date |
| `ReminderModel` | App, `Settings/` | Reads permission and settings, asks for permission when appropriate and replaces pending notifications through the supplied notification centre |
| `ReminderView`, `SettingsView`, `Words` | App | The reminder controls, Settings row and [notification texts](../ux/messages.md#notifications). The warning names the day and time as Problems does |

## Two independent decisions

**Daily reminders.** The first study day is today if cards remain, otherwise the next day with cards. Without further study, those cards stay due. If the reminder is off or there is no such day, there are no daily reminders.

For each calendar day, form the chosen local time and check its study day against the first one. Before 04:00 the date still belongs to the previous study day. Use the [Domain rule](../software-architecture.md#domain) with the offset for that date. Skip past times and anything at or after expiry. Apply the [proposed limits](milestone-18-notifications-overview.md#proposed) to the daily reminders only.

**Expiry warning.** Use the expiry instant and the [proposed lead time](milestone-18-notifications-overview.md#proposed). Leave the warning out if the date is unknown or the warning time has passed. The [owner's decision](milestone-18-notifications-overview.md#decided-by-the-owner) applies regardless of the daily reminder setting or the first day with cards.

## Permission and replacement

The switch and time live in `UserDefaults` on each device. Read permission from iOS whenever it matters, including on return from iOS Settings. Only turning on the daily reminder can request permission. Without permission neither notification is scheduled.

Rebuild the plan when the user leaves the app and when a Reminder setting changes. Use the latest settings when a permission request finishes. Coordinate replacements so an older request cannot overwrite a newer one. Replace all pending notifications together, including when the new list is empty. These are the app's only notifications.

Reuse `BackgroundTime`, now private to `SyncModel`, to ask for time to finish. Leaving also starts a sync. Cards that arrive after the library was read count the next time the user opens and leaves the app.

## Decisions

| Choice | Reason | Cost |
|---|---|---|
| One request per calendar day, with local date parts | iOS delivers it without running the app. The chosen time follows the clock through summer time and travel | Reminders run out if the app stays closed beyond the plan |
| Replace both kinds together | A time change or reinstall can leave obsolete requests | Each replacement must also consider the warning, even with reminders off |
| Keep `ReminderPlan` in the app | The device calendar determines notification times. Domain and Application receive time from the caller | Calendar tests run in `AppTests` |
