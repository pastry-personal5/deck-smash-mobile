# P1-M23 architecture: Enhance Sync

Status: Done

Connect study completion, navigation and Study startup to the existing sync queue. The [sync folder and merge rules](../architecture/data-and-sync.md#sync-folder) apply.

## From final grade to the sync folder

1. `StudySession` saves each review through `Journal`. Track the saved review entry IDs for this session so sync can check the exact progress it owes. If saving the final grade fails, keep the existing retry on the card.
2. `StudyModel` signals completion once the next-card check confirms that the deck is done. It calls `onDone` before fetching the summary, so the request and initial status can appear immediately.
3. `AppModel` requests sync and presents the state of that request. `SyncModel` continues to serialize sync. A pass that began before the request may have already read its batch of unpublished reviews, so check publication after the pass that covers those reviews.
4. Confirm publication using the saved reviews’ publication markers for the current folder. The folder write precedes marking those reviews published. A changed folder resets those markers, so ignore results from a superseded folder. The global last-sync timestamp remains a separate measure of the whole folder.

## Navigation and Study startup

- Request sync on the Home action in both layouts, including the wide layout where Home can leave the study pane visible. Use actual navigation and study actions as the triggers so view recreation does not start extra work.
- Request sync when closing Study or selecting another deck from it. Keep the outgoing session’s review IDs with the sync request after Study is dismissed. If a grade is still saving, include it on successful commit and request a follow-up if the current pass missed it. A failed save adds no review and keeps the existing grade recovery behavior.
- Request sync when Study Now starts a session, even with no unpublished reviews. Open Study without waiting for iCloud. Apply incoming progress to the deck list, Ready counts and subsequent card selection. Keep a card already on screen stable.
- Coalesce overlapping requests through `SyncModel`. Rapid Home, deck selection and Study Now actions may share a pass if it covers their requests and saved reviews.

## Execution

`SyncWithFolder.sync`, `choose` and `status` already use `@concurrent` entry points for folder access, file coordination and database work. Run the new review publication checks off the main actor too. `SyncModel` stays on the main actor to serialize requests and publish UI state. Preserve the existing iOS background time allowance for an in-flight sync when the app leaves the foreground.

## Feedback

| Condition | Feedback and action |
|---|---|
| Requested or running | Show “Syncing…” with a progress indicator from the first render |
| Session reviews written to the configured folder, or a successful sync with no reviews to publish | Dismiss the study sync panel |
| Reviews still waiting, including an unavailable log file | Confirm the reviews are saved on this device and still waiting to sync. Keep existing foreground polling for waiting files |
| Sync failed or was interrupted before publication | Confirm the reviews are saved on this device and offer Retry |
| Folder missing or access lost | Confirm the reviews are saved on this device and offer Choose Sync Folder through the existing picker |

Use the Done panel in narrow and wide layouts. Home and Ready show the current state and applicable actions. While a card is on screen, use compact status that leaves the card and grade buttons available. Navigation leaves the request with `SyncModel` and the pending reviews in the journal. Reserve the existing deleted-deck flow for a deck removed on another device.
