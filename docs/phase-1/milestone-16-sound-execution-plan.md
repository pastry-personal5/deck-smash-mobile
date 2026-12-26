# P1-M16 execution plan: Sound

Status: Active

How to check the setting, the audio session and the screen. See the [overview](milestone-16-sound-overview.md#completion-checklist) for the checklist and the [architecture](milestone-16-sound-architecture.md) for the parts.

## Order of work

1. **Saving and sync.** In `ApplicationTests`, change `otherSound`, reopen the store and sync with a second library. Start with a fresh library and check the default. Save a nondefault value, verify it after reopening and after sync, then send `.otherSound(nil)` from the second library and verify the default on both sides. Reuse `ChangeSetting`.
2. **The choice on screen.** In `AppTests`, cover loading, a failed save and a change received by sync. Check that a successful save requests sync and a failed save restores both the checkmark and explanation, shows the setting alert and allows a retry. Delay a reload across a save and verify the final selection matches the store. Then connect `SoundModel` to `AppModel` as for `AskAIModel`.
3. **The session.** Extend `CardSoundTests` before changing playback. Try every choice, then switch from lowering music to "Pause everything" and check that the old options are cleared. Keep session checks in the existing serialized suite. Wait for queued work to finish before inspecting the category and options. Check these transitions:

   - Start with autoplay off. Verify the category and options before playing anything, between clips and with the menu open.
   - Sync a different choice on a visible card. Play another clip and verify the original options. Background and foreground the app and verify the new options without autoplay.
   - Run the Problems audio check, then enter Study and verify `.playback` replaces `.ambient`. Exercise a quick Settings round trip and confirm the final options match the saved choice.
   - Finish the deck and leave Study early in separate runs. Verify playback stops and the session deactivates in each case.
4. **Settings.** Add the row and `SoundView`. For each choice check the Settings row summary, the single checkmark, the matching explanation and the permanent Background Sounds note against [the screen copy](../ux/messages.md#sync-and-settings). Check wrapping and scrolling in every simulator configuration in the checklist. Change the choice from an open card, return to it and check that it stays silent until the next play action.
5. **Finish.** Update [Settings](../ux-design.md#settings), the [app architecture](../software-architecture.md#app), the [README](../../README.md) and [Phase 1](phase-1.md). Record departures in the [changelog](changelog.md), run `make check` and record the results.

## Verification progress

`make check` passed with 257 package tests and 100 app tests. The two-library test sends a choice and then resets it from the other library. The screen lifecycle test reloads the setting directly while a card is open. The save test reopens the library with fresh services and exercises a locked database and retry. A second app model sends a change through a shared sync folder while a card is open. The test checks that the card keeps its original choice and uses a local edit on return from Settings.

The simulator layout review in the [checklist](milestone-16-sound-overview.md#completion-checklist) remains open.
