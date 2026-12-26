# P1-M17 architecture: Install expiry

Status: Active

Problems, the side menu and About use one date from the current install. The [overview](milestone-17-install-expiry-overview.md) gives the scope and the [execution plan](milestone-17-install-expiry-execution-plan.md) the order of work.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `AppExpiry` | App, `Device/` | Reads the signing profile and returns an optional expiry date |
| `AppModel` | App | Gets the date at launch. Says whether the app is expiring and whether Problems has an item, at a given time. Keeps the results and time of the last check |
| `ProblemsView` | App, `Library/` | The known items, and the button that starts a check |
| `SideMenu` | App | The mark on the Problems button |
| `AboutView` | App, `Settings/` | The version from the app bundle, and the expiry date if known |
| `Words` | App | Writes the day and time the same way everywhere |

## Reading the date

The app bundle holds `embedded.mobileprovision`, a signed file with a [property list](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles) inside it. `AppExpiry` cuts out that list and reads `ExpirationDate`. Any failure gives no date. The simulator has no such file.

Adding seven days to the install date would be wrong, because Xcode can reuse a profile that is several days old.

## Using the date

The date cannot change while the app runs, because a new install closes it. So it is read once. It is compared with the clock whenever the side menu or Problems is drawn. No timer is needed.

[P1-M18](milestone-18-notifications-architecture.md) takes the same optional date and the same wording of the time. Each device has its own signing profile, so nothing goes in the log or the database.

## Checking the decks

The check belongs to the Problems screen and stops with it, because [it uses the audio session](milestone-11-studying-architecture.md#problems) that Study needs. The old results stay. In the background it stops too, because iOS can refuse to play fine clips there, and it starts again when the app comes back. Files found to be fine are not read again, so a second try is faster.

## Renewing the profile

Xcode keeps signing profiles in a folder of its own and uses one until it ends. A free account's profile lasts 7 days from when it was made, not from the install. `make install` therefore puts aside each profile with exactly our bundle ID that is over a day old, and Xcode asks Apple for a new one.

| When the build ends | What happens to the old profile |
|---|---|
| A new profile came | Deleted |
| No new profile, for example without internet, after an error or after Ctrl-C | Put back |
| The Mac stopped during the build | Put back by the next `make install` |

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Renew only profiles over a day old | Renewing every time | An install can have up to a day less than 7 days. Installing several times a day needs no new profile |
| Compare with the clock when drawn | A timer | Problems left open across the boundary changes only when it is drawn again |
