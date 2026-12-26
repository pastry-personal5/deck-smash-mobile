# P1-M16 execution plan: Sound

Status: Draft

How to check the setting, the audio session and the screen. See the [overview](milestone-16-sound-overview.md#completion-checklist) for the checklist and the [architecture](milestone-16-sound-architecture.md) for the parts.

## Order of work

1. **Saving and sync.** In `ApplicationTests`, change `otherSound`, reopen the store and sync with a second library. Check the value on both sides. Reuse `ChangeSetting`.
2. **The choice on screen.** In `AppTests`, cover loading, a failed save and a change received by sync. Then connect `SoundModel` to `AppModel` as for `AskAIModel`.
3. **The session.** Extend `CardSoundTests` before changing playback. Try every choice, then switch from lowering music to "Pause everything" and check that the old options are cleared. Check a return from Problems, a return from Settings and a sync while a card is visible.
4. **Settings.** Add the row and `SoundView`. Review both layouts as in the checklist. Change the choice from an open card, return to it and check that it stays silent until the next play action.
5. **Finish.** Update [Settings](../ux-design.md#settings), the [app architecture](../software-architecture.md#app), the [README](../../README.md) and [Phase 1](phase-1.md). Record departures in the [changelog](changelog.md), run `make check` and record the results.
