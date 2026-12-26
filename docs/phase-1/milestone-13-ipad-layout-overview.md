# P1-M13 overview: iPad layout

Status: Draft

On iPad, the deck list stays beside the card. The parts are in the [architecture](milestone-13-ipad-layout-architecture.md), the steps in the [execution plan](milestone-13-ipad-layout-execution-plan.md).

## Goal

Study on iPad with the list in view, and change decks with one tap. A narrow window and the iPhone work as they do now.

## Already decided

The [iPad layout](../ux-design.md#ipad), the [highlight colours](../ux-design.md#the-numbers) and the [two texts beside the list](../ux/messages.md#home) are settled. This plan does not repeat them.

A **wide window** below is one where iOS reports a regular width. Any other window is narrow, also on iPad.

## Decided by the owner

On 2026-12-26, in answer to questions about this plan.

| Topic | Decision |
|---|---|
| Saving an import while a card is open | Closes the card, as already [decided for the iPhone](milestone-11-studying-overview.md#decided-by-the-owner). The list is shown again and no deck is highlighted |
| The list is hidden when a deck is done | It comes back by itself, because the done screen has no button |

## Proposed

Waiting for the owner. Accepted if the owner has the plan carried out without changing them.

| Topic | Proposal |
|---|---|
| The deck files are still waiting for iCloud | The right side stays empty. "Import a deck to begin" would contradict "Waiting for your decks" |
| Swipe from the left edge in a wide window | Shows the list if it is hidden. Otherwise opens the side menu, also on Ready, which has no Back there |
| Study item and highlighted menu item | Follow the width of the window, not the device. In a wide window there is no Study item, and Home is highlighted during study |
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
- Ask AI (P1-M15), sound choices and reminders (P1-M16).
- The pass over the whole UX design on both devices (P1-M64). A look at the owner's iPad before that is welcome but not required.
- Several windows, keyboard shortcuts and a layout for iPhone Duo.

## Completion checklist

- [ ] The [layout test](milestone-13-ipad-layout-execution-plan.md#order-of-work) of step 1 has a recorded result, and the architecture follows it.
- [ ] Changing the width on the question, the answer, Ready and the done screen keeps the deck, the card and the side. Sound neither starts again nor stays off.
- [ ] Tapping the same or another deck during study opens its Ready screen, stops the sound, keeps every grade and asks for a sync.
- [ ] After each grade in a wide window, every number in the list matches the store.
- [ ] The row of the deck on the right is highlighted through Ready, card and done screen, within the allowed colours.
- [ ] The list can be hidden and shown again in both orientations. The Menu button is always in reach.
- [ ] Back on Ready, the Study item and Go Back Home appear only in a narrow window.
- [ ] Import, Problems and Settings fill the window. Home then shows the same card on the same side, silently.
- [ ] Both texts and the empty right side appear when they should.
- [ ] Reviewed in the simulator on the smallest and the largest iPad: both orientations, a narrow window, light and dark mode, normal and largest text.
- [ ] The iPhone behaves as before.
- [ ] `make check` passes, `make test-app` passes on an iPad simulator, and the affected docs are up to date.
