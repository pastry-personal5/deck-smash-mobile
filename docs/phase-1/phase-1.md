# Phase 1

Status: Active

Milestone themes only. Goals, exit criteria and plans are not written yet.

## Milestones

| ID | Theme | Status | Tests, lint and format checks |
|---|---|---|---|
| P1-M1 | [Research](../research/research-items.md) | Done | Exempt |
| P1-M2 | [Software architecture](../software-architecture.md) | Done | Exempt |
| P1-M3 | [UX design](../ux-design.md) | Done | Exempt |
| P1-M4 | Scaffolding | Planned | Required |

## Exempt

Version 1.0.0, the result of Phase 1, does not need:

- **VoiceOver or Reduce Motion support.** Other [accessibility rules](../ux-design.md#accessibility) apply.
- **Test runs on two real devices**, decided by the owner on 2026-12-26. These are tests 3 and 4 of the [iCloud research](../research/icloud-sync.md#tests-needed-on-real-devices). Sync itself stays in version 1.0.0. The automated test ["Two devices agree"](../software-architecture.md#testing), which needs no device, and the tests on one device still apply.
