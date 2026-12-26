# P1-M17 overview: Install expiry

Status: Active

Show when this install stops working, and let Problems open without a wait. The [architecture](milestone-17-install-expiry-architecture.md) describes the parts and the [execution plan](milestone-17-install-expiry-execution-plan.md) the order of work and its results.

## Goal

[Problems](../ux-design.md#problems) shows what is already known, including that the app is about to stop opening. The owner can check the version and expiry date in [About](../ux-design.md#settings) at any time. Installing again really moves the date.

## Decided by the owner

On 2026-12-27.

| Topic | Decision |
|---|---|
| Opening Problems | Shows the known items at once. Only a button starts a check of the decks |
| Expiry notice | Only in Problems, and only if the date is known. Nothing on Home or on the Menu button |
| Problems button in the side menu | Has a small mark when Problems has one or more items |
| `make install` | May renew the signing profile |

## Decided for this milestone

As proposed in the plan. Accepted when the owner had it carried out on 2026-12-27.

| Topic | Decision |
|---|---|
| Dates | Shown with the time, because an install can end just after midnight |
| How to install again | The notice names `make install`. Run in Xcode can reuse the old profile |
| Results of a check | Kept until the app closes, with the time of the last check. Leaving the screen stops a check and keeps the old results |
| No expiry date, as in the simulator | No "Works until" in About, no notice and no mark |
| Version | Stays 0.1.0 until P1-M64 |

## In scope

- Reading the expiry date, and showing it in About and, from 48 hours before, in Problems.
- The button that checks the decks, and the mark on the Problems button.
- A new signing profile from `make install` when the old one is over a day old.

## Out of scope

- Notification permission and the [expiry notification in P1-M18](milestone-18-notifications-overview.md).
- Installing the app again automatically, an iPad that is not registered yet, or [waiting 7 real days](phase-1.md#exempt).
- Saving the results of a check between launches.

## Completion checklist

- [x] `make install` moved the expiry date inside the built app. After a failed and after an interrupted build, the old profile was back. The profile of another app stayed.
- [x] With a missing or damaged profile, or one without a date, there is no date.
- [x] With fixed dates, the notice and the mark appear from exactly 48 hours before expiry and stay after it. A later date removes them. Home shows no notice about it.
- [x] Opening Problems starts no check. The button does. Leaving during a check keeps the old results and their time.
- [x] The side menu, Problems and About were reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size, with a made-up profile.
- [ ] On the owner's iPhone, About shows the installed version and the expiry date in the built app's profile.
- [x] `make check` passes and the affected docs are up to date.
