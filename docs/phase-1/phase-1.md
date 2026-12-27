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
| P1-M5 | iPhone tests ([overview](milestone-05-iphone-tests-overview.md), [execution plan](milestone-05-iphone-tests-execution-plan.md)): a throwaway app tries an [iCloud Drive folder](../research/icloud-sync.md#tested-on-an-iphone) with a free account, automatic audio and the [AI links](../research/ai-prompts.md#tested-on-an-iphone) | Done | Required |
| P1-M6 | Reading deck files ([overview](milestone-06-reading-deck-files-overview.md), [execution plan](milestone-06-reading-deck-files-execution-plan.md)): all three package versions, with limits against harmful files | Done | Required |
| P1-M7 | Log and database ([overview](milestone-07-log-and-database-overview.md), [execution plan](milestone-07-log-and-database-execution-plan.md)): the permanent log, and tables that can be rebuilt from it | Done | Required |
| P1-M8 | Home and import ([overview](milestone-08-home-and-import-overview.md), [execution plan](milestone-08-home-and-import-execution-plan.md)): deck list, side menu, import preview, renamed decks, opening files from Files or AirDrop | Done | Required |
| P1-M9 | Showing cards ([overview](milestone-09-showing-cards-overview.md), [architecture](milestone-09-showing-cards-architecture.md), [execution plan](milestone-09-showing-cards-execution-plan.md)): templates, dark mode, text size, images, protection against untrusted decks | Done | Required |
| P1-M10 | Scheduling ([overview](milestone-10-scheduling-overview.md), [architecture](milestone-10-scheduling-architecture.md), [execution plan](milestone-10-scheduling-execution-plan.md)): FSRS-6, the study day, the daily limit, both directions on different days, the three numbers | Done | Required |
| P1-M11 | Studying ([overview](milestone-11-studying-overview.md), [architecture](milestone-11-studying-architecture.md), [execution plan](milestone-11-studying-execution-plan.md)): Ready, Study with sound and grades, the done screen, the Problems screen | Done | Required |
| P1-M12 | Sync ([overview](milestone-12-sync-overview.md), [architecture](milestone-12-sync-architecture.md), [execution plan](milestone-12-sync-execution-plan.md)): the sync folder, its Settings screen, the "Two devices agree" test | Done | Required |
| P1-M13 | iPad layout ([overview](milestone-13-ipad-layout-overview.md), [architecture](milestone-13-ipad-layout-architecture.md), [execution plan](milestone-13-ipad-layout-execution-plan.md)): the deck list beside the card | Done | Required |
| P1-M14 | Managing decks ([overview](milestone-14-managing-decks-overview.md), [architecture](milestone-14-managing-decks-architecture.md), [execution plan](milestone-14-managing-decks-execution-plan.md)): Manage Decks, Deck Details, decks deleted on another device, Today, the New Cards setting, the [answer text size](../ux-design.md#settings) setting, the [light or dark mode](../ux-design.md#settings) setting | Done | Required |
| P1-M15 | Ask AI ([overview](milestone-15-ask-ai-overview.md), [architecture](milestone-15-ask-ai-architecture.md), [execution plan](milestone-15-ask-ai-execution-plan.md)), including its word-field settings | Done | Required |
| P1-M16 | Sound choices during study ([overview](milestone-16-sound-overview.md), [architecture](milestone-16-sound-architecture.md), [execution plan](milestone-16-sound-execution-plan.md)) | Done | Required |
| P1-M17 | Install expiry in About and Problems, and Problems without a wait ([overview](milestone-17-install-expiry-overview.md), [architecture](milestone-17-install-expiry-architecture.md), [execution plan](milestone-17-install-expiry-execution-plan.md)) | Done | Required |
| P1-M18 | Notifications for the daily reminder and expiry warning ([overview](milestone-18-notifications-overview.md), [architecture](milestone-18-notifications-architecture.md), [execution plan](milestone-18-notifications-execution-plan.md)) | Done | Required |
| P1-M19 | Grade buttons without blue, and long cards scrolling above them ([overview](milestone-19-grade-buttons-overview.md), [architecture](milestone-19-grade-buttons-architecture.md), [execution plan](milestone-19-grade-buttons-execution-plan.md)) | Done | Required |
| P1-M20 | Polish Settings: a daily limit per deck or for all decks, and a shorter Appearance screen ([overview](milestone-20-polish-settings-overview.md), [architecture](milestone-20-polish-settings-architecture.md), [execution plan](milestone-20-polish-settings-execution-plan.md)) | Done | Required |
| P1-M21 | iPad connection ([overview](milestone-21-ipad-connection-overview.md), [architecture](milestone-21-ipad-connection-architecture.md), [execution plan](milestone-21-ipad-connection-execution-plan.md)). Install and launch on the owner's iPhone and iPad | Active | Required |
| P1-M22 | Refactoring ([overview](milestone-22-refactoring-overview.md), [architecture](milestone-22-refactoring-architecture.md), [execution plan](milestone-22-refactoring-execution-plan.md)). Consolidate repeated app code and clarify Study startup | Done | Required |
| P1-M23 | Enhance Sync ([overview](milestone-23-enhance-sync-overview.md), [architecture](milestone-23-enhance-sync-architecture.md), [execution plan](milestone-23-enhance-sync-execution-plan.md)). Sync immediately when finishing study, returning Home, switching decks or starting Study, and show its progress | Done | Required |
| P1-M64 | Version 1.0.0: go through the UX design on both devices and fix what is wrong. This includes the owner's test that a deck sent by AirDrop opens the import preview, moved here from P1-M8 on 2026-12-26, and the owner's test of the [sample deck](milestone-09-showing-cards-overview.md#out-of-scope) on the iPhone, moved here from P1-M9 on the same day. It also includes the [real-device study audio checks](#p1-m64-real-device-study-audio-checks) deferred from P1-M11. No new features | Planned | Required |

**P1-M4 is done when** an empty app runs on the iPhone, the [three layers](../software-architecture.md#layers) exist, and one command runs the tests, lint and format checks. It includes no feature, no library and no iCloud test. All of it is met: the layers exist, `make check` passes, and the owner confirmed on 2026-12-26 that the app opened on the iPhone.

The owner set the order of the themes after P1-M4 on 2026-12-26. Each milestone gets its [plan docs](../development-process.md#plan-files) before it starts. The [split of P1-M16](changelog.md#2026-12-27) keeps the original scope and leaves P1-M64 last.

P1-M22 and P1-M23 proceeded while P1-M21 awaited physical device verification.

- **The first real study is possible after P1-M11.** Sync comes right after it, because until then progress is only on the iPhone and in its backup.
- **All tests in P1-M5 passed,** so P1-M12 keeps its plan of an iCloud Drive folder.

## P1-M64 real-device study audio checks

On the owner's iPhone, verify playback in Silent Mode and observe what happens when headphones are unplugged or a call interrupts playback. Verify how study clips interact with music and podcasts. These scenarios are exempt from P1-M11 and required in P1-M64. Use care with study grades on the owner's decks, because the app records them permanently.

## Exempt

Version 1.0.0, the result of Phase 1, does not need:

- **VoiceOver or Reduce Motion support.** Other [accessibility rules](../ux-design.md#accessibility) apply.
- **Test runs on two real devices**, decided by the owner on 2026-12-26. These are tests 3 and 4 of the [iCloud research](../research/icloud-sync.md#tests-needed-on-real-devices). Sync itself stays in version 1.0.0. The automated test ["Two devices agree"](../software-architecture.md#testing), which needs no device, still applies.
- **The owner's tests of P1-M12 on a real device**, decided by the owner on 2026-12-26. They are [step 8 of its plan](milestone-12-sync-execution-plan.md#order-of-work). The finished sync has therefore never run with a real iCloud Drive folder. Only a throwaway app [has tried one](../research/icloud-sync.md#tested-on-an-iphone).
- **Any test that needs 7 real days**, such as a reinstall after the app expires, decided by the owner on 2026-12-26. This is test 2 of the [iCloud research](../research/icloud-sync.md#tests-needed-on-real-devices). Automated tests with made-up dates cover the expiry warning.
