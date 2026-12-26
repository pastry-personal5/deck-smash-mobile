# iCloud sync

Status: Done

How decks, audio and progress move between an iPhone and an iPad without AnkiWeb and without Apple's paid developer program. Researched and decided 2026-12-25. Folder access [works on the owner's iPhone](#tested-on-an-iphone). The finished sync has not been tried on a real device, and [does not have to be](../phase-1/phase-1.md#exempt) for version 1.0.0.

## Decision

**Sync through a folder in iCloud Drive that the user picks.** The app keeps decks and reviews there as files, and iOS copies them between devices.

Normal iCloud sync for apps (CloudKit) is ruled out: it needs the [paid program](publishing.md#cost), which the owner declined. AnkiWeb is ruled out too: its [terms](https://ankiweb.net/account/terms) allow only approved clients.

The owner confirmed on 2026-12-25 that iCloud Drive works with their accounts. Apple documents that an app can [keep access to a picked folder](https://developer.apple.com/documentation/uikit/providing-access-to-directories). An app signed with a free account [keeps that access too](#tested-on-an-iphone).

## How it works

The design is in [Data and sync](../architecture/data-and-sync.md). It rests on these points:

- **Each install writes only its own files**, a new one each month. Two devices never change the same file, so iCloud has no conflicts to resolve. Others use the same [one file per device, split into chunks](https://tonsky.me/blog/crdt-filesync/) design.
- **Due dates are not stored.** Each device calculates them from the reviews.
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
- **iCloud Drive decides when files arrive.** Studying on the second device right away may show old due dates until the files arrive. In [our test](#tested-on-an-iphone) one change took minutes.

## Tested on an iPhone

Tested on the owner's iPhone on 2026-12-26 with a throwaway app signed with a free account. The app saved a minimal bookmark of the picked folder and used file coordination.

- **Access remains** after a force-quit, after restarting the iPhone, and after installing over the old copy on the same day. The bookmark was never stale, and the app could read and write each time without asking.
- **Files travel both ways** between the Mac and the iPhone.
- **Files not on the phone are downloaded.** After `startDownloadingUbiquitousItem`, a coordinated read waited for the file. A 30 MB file took 4 seconds the first time, and 2.5 seconds after "Remove Download" in Files.
- **Changes can be slow.** The first file reached the Mac within two minutes. A later version took over 3 minutes, and two newer ones had not arrived by then. The phone called its own copy current the whole time, so that status does not tell the app whether other devices have the change.

## Tests needed on real devices

1. With a free account, pick an iCloud Drive folder, restart the app, and read and write there again. [Done, it works](#tested-on-an-iphone).
2. Reinstall the app after 7 days. Check that its data and folder access remain.
3. Study on both devices offline, reconnect, and compare due dates.
4. Copy a 30 MB deck to the second device and time it.

Test 2 needs 7 real days, and tests 3 and 4 need two real devices. All three are [exempt in version 1.0.0](../phase-1/phase-1.md#exempt).

If folder access ever stops working, the fallbacks are syncing over the same Wi-Fi or saving and restoring a backup file.

## If the owner joins the paid program later

The same files map directly to CloudKit records, so the change stays small.

| Option | Fit |
|---|---|
| [CKSyncEngine](https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5) | Best: few record types, full control. Up to 250 records per batch and [1 MB per record](https://developer.apple.com/documentation/cloudkit/ckrecord), not counting files |
| [SQLiteData](https://github.com/pointfreeco/sqlite-data) | Good, but adds many packages, and "last edit wins" is its only merge rule |
| [SwiftData with iCloud](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices) | Weak: little control, and developers report [stalled first syncs](https://developer.apple.com/forums/thread/817386) |

Two things to check then: the file size limit, which an [archived Apple page](https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/PropertyMetrics.html) gives as 50 MB for web requests only, and [slow first syncs caused by old deletions](https://mjtsai.com/blog/2026/04/01/cksyncengine/).
