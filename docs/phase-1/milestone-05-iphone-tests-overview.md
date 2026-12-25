# P1-M5 overview: iPhone tests

Status: Done

A throwaway app, Probe, tries three things on the owner's iPhone that later milestones rely on: access to an iCloud Drive folder, automatic audio and the AI links. The work is described in the [execution plan](milestone-05-iphone-tests-execution-plan.md).

## Goal

Answer the [open iPhone checks](../research/research-items.md#still-open) before building on them. "It does not work" is a valid result.

## In scope

- Folder access from an app signed with a free account, including files that travel to and from the Mac, and a file removed from the phone with "Remove Download". [Sync](phase-1.md#milestones) relies on all of these.
- Two MP3 clips that start by themselves and play in order, on silent.
- The [ChatGPT and Claude links](../research/ai-prompts.md#opening-with-a-link).

## Out of scope

- The Claude Code link, which stays untested.
- Everything [exempt in version 1.0.0](phase-1.md#exempt), such as the 7-day reinstall and sync between two devices.
- Other apps' sound (P1-M16) and the AI settings screen (P1-M15).

## Completion checklist

A test is checked when its result is recorded, whether it worked or not.

- [x] **Folder, restart:** after a force-quit, the app reads and writes in the picked folder without asking again. [Works](../research/icloud-sync.md#tested-on-an-iphone).
- [x] **Folder, phone restart:** the same after restarting the iPhone. [Works](../research/icloud-sync.md#tested-on-an-iphone).
- [x] **Folder, reinstall:** the same after installing over the old copy. [Works](../research/icloud-sync.md#tested-on-an-iphone).
- [x] **Folder, Mac:** a file written on the phone reaches the Mac, and a file added on the Mac can be read in the app. [Works](../research/icloud-sync.md#tested-on-an-iphone).
- [x] **Folder, download:** after "Remove Download" in Files, the app downloads and reads the file. [Works](../research/icloud-sync.md#tested-on-an-iphone).
- [x] **Audio:** both clips play by themselves, in order, with silent mode on. [Works](../research/cards-and-scheduling.md#audio).
- [x] **AI links:** each opens its app with the whole prompt, unsent. [Works](../research/ai-prompts.md#tested-on-an-iphone).
- [x] **Return:** coming back from the AI app shows the same card and side. [Works](../research/ai-prompts.md#tested-on-an-iphone).
- [x] The results are in the research docs, and the folder question is settled in [AGENTS.md](../../AGENTS.md#undecided).
- [x] Probe is deleted from the repository and the iPhone.
- [x] `make check` passes.
