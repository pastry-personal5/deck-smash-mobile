# P1-M16 execution plan: Sound and reminders

Status: Archived

The [P1-M16 to P1-M18 plans](../phase-1/phase-1.md#milestones) replace this draft.

The order of work for sound and reminders, and how each step is checked. The goal and the checklist are in the [overview](milestone-16-sound-and-reminders-overview.md), the parts in the [architecture](milestone-16-sound-and-reminders-architecture.md).

## Order of work

Tests come before code in steps 2 to 5.

1. **The expiry date on the owner's iPhone,** with a throwaway app signed with the free account. Read the profile and compare the date with the one Xcode shows. If it cannot be read, stop and ask the owner: the warning, the notice and "Works until" all depend on it.
2. **`AppExpiry`,** in `AppTests`: a made-up profile, one without a date, a damaged one and none. Never commit a real profile, because it names the owner's team and devices.
3. **`BrowseLibrary`,** in `ApplicationTests`: cards left now, the next day with cards, only new cards with a limit of 0, and no decks.
4. **`ReminderPlan`,** in `AppTests`, with fixed dates and time zones: every case of the checklist.
5. **`CardSound`, `ReminderModel` and the notice,** in `AppTests`: the options of each choice, a choice that changed in Settings, permission given and refused, and the order of the notices. The iOS notification centre is passed in, so no test asks for permission.
6. **The screens:** Sound, Reminder and About.
7. **The simulator,** as in the checklist, with a reminder one minute ahead.
8. **The owner's iPhone,** after `make install`: turn on the reminder, close the app and wait for it. Look at About.
9. **Finish:** the docs below and `make check`.

## Docs to change

- [UX design](../ux-design.md#settings) and [Messages](../ux/messages.md#notifications): the accepted proposals. Remove the line that some Settings rows are still missing.
- [Software architecture](../software-architecture.md#app): the new parts.
- [Cost, name and licenses](../research/publishing.md#cost): the result of step 1.
- [Phase 1](../phase-1/phase-1.md), the README, and the [changelog](../phase-1/changelog.md) if the work departs from this plan.

## Easy to get wrong

- **"Pause everything" has no options,** which is not the same as leaving the old ones in place.
- **The check for problems** gives the audio session another category. The next study must set its own again.
- **The app opens on the last day** with the warning already in the past. The notice on Home still has to appear.
- **An install over the old app** keeps the old plan until the app is opened and left once. `make install` opens it.
- **Study that ends after midnight** still belongs to the day before.
- **Turning the switch on and leaving at once,** while iOS still asks for permission.
