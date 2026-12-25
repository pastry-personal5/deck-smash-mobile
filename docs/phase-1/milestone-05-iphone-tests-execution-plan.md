# P1-M5 execution plan: iPhone tests

Status: Done

How the Probe app is built, used and removed. The goal and the checklist are in the [overview](milestone-05-iphone-tests-overview.md). Probe was in commit `bb61858` and is now deleted.

## Approach

- **A second app target**, `Probe`, in `project.yml`, with its own bundle ID, so it never touches Deck Smash's data. A separate project would repeat the signing setup. Testing inside Deck Smash would mix throwaway code into it.
- **One screen, no layers, no library, no automated tests.** Every result and raw error is shown and also saved in a log, which `make probe-log` copies to the Mac.
- **Committed, then deleted**, so that git history keeps it for a repeat after an iOS update.
- **It takes one of the 3 app slots** of a [free account](../research/publishing.md#cost) until it is deleted.

## Parts

| Part | What it does |
|---|---|
| Folder | Saves a minimal bookmark of the picked folder. At every launch it opens the bookmark, writes `from-phone.txt`, then lists and reads every file, all with file coordination. Shows whether the bookmark was stale and whether each file had to be downloaded |
| Audio | At launch, plays two MP3 clips from memory with `AVAudioPlayer` and the `playback` category |
| AI links | Opens each link with Korean text, quotes and line breaks. First allows only an installed app to open it, then falls back to the browser and says so |
| Card | A card number and side, to show whether the state survives. The log shows each launch |

## Order of work

1. Add the target, the app, `make install-probe` and `make probe-log`. Run `make check` and commit.
2. Install it. The owner goes through the checklist.
3. Record the results in [iCloud sync](../research/icloud-sync.md), [AI prompt buttons](../research/ai-prompts.md), [audio](../research/cards-and-scheduling.md#audio) and [research items](../research/research-items.md#still-open).
4. Delete Probe and its `make` targets, and finish the milestone.

If folder access fails, the owner chooses a [fallback](../research/icloud-sync.md#tests-needed-on-real-devices) for P1-M12.
