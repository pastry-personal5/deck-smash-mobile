# P1-M16 overview: Sound

Status: Draft

Choose what happens to other apps' sound during study. The [architecture](milestone-16-sound-architecture.md) follows the choice from Settings to the card, and the [execution plan](milestone-16-sound-execution-plan.md) covers the checks.

## Goal

A choice made in [Settings](../ux-design.md#settings) applies when the user returns to the card. After sync, the other device uses the same choice the next time Study appears.

## In scope

- The Sound row and screen on both layouts, with the [four choices and their default](../ux-design.md#sound) and the [text for each choice](../ux/messages.md#sync-and-settings).
- Saving the choice and applying it for the whole time Study is on screen.

## Out of scope

- Listening on the owner's iPhone with music, podcasts, video and Background Sounds, and trying calls and headphones. These stay in the [P1-M64 audio checks](phase-1.md#p1-m64-real-device-study-audio-checks).
- [About and the expiry date](milestone-17-install-expiry-overview.md) and [notifications](milestone-18-notifications-overview.md).

## Completion checklist

- [ ] The default is "Lower music, pause talk". All four choices set the right [session options](../software-architecture.md#app), including after a check for problems.
- [ ] Changing the choice in Settings and returning to Study applies it to the same card and side without replaying a clip.
- [ ] The choice survives a restart and reaches a second device in the sync test. A change received during study takes effect the next time Study appears.
- [ ] If saving fails, the old choice stays and the [setting alert](../ux/messages.md#sync-and-settings) appears.
- [ ] The Sound row and screen were reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [ ] `make check` passes and the affected docs are up to date.
