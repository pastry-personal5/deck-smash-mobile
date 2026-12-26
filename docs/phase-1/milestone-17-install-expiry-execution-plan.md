# P1-M17 execution plan: Install expiry

Status: Active

Make sure that installing again moves the date, then build Problems, the mark and About. See the [overview](milestone-17-install-expiry-overview.md#completion-checklist) for the checklist and the [architecture](milestone-17-install-expiry-architecture.md) for the parts.

## Order of work

1. **Renew the profile.** Change `make install`, then compare the date inside the built app before and after. If it does not move, undo the change and ask the owner. Also end a build with an error and with Ctrl-C.
2. **Problems.** In `AppTests`, check that opening the screen checks nothing and that a cancelled check keeps the old results. Then add the button.
3. **Read the date.** Test made-up profiles: valid, without a date, damaged and missing. Then write `AppExpiry`. Never commit a real profile, which identifies the owner's team and devices.
4. **The notice and the mark.** Test just before and at 48 hours, on the last day, after expiry, with a later date and without one. Then add both.
5. **About.** Show the version and "Works until".
6. **Simulator.** After `make run`, copy a made-up `embedded.mobileprovision` into the installed app and open it again without `make run`, which would replace it. Review the screens as in the checklist.
7. **Owner's iPhone.** Run `make install` and compare About with the date in the built app's profile.
8. **Finish.** Update the affected docs, run `make check` and record the results.

## Results

Checked on 2026-12-27.

- **Renewal:** `make install` moved the date inside the built app from 1 January 15:30 UTC to 2 January 16:52 UTC. A build that could not sign and one ended with Ctrl-C both left the old profile in place. The profile of the test app `DeckSmash.Probe` was never touched.
- **Simulator:** iPhone 18 Pro and iPad mini, in light mode at the normal text size and in dark mode at the largest. Without a profile, there is no notice, no mark and no "Works until". Leaving Problems during a check stopped it.
- **Found in the review:** Check Decks was the last row, so a long list pushed it off the screen. It now stays at the bottom.
- **`make check`:** 258 package tests and 105 app tests passed.
- **Still open:** Deck Smash is installed on the owner's iPhone. About should show version 0.1.0 and Sunday 3 January at 01:52, Korean time.
