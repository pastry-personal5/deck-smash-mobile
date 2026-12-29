# Phase 1 changelog

Status: Active

Changes of plan in [Phase 1](phase-1.md), newest first: milestones reordered or dropped, and departures from an execution plan.

## 2026-12-28

- **P1-M12, checking while nothing is waiting:** the plan repeated sync only for waiting files. A device trial with the Mac app showed that an iPhone left on Home never received new grades, so the owner approved checking every 30 seconds while the app is on screen.

## 2026-12-27

- **P1-M23 added:** the owner requested immediate sync and visible feedback after completing a deck, returning Home, switching decks and starting Study.

- **P1-M21 and P1-M22 added:** the owner requested install commands for both physical devices and a maintainability pass before version 1.0.0.

- **P1-M18, a shorter warning:** the plan reused the text of Problems. The simulator showed that iOS cuts its title off before the date, so the date moved to the text, and the text was shortened to two lines.
- **P1-M18, no year in the reminder's date parts:** the plan included it. It differs between the calendars that iOS offers, and is not needed within 30 days.
- **P1-M20 added:** the owner asked for a choice of what the daily limit counts, and for a shorter Appearance screen. It does not depend on P1-M18.
- **P1-M19 added, and done before P1-M18:** the owner asked for grade buttons without blue and for long answers that do not scroll behind them. It does not depend on P1-M18.
- **P1-M17, the notice moved to Problems:** the owner wants it there and not on Home. The same request made Problems open without checking the decks, and put a mark on its button.
- **P1-M17, no throwaway app:** the draft tried reading the date in one first. The date in the built Deck Smash was readable on the Mac, so Deck Smash itself was used.
- **P1-M17, `make install` renews the profile:** not in the draft. Without it, installing again [kept the old date](../research/publishing.md#cost).
- **P1-M16 split into [three milestones](phase-1.md#milestones).** P1-M16 covers Sound independently of the signing profile. P1-M17 verifies the expiry date on the iPhone and shows it in About and on Home. P1-M18 uses that date for the daily reminder and the expiry warning, which share permission and scheduling. The [original draft](../archive/milestone-16-sound-and-reminders-overview.md) is archived. The scope of version 1.0.0 and the P1-M64 device checks are unchanged.

## 2026-12-26

- **P1-M15, order of work:** the owner approved implementation with the P1-M14 Files picker check and M15 phone probe results still open.

- **P1-M14, asking again before deleting:** the plan asked again if the group had changed in any way. It asks only if the group has grown, because a deck that is already gone needs no new answer.
- **P1-M14, a deck gone before study starts:** the plan did not cover it. The app goes Home, as for a renamed deck.
- **P1-M14, typing the daily limit:** not in the plan. The simulator review found that a tap put the cursor before the number, so tapping now selects it.
- **P1-M13, the open card's page:** the plan hoped to move it between the layouts, or else to load the card again. Moving it directly crashes the app, so the old view [hands it over](milestone-13-ipad-layout-architecture.md#the-page-moves) first. Nothing is loaded again.
- **P1-M13, wide windows:** they start at 695 points, not where iOS reports a regular width, because the card would get less than 320 points there. The overview had allowed for this.
- **P1-M13, text size on large iPads:** not in the plan. The review found that cards on a 13-inch iPad [ignored the text size](milestone-13-ipad-layout-architecture.md#text-size-on-large-ipads), and it was fixed here.
- **P1-M13, quick grading:** the plan checks it with the owner's decks. It was checked only with the sample deck in the simulator.
- **P1-M12, step 8:** the owner [exempted the tests on a real device](phase-1.md#exempt). P1-M12 closed after the automated checks and the simulator review.
- **Version 1.0.0 moved from P1-M17 to P1-M64.** The owner renumbered the last milestone without changing its scope. This freed the numbers P1-M17 to P1-M63.
- **P1-M12, who prevents two syncs at once:** the plan made `SyncWithFolder` an actor. It is a plain value, and `SyncModel` runs one sync at a time, because an actor alone would not have ensured it.
- **P1-M12, database errors during a sync:** the plan showed the full screen for startup problems. The Sync screen says "Sync did not finish" instead, so that a failed sync never closes the card on screen.
- **P1-M12, one commit:** the plan made each step a commit. The steps were built together and are one commit, because only the finished state was tested as a whole.
- **P1-M12, folder outside iCloud Drive:** the plan added a line to the Sync screen. It now replaces the line that iCloud Drive copies the files, because the two contradicted each other.
- **P1-M11:** The owner moved the [real-device study audio checks](phase-1.md#p1-m64-real-device-study-audio-checks) to P1-M64. M11 closed after the automated checks and simulator review.

- **P1-M10, step 7:** the plan said that the owner looks at Home on the iPhone. Claude checked it with a screenshot from the iPhone instead, and the owner accepted that.
- **P1-M10, Home changed after the milestone:** the owner asked for the headings Name, New, Learning and Due, and for numbers without words, at the text size of their iPhone too. The columns are now narrow enough for that. For a few hours, Home had shown the numbers below the name from `xxLarge` on.
