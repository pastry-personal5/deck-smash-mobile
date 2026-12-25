# Phase 1

Status: Active

## Goal

Version 1.0.0 of Deck Smash, on the owner's iPhone and iPad. Decided by the owner on 2026-12-26. It holds:

- Importing decks and studying them
- Sync through iCloud Drive
- The iPad layout
- The Ask AI menu. Its settings screen is [designed when that work starts](../research/ai-prompts.md#decision)
- The daily reminder, and the four choices for other apps' sound

**Finished when** all of these are built and all automated checks pass. A period of daily use is not a condition, and neither is the test of the [weekly reinstall](../research/publishing.md#cost). A problem with the reinstall could therefore show up only after 1.0.0.

## Milestones

| ID | Theme | Status | Tests, lint and format checks |
|---|---|---|---|
| P1-M1 | [Research](../research/research-items.md) | Done | Exempt |
| P1-M2 | [Software architecture](../software-architecture.md) | Done | Exempt |
| P1-M3 | [UX design](../ux-design.md) | Done | Exempt |
| P1-M4 | Scaffolding | Done | Required |

**P1-M4 is done when** an empty app runs on the iPhone, the [three layers](../software-architecture.md#layers) exist, and one command runs the tests, lint and format checks. It includes no feature, no library and no iCloud test. All of it is met: the layers exist, `make check` passes, and the owner confirmed on 2026-12-26 that the app opened on the iPhone.

**After P1-M4**, the features above get their own milestones. Their order is not decided yet, so no milestone is active. Whether an app signed with a free account can keep using an iCloud Drive folder is [still untested](../research/icloud-sync.md#tests-needed-on-real-devices), and sync depends on it.

## Exempt

Version 1.0.0, the result of Phase 1, does not need:

- **VoiceOver or Reduce Motion support.** Other [accessibility rules](../ux-design.md#accessibility) apply.
- **Test runs on two real devices**, decided by the owner on 2026-12-26. These are tests 3 and 4 of the [iCloud research](../research/icloud-sync.md#tests-needed-on-real-devices). Sync itself stays in version 1.0.0. The automated test ["Two devices agree"](../software-architecture.md#testing), which needs no device, still applies.
