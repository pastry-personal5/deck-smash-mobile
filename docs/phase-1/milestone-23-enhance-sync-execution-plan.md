# P1-M23 execution plan: Enhance Sync

Status: Done

Build sync at study transitions and verify it through app and shared-folder tests. The [overview](milestone-23-enhance-sync-overview.md) holds the checklist and the [architecture](milestone-23-enhance-sync-architecture.md) defines the feedback states.

## Order of work

1. Extend the study completion path to surface the saved review IDs. Request sync when the deck is found complete while loading its summary independently.
2. Wire Home, closing Study, selecting another deck from Study and Study Now into the same queue. Exercise navigation during a grade save and rapid transitions while a pass is running. Verify that the next pass includes any saved reviews the first pass missed and that Study Now checks for incoming progress.
3. Add the Done screen panel and status on Home, Ready and Study. Reuse the existing folder picker and sync request. Delay a folder operation in a test and verify that navigation and Study controls stay responsive before sync returns. Verify that the review publication query runs off the main actor. Exercise missing folder, lost access, waiting files, offline failure, cancellation, successful retry and publication to a local folder. Verify that incoming progress affects subsequent card selection while the visible card stays in place.
4. Extend the shared-folder test so a second library sees the last review and matches the first library’s schedule. Verify retries after interruption both before the folder write and after the write but before the database records publication. Check that each review is counted once.
5. Run the affected suites together per test target through `make`. Review narrow and wide layouts on the simulators, including fast completion, slow sync, leaving mid-session, switching decks, large text and dark mode. For a live iCloud Drive check, use a test deck and compare progress on the paired devices when available. Record the result or note that the existing [Phase 1 device exemption](phase-1.md#exempt) applies.
6. Update the [UX design](../ux-design.md), [messages](../ux/messages.md), [software architecture](../software-architecture.md) and [README](../../README.md). Run `make check` and record the results in the checklist.
