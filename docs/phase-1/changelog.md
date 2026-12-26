# Phase 1 changelog

Status: Active

Changes of plan in [Phase 1](phase-1.md), newest first: milestones reordered or dropped, and departures from an execution plan.

## 2026-12-26

- **P1-M12, step 8:** the owner [exempted the tests on a real device](phase-1.md#exempt). P1-M12 closed after the automated checks and the simulator review.
- **P1-M17 is now P1-M64:** the owner renumbered the Version 1.0.0 milestone. It stays last and its scope is unchanged. The numbers P1-M17 to P1-M63 are unused.
- **P1-M12, who prevents two syncs at once:** the plan made `SyncWithFolder` an actor. It is a plain value, and `SyncModel` runs one sync at a time, because an actor alone would not have ensured it.
- **P1-M12, database errors during a sync:** the plan showed the full screen for startup problems. The Sync screen says "Sync did not finish" instead, so that a failed sync never closes the card on screen.
- **P1-M12, one commit:** the plan made each step a commit. The steps were built together and are one commit, because only the finished state was tested as a whole.
- **P1-M12, folder outside iCloud Drive:** the plan added a line to the Sync screen. It now replaces the line that iCloud Drive copies the files, because the two contradicted each other.
- **P1-M11:** The owner moved the [real-device study audio checks](phase-1.md#p1-m64-real-device-study-audio-checks) to P1-M64. M11 closed after the automated checks and simulator review.

- **P1-M10, step 7:** the plan said that the owner looks at Home on the iPhone. Claude checked it with a screenshot from the iPhone instead, and the owner accepted that.
- **P1-M10, Home changed after the milestone:** the owner asked for the headings Name, New, Learning and Due, and for numbers without words, at the text size of their iPhone too. The columns are now narrow enough for that. For a few hours, Home had shown the numbers below the name from `xxLarge` on.
