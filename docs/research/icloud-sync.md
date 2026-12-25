# iCloud sync

Status: Active

How decks, audio and progress can sync between a person's devices through iCloud, without AnkiWeb. Researched 2026-12-25. Nothing here has run against iCloud yet.

## Conclusion

**Sync each imported deck as one file, and each review as one small record.** Work out due dates on each device from the reviews.

This keeps two devices from overwriting each other, and it keeps the number of iCloud records small. It needs the paid [Apple Developer Program](publishing.md#cost).

## Why this shape

**Reviews are only ever added.** If a phone and an iPad both study offline, the merged list simply holds both sets of reviews. Each device sorts them by time and runs FSRS again.

- Tested: both merge orders gave the same result.
- Tested: 10,000 cards with 10 reviews each took 2.4 seconds on a Mac. Normally only changed cards need this.

Anki does it differently: it merges review history but [keeps the most recently answered card state](https://docs.ankiweb.net/manual/syncing.md#conflicts). The state can then ignore a review made on the other device.

**Decks rarely change.** The app has no card editing, so the deck file can stay as imported. A 1,000-card deck with 3,000 clips is one record this way. Stored separately, its notes, cards and clips would be about 5,000 records.

## What to sync

| Data | Form | When two devices disagree |
|---|---|---|
| Deck package with audio | One file per import | Later import wins, using [Anki's note rules](anki-formats.md#importing-the-same-deck-again) |
| Review | One record: card, time, button, time zone offset | No conflict; keep both |
| Undo | A new record that cancels a review | No conflict |
| Deck settings | One record per deck | Latest change wins |
| Due dates | Not synced | Recalculated |

Identify a card by its note `guid` and card number. These stay the same on every device and after re-import.

Avoid deleting records. Developers report that CloudKit [replays old deletions](https://mjtsai.com/blog/2026/04/01/cksyncengine/) to new devices, which made first syncs take hours for one app.

## Options

| | Fit | Main drawbacks |
|---|---|---|
| **[CKSyncEngine](https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5)** (Apple, iOS 17+) | Best: few record types, full control | We write storage and conflict code |
| [SQLiteData](https://github.com/pointfreeco/sqlite-data) (MIT, built on CKSyncEngine) | Good: syncs SQLite tables for us | Many added packages; unique columns not allowed; "last edit wins" is the only merge rule |
| [SwiftData with iCloud](https://developer.apple.com/documentation/swiftdata/syncing-model-data-across-a-persons-devices) | Weak | No unique values, all relationships optional, little control; developers report [slow or stalled first syncs](https://developer.apple.com/forums/thread/817386) |
| Files in iCloud Drive | Possible for deck files | Not researched in depth; also needs the paid program |

Recommendation: CKSyncEngine. Our data needs only three or four record types, so the extra library saves little. P1-M2 makes the final choice.

## Limits

| Limit | Value | Source |
|---|---|---|
| Records per batch | 250 | [CKSyncEngine](https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5) |
| Record size, not counting files | 1 MB | [CKRecord](https://developer.apple.com/documentation/cloudkit/ckrecord) |
| File size | **Unclear** | Apple's [archived web page](https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/PropertyMetrics.html) says 50 MB for web requests; none found for apps |
| Storage | The user's own iCloud space; 5 GB is free | [Apple](https://support.apple.com/en-us/108047) |

Our 1,000-card test deck is 30.6 MB, so a larger one may pass 50 MB. If apps have the same limit, split the file into parts.

Sync timing is [up to iOS](https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5) and can be delayed on low battery or a poor connection. Also request a sync when the app opens, and show the last sync time.

## Tests still needed

These need the paid program and two devices:

1. Sync a file larger than 50 MB.
2. Study on both devices offline, reconnect, and compare due dates.
3. Set up a new device and time the first sync.
4. Fill iCloud storage and check that no reviews are lost.
