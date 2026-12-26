# P1-M17 architecture: Install expiry

Status: Draft

Home and About use one date from the current install. The [overview](milestone-17-install-expiry-overview.md) gives the scope and the [execution plan](milestone-17-install-expiry-execution-plan.md) describes how to verify the date.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `AppExpiry` | App, `Device/` | Reads the signing profile and returns an optional expiry date |
| `AppModel` | App | Reads the date at launch and puts the [expiry notice](../ux/messages.md#home) first when it applies |
| `SettingsView`, `AboutView` | App, `Settings/` | Read the version from the app bundle and show the expiry date in About when available |
| `Words` | App | Formats the date consistently on Home and in About |

## Reading the date

The first step is to check this approach on the owner's iPhone with a free account. Xcode can reuse a profile that is already several days old, so adding seven days to the install date would give the wrong answer.

Read `embedded.mobileprovision` from the app bundle. Extract the [property list](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles) inside it and read `ExpirationDate`. Keep the part that takes bytes and returns a date separate from opening the file so tests can supply made-up profiles. Any failure gives no date.

## Using the date

Keep the date in memory for this install. Compare it with the current time when deciding which notices to show, including on return to the app. The notice can appear alongside sync notices and never depends on notification permission.

[P1-M18](milestone-18-notifications-architecture.md) takes the same optional date to plan both kinds of notification. Each device has its own signing profile, so nothing goes in the log or the database.
