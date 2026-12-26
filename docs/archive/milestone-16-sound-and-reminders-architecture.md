# P1-M16 architecture: Sound and reminders

Status: Archived

The [P1-M16 to P1-M18 plans](../phase-1/phase-1.md#milestones) replace this draft.

The parts that follow the sound choice, plan notifications and read the expiry date. It adds detail to the [software architecture](../software-architecture.md#app). The goal is in the [overview](milestone-16-sound-and-reminders-overview.md).

## When the user leaves the app

```mermaid
flowchart LR
    Leave["User leaves the app"] --> Model["ReminderModel"]
    Browse["BrowseLibrary"] -->|next day with cards| Model
    Expiry["AppExpiry"] -->|date| Model
    Model --> Plan["ReminderPlan"]
    Plan -->|dates| Center["iOS notifications"]
    Expiry --> Home["Notice on Home, About"]
```

iOS runs no code when a notification appears, so everything is planned in advance.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `BrowseLibrary` | Application | Also gives the first study day with cards, over all decks. `DeckSummary` and `StudyQueue` already hold the rules |
| `ChangeSetting` | Application | No change. `otherSound` can be recorded since P1-M7 |
| `CardSound` | App, `Device/` | Takes the choice instead of its fixed options |
| `AppExpiry` | App, `Device/`, new | Reads the expiry date from the signing profile |
| `ReminderPlan` | App, `Device/`, new | A pure function from the present time, the reminder's time, the first day with cards and the expiry to a list of dates |
| `ReminderModel` | App, `Settings/`, new | Permission, on or off, the time, and replacing what is planned |
| `SoundView`, `ReminderView`, `AboutView` | App, `Settings/`, new | The screens |
| `AppModel`, `Words` | App | The new notice, first in order, and the texts |

The log format, the tables and the libraries stay as they are.

## Other apps' sound

`CardSound` maps each choice to the [options in the architecture](../software-architecture.md#app). The choice is read before the audio session is turned on, each time Study comes on screen. Settings is a screen of its own, so the choice never changes while a card is visible. A choice that arrives by sync counts from the next time.

## The plan

- **The first day** is today if cards are left now, otherwise the next study day with cards. Cards that are due stay due, so every later day has cards too.
- **One date for each calendar day,** at the reminder's time, from the first day until the expiry. Dates in the past are left out.
- **A reminder before 04:00 belongs to the study day before.** Each date is therefore turned into a study day and compared with the first one.
- **Without cards at all,** there are no reminders.
- **Planned with date parts, not seconds,** so they follow the clock through summer time and travel.

The plan is made when the user leaves the app and when a setting on the Reminder screen changes. Each time, all planned notifications are removed and added anew, because the app has no others. Leaving the app also starts a sync, which can bring other due cards. They count from the next time the app is opened and left.

The work asks iOS for extra time with `BackgroundTime`, which `SyncModel` now keeps to itself.

## The expiry date

The app contains its signing profile as `embedded.mobileprovision`. It is a signed file with a [property list](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles) in plain text inside, which holds `ExpirationDate`. `AppExpiry` cuts out the property list and reads the date. Any failure gives no date, never an error.

The date is read, not calculated as 7 days after the install, because Xcode can use a profile again that is already some days old.

**Not tested yet** on iOS 27 with a free account. That is step 1.

## Kept on the device

On or off, and the time, are in `UserDefaults`. They are not in the log, because [each device keeps its own](../software-architecture.md#application). Permission is asked from iOS each time and never saved, because the user can change it there.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| One notification for each day | One that repeats every day | Reminders end if the app is not opened for a long time. In return, they skip days without cards and stop at the expiry |
| Replace all planned notifications | Changing only what differs | None found. There are at most about 30 |
| `ReminderPlan` in the app layer | Domain | It works with calendar dates of the device, which Domain never reads |
