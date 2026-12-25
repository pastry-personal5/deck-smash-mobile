# iCloud sync

Status: Done

How decks, audio and progress move between an iPhone and an iPad without AnkiWeb and without Apple's paid developer program. Researched and decided 2026-12-25. Nothing here has run on a device yet.

## Decision

**Sync through a folder in iCloud Drive that the user picks.** The app keeps decks and reviews there as files, and iOS copies them between devices.

Normal iCloud sync for apps (CloudKit) is ruled out: it needs the [paid program](publishing.md#cost), which the owner declined.

The owner confirmed on 2026-12-25 that iCloud Drive works with their accounts. Apple documents that an app can [keep access to a picked folder](https://developer.apple.com/documentation/uikit/providing-access-to-directories). Access from an app signed with a free account is still untested, so check it first when coding starts.

## How it works

| Data | In the folder | When two devices disagree |
|---|---|---|
| Deck with audio | The imported package, unchanged | Later import wins, using [Anki's note rules](anki-formats.md#importing-the-same-deck-again) |
| Reviews | One set of files per device, only ever added to | No conflict; keep both |
| Deck settings | One file per device | Latest change wins |
| Due dates | Not stored | Recalculated on each device |

- **Each device writes only its own files.** Two devices never change the same file, so iCloud has no conflicts to resolve.
- **Each review entry** holds the card, time, button and time zone offset. Identify a card by its deck name, note `guid` and card number, so that [repeated words](study-experience.md#repeated-words) keep separate progress in each unit.
- **Start a new review file each month.** One entry is about 130 bytes, so 200 reviews a day make about 10 MB a year. Small files avoid uploading old reviews again. Others use the same [one file per device, split into chunks](https://tonsky.me/blog/crdt-filesync/) design.
- **Give each install its own random ID** in the file name. A reinstalled or restored app must never write to a file another install uses.
- **Skip a broken last line.** A file may arrive while it is half written.
- **The app's database stays on the device.** Never put a SQLite file in the shared folder.
- **The folder is also the backup.** It is outside the app, so it survives the app being deleted.

## Why reviews can be merged

Each device puts all reviews in time order and runs FSRS again.

- Tested: both merge orders gave the same result.
- Tested: 10,000 cards with 10 reviews each took 2.4 seconds on a Mac. Normally only changed cards need this.

Anki does it differently: it merges review history but [keeps the most recently answered card state](https://docs.ankiweb.net/manual/syncing.md#conflicts). The state can then ignore a review made on the other device.

## What to handle

- **Pick the folder once on each device.** Access [does not carry over](https://developer.apple.com/forums/thread/127729) from one device to another.
- **Access can be lost.** An Apple engineer advises planning for [when, not if](https://developer.apple.com/forums/thread/849439), saved folder access fails. Ask for the folder again, and keep studying from local data meanwhile.
- **Files may not be downloaded yet.** [Request the download](https://developer.apple.com/documentation/foundation/filemanager/startdownloadingubiquitousitem(at:)) and show that the app is waiting. Do not treat a missing file as deleted.
- **No background sync is planned.** Sync [when the app opens, after studying a deck, when the user leaves the app](../software-architecture.md#main-flows), and on request. Show the last sync time.
- **iCloud Drive decides when files arrive.** Studying on the second device right away may show old due dates until the files arrive.

## Tests needed on real devices

1. With a free account, pick an iCloud Drive folder, restart the app, and read and write there again.
2. Reinstall the app after 7 days. Check that its data and folder access remain.
3. Study on both devices offline, reconnect, and compare due dates.
4. Copy a 30 MB deck to the second device and time it.

Tests 3 and 4 need two real devices and are [exempt in version 1.0.0](../phase-1/phase-1.md#exempt).

If test 1 fails, the fallbacks are syncing over the same Wi-Fi or saving and restoring a backup file.

## If the owner joins the paid program later

The same files map directly to CloudKit records, so the change stays small.

| Option | Fit |
|---|---|
| [CKSyncEngine](https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5) | Best: few record types, full control. Up to 250 records per batch and [1 MB per record](https://developer.apple.com/documentation/cloudkit/ckrecord), not counting files |
| [SQLiteData](https://github.com/pointfreeco/sqlite-data) | Good, but adds many packages, and "last edit wins" is its only merge rule |
| [SwiftData with iCloud](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices) | Weak: little control, and developers report [stalled first syncs](https://developer.apple.com/forums/thread/817386) |

Two things to check then: the file size limit, which an [archived Apple page](https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/PropertyMetrics.html) gives as 50 MB for web requests only, and [slow first syncs caused by old deletions](https://mjtsai.com/blog/2026/04/01/cksyncengine/).
