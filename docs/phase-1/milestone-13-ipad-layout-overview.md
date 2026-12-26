# P1-M13 overview: iPad layout

Status: Done

On iPad, the deck list stays beside the card. The parts are in the [architecture](milestone-13-ipad-layout-architecture.md), the steps in the [execution plan](milestone-13-ipad-layout-execution-plan.md).

## Goal

Study on iPad with the list in view, and change decks with one tap. A narrow window and the iPhone work as they do now.

## Already decided

The [iPad layout](../ux-design.md#ipad), the [highlight colours](../ux-design.md#the-numbers) and the [two texts beside the list](../ux/messages.md#home) are settled. This plan does not repeat them.

A **wide window** below is one that gets the list beside the card, and any other window is narrow, also on iPad. Which windows are wide is [decided](#decided-for-this-milestone) below.

## Decided by the owner

On 2026-12-26, in answer to questions about this plan.

| Topic | Decision |
|---|---|
| Saving an import while a card is open | Closes the card, as already [decided for the iPhone](milestone-11-studying-overview.md#decided-by-the-owner). The list is shown again and no deck is highlighted |
| The list is hidden when a deck is done | It comes back by itself, because the done screen has no button |

## Decided for this milestone

Proposed in this plan, and accepted when the owner had it carried out on 2026-12-26.

| Topic | Decision |
|---|---|
| Wide window | One where iOS reports a regular width, on every device. An iPhone that reports one, such as an unfolded iPhone Duo, gets the iPad layout too, but it is not reviewed there. The card must get at least 320 points beside the list, so a window [below 695 points](milestone-13-ipad-layout-architecture.md#sizes) counts as narrow |
| The list is hidden and the right side has no Ready screen or card | The list comes back by itself, whatever the cause. The owner decided this for a done deck and a saved import. It would also hold for a deck that is gone, and later for the deleted screen |
| Readable width | At most 700 points, centred, for Ready, the card, its buttons and the done screen |
| Tapping a deck while a grade is being saved | The tap waits until it is saved. If saving fails, the card stays open with its message |
| The deck files are still waiting for iCloud | The right side stays empty. "Import a deck to begin" would contradict "Waiting for your decks" |
| Swipe from the left edge in a wide window | On Home and Study, shows the list if it is hidden. This departs from the [side menu's swipe](../ux-design.md#side-menu), because iOS uses the same swipe for the list. Otherwise opens the side menu, also on Ready, which has no Back there |
| Highlighted menu item during study in a wide window | Home, which is also the item that leads back to the card |
| Visiting Settings from the done screen | Closes the done screen, as on the iPhone. Ready stays and gets fresh numbers |

## In scope

- The list beside Ready, the card, the done screen or one of the two texts.
- Hiding and showing the list, and the Menu button that moves with it.
- Changing decks during study.
- Numbers in the list that follow each grade.
- Changing the width of the window at any time.
- A readable width for the card and its buttons.

## Out of scope

- Today, Manage Decks, the deleted screen and the Appearance setting (P1-M14). Until then, Today and Manage Decks stay dimmed. If the open deck is gone after a sync, the right side asks to choose a deck.
- Ask AI (P1-M15), Sound (P1-M16), install expiry (P1-M17) and notifications (P1-M18).
- The pass over the whole UX design on both devices (P1-M64). A look at the owner's iPad before that is welcome but not required.
- Several windows, keyboard shortcuts and a layout for iPhone Duo.

## Completion checklist

- [x] The [layout test](milestone-13-ipad-layout-execution-plan.md#order-of-work) of step 1 has a recorded result, and the architecture follows it.
- [x] Changing the width on the question, the answer, Ready and the done screen keeps the deck, the card and the side, also while the card is loading. Sound neither starts again nor stays off.
- [x] Leaving the app and coming back keeps the card, its scroll position and the list as they were, in a wide and a narrow window.
- [x] Tapping the same or another deck during study opens its Ready screen, stops the sound, keeps every grade and asks for a sync. A grade that cannot be saved shows its message.
- [x] After each grade in a wide window, also the last one of a deck, every number in the list matches the store.
- [x] The row of the deck on the right is highlighted through Ready, card and done screen, within the allowed colours. The list has the same solid background as Home on the iPhone.
- [x] The list can be hidden and shown again in both orientations. The Menu button is above the list, or at the top left of the right side when the list is hidden.
- [x] A hidden list comes back on the done screen, after a saved import and when the open deck is gone, also if the window was narrow at that moment.
- [x] In a window with iOS's window controls, the Menu button, the list button and the side menu's Close button can all be tapped.
- [x] The edge swipe does what the plan says with the list shown and hidden, on Ready, and on Settings with Ready open below it.
- [x] With the list hidden on the largest iPad in landscape, Ready, the card, its buttons and the done screen are centred and at most as wide as decided.
- [x] Back on Ready, the Study item and Go Back Home appear only in a narrow window.
- [x] Import, Problems and Settings fill the window. Home then shows the same card on the same side, silently.
- [x] The right side matches the [table of states](milestone-13-ipad-layout-architecture.md#what-is-open): with decks, without decks, and while files are waiting.
- [x] Reviewed in the simulator on the smallest and the largest iPad: both orientations, a narrow window, the narrowest window that is still wide, light and dark mode, normal and largest text.
- [x] On the iPhone simulator, the tests that existed before pass with the results they expected, and Home, Ready, Study, the done screen and Settings look and work as before.
- [x] `make check` passes, `make test-app` passes on an iPad simulator, and the affected docs are up to date.

**How it was checked:** in the simulator on 2026-12-26, on the iPad mini, the 13-inch iPad and the iPhone Air, with the sample deck. These were checked by automated tests only: a grade that cannot be saved, a deck that is gone, sound, and the empty right side while files are waiting. Nothing was tried on the owner's iPad, and nobody listened to the sound.
