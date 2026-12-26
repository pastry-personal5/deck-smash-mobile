# P1-M17 overview: Install expiry

Status: Draft

Show when this install stops working, even if the user has never allowed notifications. The [architecture](milestone-17-install-expiry-architecture.md) describes the date and its uses. The [execution plan](milestone-17-install-expiry-execution-plan.md) starts with an iPhone check.

## Goal

The owner can check the version and expiry date in [About](../ux-design.md#settings). The [notice on Home](../ux/messages.md#home) gives two days' warning to install again.

## Proposed

These proposals await review. They are accepted if the owner asks to carry out the plan unchanged.

| Topic | Proposal |
|---|---|
| No expiry date, as in the simulator | Leave out "Works until" in About and show no expiry notice |
| Version | Keep 0.1.0 until P1-M64 |

## In scope

- Checking that the owner's iPhone can read the expiry date Xcode shows for a free account's signing profile.
- Reading that date, showing About in both layouts and putting the expiry notice first on Home.

## Out of scope

- Notification permission and the [expiry notification in P1-M18](milestone-18-notifications-overview.md). Neither is needed to see the notice.
- Installing the app again automatically or [waiting 7 real days](phase-1.md#exempt).

## Completion checklist

- [ ] The [iPhone check](milestone-17-install-expiry-execution-plan.md#order-of-work) has a recorded result. The date read from the profile matches Xcode.
- [ ] With a missing or damaged profile, or one without a date, About still shows the version and the app handles the missing date as proposed.
- [ ] With fixed dates, the notice appears first on Home from two days before expiry, including when the app first opens on the last day. About shows the same date.
- [ ] Opening the app with a replacement profile updates About and removes a notice that no longer applies.
- [ ] About and the notice were reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [ ] On the owner's iPhone, About shows the installed version and the expiry date Xcode shows for Deck Smash.
- [ ] `make check` passes and the affected docs are up to date.
