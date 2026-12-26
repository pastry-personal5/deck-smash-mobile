# P1-M13 execution plan: iPad layout

Status: Draft

The order of work for the iPad layout, and how each step is checked. The goal and the checklist are in the [overview](milestone-13-ipad-layout-overview.md), the parts in the [architecture](milestone-13-ipad-layout-architecture.md).

## Before the start

P1-M12 is done, and its tests on the iPhone are [exempt](phase-1.md#exempt). The next `make install` may therefore be the first with its database change: [copy the iPhone's data to the Mac](milestone-12-sync-execution-plan.md#order-of-work) before it.

## Order of work

1. **The layout test,** in a throwaway app outside the repository, on an iPad simulator. One live `WebPage` moves between a split view and a stack. Try this first, because it decides the architecture. Record:
   - **The move:** whether it crashes, goes blank or loads again, and whether the scroll position and an open hint stay. Cross the limit at least 20 times each way, by dragging and with iOS's window buttons, also while the page loads. Log the order in which the two views are made and removed.
   - **The background:** whether the split view collapses for iOS's pictures of the app, whether the width changes before `scenePhase` says background, and how card and list look afterwards.
   - **The sizes:** the width at which a window becomes wide, and the real widths of list and card there and in portrait on the iPad mini, the 11-inch and the 13-inch iPad. Whether the list is beside or over the card.
   - **Ready and messages:** each time the stack reports Ready as closed, whether Home flashes when a stack starts with Ready open, and whether an alert and a sheet of the outer view stay.
   - **The list:** whether hiding it keeps the card as it is, whether our own button can replace the system's, and the real colour behind a plain list.
   - **The edge swipe:** what the split view's own swipe does with the list hidden and shown, also over the card, and when it changes the list compared with the end of ours.
   - **Window controls:** where they lie over the Menu button, the list button and the side menu's Close button.

   If the page does not survive, first try to remove the old view completely, with a layout pass in between, before the new one is made. If that fails too, give the new layout a new page and [load the card again](milestone-13-ipad-layout-overview.md#proposed). Update the architecture and the overview's proposals with the results before step 2.
2. **`AppModel` and `StudyModel`,** tests first, in a new suite `WideWindowTests` in `AppTests`: the Home item at both widths, tapping the same and another deck on Ready and during study, a tap while a grade is being saved and when that fails, a late answer from a closed card, a saved and a cancelled import, a deck that is gone, a second start of the same card, sound by screen and background, and loading the numbers only when wide, also after the last grade of a deck. `make test-app ONLY='WideWindowTests AppModelTests StudyModelTests CardSoundTests SyncModelTests'` passes.
3. **The layout:** the split view, the right side, the list button and the Menu button. Check every row of the [table of states](milestone-13-ipad-layout-architecture.md#what-is-open) in the simulator, wide and narrow.
4. **The details:** highlight, solid background, readable width, no Back, no Go Back Home, the edge swipe, the hidden list that comes back, the Close button. Check their checklist items on the iPad mini and the 13-inch iPad.
5. **The simulator,** as in the checklist, and quick grading with the owner's decks. `make run SIMULATOR='iPad mini (A17 Pro)'` starts the smallest iPad.
6. **Finish:** the docs below, `make check`, and `make test-app SIMULATOR='iPad mini (A17 Pro)'`, because `make check` uses an iPhone. There, `AppConfigurationTests.iPhoneStaysUpright` fails already today, because iOS reports the iPad's four orientations. Make it run on an iPhone only.

## Docs to change

- [UX terms](../ux-terms.md), before step 2: the list button, and wide and narrow window.
- [Messages](../ux/messages.md#home): the empty right side while files are waiting.
- [UX design](../ux-design.md): the accepted proposals. Say "narrow window" where the iPhone's behaviour is meant.
- [Software architecture](../software-architecture.md): the two layouts.
- [Phase 1](phase-1.md), the README, and the [changelog](changelog.md) if the work departs from this plan.

## Easy to get wrong

- **Tapping deck B while Ready shows deck A.** The view stays the same one, so it must be told to load again. The same goes for tapping deck A again.
- **Leaving the app.** iOS may lay it out in other sizes for its pictures. A change of width in the background must not move the card, as already handled for dark mode. Ignoring it in our own state is not enough, because a split view also collapses by itself. On return, the real width counts again.
- **Ready open under Settings,** which a wide window makes possible. At every width, the edge swipe on Settings must still open the side menu. Ready counts as a screen with Back only on Home in a narrow window.
- **Removing the stack may report Ready as closed.** That must not clear it: only Back in the narrow layout may.
- **A single `WebPage` belongs to one web view at a time.** [WebKit stops the app](https://github.com/WebKit/WebKit/blob/main/Source/WebKit/_WebKit_SwiftUI/Implementation/WebViewRepresentable.swift) if a second one is made before the first is removed. The change of layout is therefore never animated, although `MainView` animates the side menu.
- **Two swipes for one movement.** iOS shows the hidden list by itself. Ours ends later, sees a list that is already there, and would open the side menu too. It must go by what was visible when the swipe began.
- **The largest text sizes in a column of 375 points.** Home's layout for them must still work.
