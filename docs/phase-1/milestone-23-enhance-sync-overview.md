# P1-M23 overview: Enhance Sync

Status: Done

Start sync immediately at study transitions, including finishing a deck, going Home, switching decks and starting Study. Show active sync and what to do if progress is still waiting.

## In scope

- Show a sync panel as part of the Done screen on iPhone and iPad. Keep the study summary and the existing way back to Home or the deck list.
- Request sync on return to Home, when closing or switching away from a deck mid-session, and when tapping Study Now. A new session also checks for incoming progress, even if this device has no reviews to send.
- Show sync activity and any needed action on Home or Ready, with a compact status in Study. Keep navigation and grading available while sync runs.
- Keep sync file and database operations off the main actor, including the new checks for whether reviews reached the folder.
- Show “Syncing…” on first display if a folder is configured. Dismiss the panel on success and show feedback while progress is waiting or when an error occurs.
- Offer Retry for a failed attempt and Choose Sync Folder if the folder is missing or inaccessible. Keep offline study and navigation available.
- Keep iCloud Drive as the transport. No Cloudflare Worker or remote function is required.

## Completion checklist

- [x] The final grade is stored before sync is requested. Study signals Done before fetching its summary. `finishingADeckSyncs` and `finalGradeFollowsAnInFlightWrite` exercise completion.
- [x] Finishing during an existing sync triggers a follow-up pass. `finalGradeFollowsAnInFlightWrite` holds the first write until the last grade is saved and verifies all eight reviews in the folder.
- [x] Returning Home, changing decks and starting Study request sync. `homeDuringAGradeSavePublishesTheGrade`, `switchingAndStartingAnotherDeckSyncs` and `WideWindowTests` exercise the navigation paths.
- [x] Rapid transitions share the sync queue. Study startup pulls remote changes, and sync leaves a card already on screen in place. See `switchingAndStartingAnotherDeckSyncs` and `studyEndsAfterTheGradeIfItsDeckIsGone`.
- [x] The off-main-actor write in `finalGradeFollowsAnInFlightWrite` stays paused while the app accepts a grade. Review publication queries use an off-main-actor entry point.
- [x] The sync model tests cover missing and changed folders, waiting files, local folder publication and retry after a failed write. `publishReviewAfterInterruptedWrite` covers interruption before and after the folder write.
- [x] A second library reads the same review IDs and deck summary in `finalGradeFollowsAnInFlightWrite`. `publishReviewAfterInterruptedWrite` checks that the review is counted once.
- [x] Reviewed Home, Ready, Study and Done with the bundled sample decks on iPhone 17e and iPad mini simulators. Rechecked Done in dark mode at the largest text size. The iPhone Home button sits below the scrollable content and the iPad shows one folder action beside the list.
- [x] `make check` passed with 264 package tests and 130 app tests. The final layout check reran all app tests while the package suite was up to date. The UX, messages, architecture and README describe the shipped behavior.

The shared-folder tests use a local folder. Live iCloud Drive delivery on physical devices remains covered by the [Phase 1 device exemption](phase-1.md#exempt).
