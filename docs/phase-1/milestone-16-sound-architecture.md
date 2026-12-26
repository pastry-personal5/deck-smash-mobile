# P1-M16 architecture: Sound

Status: Done

How the saved choice reaches the audio session. See the [overview](milestone-16-sound-overview.md) for the scope and the [execution plan](milestone-16-sound-execution-plan.md) for the checks.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `Settings.otherSound` | Domain | Already holds an `OtherSound` and its default |
| `ChangeSetting` | Application | Already reads the settings and records a choice in the log |
| `SoundModel`, `SoundView` | App, `Settings/` | Show the choice and its explanation, save a change and restore the old choice if the save fails |
| `AppModel` | App | Loads the choice at startup and after sync, requests sync after a save and shows the alert on failure |
| `StudyModel`, `CardSound` | App, `Study/` and `Device/` | Take the current choice when study starts or resumes and set the [audio session options](../software-architecture.md#app) |

The existing log entry carries the choice between devices. The log format, tables and libraries stay as they are.

## Saving and loading

Give `AppModel` one `SoundModel` per library. Wire it to `services.changeSetting` at startup, reload it in `showChanges()` after sync and disconnect it alongside `askAI` when closing the library. Use `Settings().otherSound` for a fresh library. Pass the model to `StudyModel` so an open card can read the latest choice on return.

Bind the checkmark and explanation to the same selection. Serialize saves and reloads so an earlier read cannot overwrite a later save. Use the new choice before the save ends, because a running sync can hold it up. While saving, disable further choices. On success call `onSaved` to request sync. On failure restore the last loaded or saved value and call `onNotSaved` for `unsaved = .setting`.

## When the choice takes effect

`StudyModel` reads the choice when it turns sound on. `CardSound` uses those options whenever it activates the session during that visit to Study, including before the first clip. A sync can update Settings while a card is visible. The next visit picks up that change.

Replace the writable `CardSound.isOn` flag with an optional `OtherSound` for the current visit. In `StudyModel.updateSound()`, set it on entry and clear it on exit. Ignore repeated updates while already on screen. Capture the optional value in each queued `changeSession()` task before waiting for its predecessor. This keeps a quick exit and return in order.

In `CardSound`, switch over all four cases to supply the full options for `.playback` on every activation. Pass an empty set for `.pause`. Keep AVFAudio types in the device code. On exit stop playback before queuing deactivation with `.notifyOthersOnDeactivation`.

Opening the side menu stops the clip and keeps the session active. Going to Settings or leaving the app ends the session. Returning sets the category and options again, even if the choice is unchanged, because checking for problems uses a different category. The [rules for playing clips](../ux-design.md#sound) stay the same.
