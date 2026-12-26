# P1-M13 execution plan: iPad layout

Status: Draft

The order of work for the iPad layout, and how each step is checked. The goal and the checklist are in the [overview](milestone-13-ipad-layout-overview.md), the parts in the [architecture](milestone-13-ipad-layout-architecture.md).

## Before the start

P1-M12 is done, and its tests on the iPhone are [exempt](phase-1.md#exempt). The next `make install` may therefore be the first with its database change: [copy the iPhone's data to the Mac](milestone-12-sync-execution-plan.md#order-of-work) before it.

## Order of work

1. **The layout test,** in a throwaway app outside the repository, on an iPad simulator. One live `WebPage` moves between a split view and a stack. Record:
   - whether it crashes, goes blank or loads again, and whether the scroll position and an open hint stay;
   - the order in which the two card views appear and disappear;
   - whether Ready stays open when its stack goes away;
   - whether hiding the list keeps the card as it is, and whether our own button can replace the system's;
   - whether the split view's own edge swipe gets in the way of ours.

   If the page does not survive, try one split view at every width. If that fails too, load the card again and accept that it scrolls to its start. Update the architecture with the result before step 2.
2. **`AppModel` and `StudyModel`,** tests first, in a new suite `WideWindowTests` in `AppTests`: the Home item at both widths, tapping the same and another deck, a late answer from a closed card, a saved and a cancelled import, a deck that is gone, sound, and loading the numbers only when wide.
3. **The layout:** the split view, the right side, the list button and the Menu button.
4. **The details:** highlight, readable width, no Back, no Go Back Home, the edge swipe.
5. **The simulator,** as in the checklist. `make run SIMULATOR='iPad mini (A17 Pro)'` starts the smallest iPad.
6. **Finish:** the docs below, `make check`, and `make test-app SIMULATOR='iPad mini (A17 Pro)'`, because `make check` uses an iPhone.

## Docs to change

- [UX design](../ux-design.md): the accepted proposals. Say "narrow window" where the iPhone's behaviour is meant.
- [Software architecture](../software-architecture.md): the two layouts.
- [Phase 1](phase-1.md), the README, and the [changelog](changelog.md) if the work departs from this plan.

## Easy to get wrong

- **Tapping deck B while Ready shows deck A.** The view stays the same one, so it must be told to load again.
- **Leaving the app.** iOS may lay it out in other sizes for its pictures. A change of width in the background must not move the card, as already handled for dark mode.
- **Ready open under Settings,** which a wide window makes possible. After narrowing, the edge swipe on Settings must still open the side menu.
- **Removing the stack may report Ready as closed.** That must not clear it.
- **A single `WebPage` belongs to one web view at a time.** During an animated change, two could exist.
- **The largest text sizes in a column of 375 points.** Home's layout for them must still work.
