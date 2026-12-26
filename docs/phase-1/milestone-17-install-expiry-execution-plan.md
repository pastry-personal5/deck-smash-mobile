# P1-M17 execution plan: Install expiry

Status: Draft

Verify the date on the owner's iPhone before building About and the notice on Home. See the [overview](milestone-17-install-expiry-overview.md#completion-checklist) for the checklist and the [architecture](milestone-17-install-expiry-architecture.md) for the parts.

## Order of work

1. **Check the profile.** Use a throwaway app signed with the free account on the owner's iPhone. Compare its expiry date with Xcode's date for the same profile. Record the result in [Cost, name and licenses](../research/publishing.md#cost). If the date is unreadable or disagrees, stop and ask the owner how to handle expiry. About, the Home notice and [P1-M18](milestone-18-notifications-overview.md) depend on it.
2. **Read the date.** Write `AppTests` for a made-up profile with a date, one without a date, a damaged profile and a missing file. Then implement `AppExpiry`. Never commit a real profile, which identifies the owner's team and devices.
3. **Show the notice.** Test `AppModel` with fixed times just before and at the two-day boundary, on the last day and after a new install. Include other notices and a missing date. Then add the notice and its wording.
4. **Add About.** Show the version and "Works until". In the simulator, supply dates to review the notice and About together. Also check the missing-date case and both layouts as in the checklist.
5. **Check Deck Smash.** Run `make install` and compare About on the owner's iPhone with the installed version and signing profile. A throwaway app can have a different date.
6. **Finish.** Update [Settings](../ux-design.md#settings), [Messages](../ux/messages.md#home), the [app architecture](../software-architecture.md#app), the [README](../../README.md) and [Phase 1](phase-1.md). Record departures in the [changelog](changelog.md), run `make check` and record the results.
