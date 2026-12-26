# P1-M13 architecture: iPad layout

Status: Done

How one app model serves two layouts. Only the app layer changes. The goal is in the [overview](milestone-13-ipad-layout-overview.md).

## Two layouts

```mermaid
flowchart TD
    Main["MainView"] --> Q{"Wide window, and<br/>Home or Study?"}
    Q -->|yes| Split["NavigationSplitView"]
    Q -->|no| Stack["NavigationStack, as now"]
    Split --> List["HomeView"]
    Split --> Side["Ready, Study,<br/>done screen or a text"]
    Main --> Over["Side menu and import preview,<br/>over both"]
```

- **The split view is used only for Home and Study.** Import, Problems and Settings keep the present `NavigationStack` at every width, so they fill the window without new code.
- **The style is `balanced`,** which makes the card narrower instead of covering it, and the list starts as shown, not as `automatic`. Only our own button hides it: iOS also reports it as hidden while it builds or resizes the split view, and those reports are ignored.
- **The list asks for 375 points** with `navigationSplitViewColumnWidth`, because the [two-line deck names](../ux-design.md#home) were measured at that width. The modifier must be the last one on the column, or iOS uses 320.
- **The list keeps Home's solid background.** The [colours of the numbers](../ux-design.md#the-numbers) were chosen on white and black, but iOS makes such a column of glass. Setting `backgroundMaterial` to nothing also keeps the greys of its notices as on the iPhone.

## Parts

All in the app layer. No use case, table or log entry changes.

| Part | Change |
|---|---|
| `AppModel` | Knows whether the window is wide, the name of the open deck, and what the side menu's Home item leads to. Turns the card's sound on and off. Loads the numbers again after a grade. Tapping a deck waits for a grade that is being saved |
| `MainView` | Chooses the layout. Holds whether the list is hidden, and shows it again when neither Ready nor a card is open any more, at every width. Owns what must survive a change of width: the sheet for the sync folder and the alert for a grade that was not saved |
| `HomeView` | Highlights the open deck, on a solid background. Its sheet moves to `MainView`. Its task that loads the numbers stays with it in both layouts |
| `ReadyView`, `StudyView` | No Back or Go Back Home beside the list, and a readable width. `StudyView` loses its alert and its two lines about sound |
| `StudyModel` | Reports a saved grade once it knows what follows: the next card, the done screen or a deck that is gone. Lets a tap wait for the saving. Starts only once, although two views can ask for it. Knows which view has the [page](#the-page-moves) |
| `SideMenu` | Its Close button stays clear of iOS's window controls, with `containerCornerOffset`. Otherwise `MainView` only passes other values |

## Sizes

A window is wide if iOS reports a regular width and it has at least 695 points: 375 for the list and 320 for the card. iOS reports a regular width from about 670 points, which would leave the card too little.

| Full-screen window, upright | Window | Card beside the list |
|---|---|---|
| iPad mini | 744 | 369 |
| 11-inch iPad | 834 | 459 |
| 13-inch iPad | 1032 | 657 |

The right side asks for a minimum of 320 points. Without it, iOS lays the list over the card on an upright iPad mini.

In the background, iOS can try other sizes for its pictures of the app. `MainView` therefore keeps its layout until the app comes back.

## The page moves

WebKit stops the app if a second web view takes a `WebPage` before the first has left it. When the layout changes, the new view appears 2 to 10 milliseconds before the old one disappears. So `StudyModel` knows which `StudyView` holds the page. A new view shows only the background until the old one has disappeared and let go. The card keeps its scroll position and open hints, and does not load again.

## What is open

**`screen == .home` still closes the card.** Three places in `AppModel` rely on it: a saved import, a deck that is gone, and a failure to read the data. In a wide window the open card therefore keeps `screen` at `.study`, although the list is visible too.

| State | Right side when wide | Screen when narrow |
|---|---|---|
| `.study` with a card | The card | The card |
| `.study`, deck done | Done screen | Done screen |
| `.home` with Ready | Ready | Ready, over Home |
| `.home` alone | "Choose a deck to study", "Import a deck to begin", or empty | Home |

- **No state changes with the width,** so nothing has to be converted when the window does.
- **The side menu's Home item** leads to `.study` in a wide window if a card or done screen is open. Otherwise it leads to `.home`.
- **Tapping a deck during study** first waits for a grade that is being saved. It then goes to `.home`, which closes the card and asks for a sync, and opens Ready. If the grade cannot be saved, the card stays open with its alert. Without the wait, the card and its alert would already be gone, and the grade would be lost without a word. If several decks are tapped meanwhile, the last one opens.
- **Tapping a deck while Ready is open,** also the same deck, makes a new `ReadyModel`. That object, not the deck's name, is the identity of the view, so that its summary loads again.
- **A closed card can still answer,** because it looks for its next card after the saving. Its `onDeckGone` counts only if that `StudyModel` is still the open one. Its reload of the list always counts, because the grade was saved.

## Sound

`StudyView` now turns sound on when it appears and off when it disappears. If the new view appears before the old one disappears, the card would stay silent. `AppModel` therefore sets `isOnScreen` from what it already knows: the screen is Study, and the last `moved(toFront:)` was not for the background. It turns it off when it closes a card.

## The numbers in the list

After every saved grade in a wide window, the list loads its numbers once it is known what follows. The last grade of a deck counts too, although no card comes after it. The existing counter in `loadDecks` drops results that are out of date. When the window becomes wide, `HomeView` appears, and its own task loads the numbers.

The next card does not wait for this, but a grade given during the reading does, because the database does one thing at a time. With the sample deck in the simulator this cannot be noticed. The owner's much larger decks were not tried.

A failure to read shows the startup problem, as it does on Home today.

## Text size on large iPads

A 13-inch iPad asks for pages made for a Mac, and WebKit then ignores `-webkit-text-size-adjust`. Cards there followed neither the text size of iOS nor the smaller size of answers. `CardPage` now asks for mobile pages on every device.

## The layout test

Step 1, in a throwaway app on iOS 27.0 simulators on 2026-12-26.

| Question | Result |
|---|---|
| Does the page survive the move? | Moved directly, or one layout pass later, the app crashes. [Handed over](#the-page-moves), it survived 100 changes of layout by code, 50 of them while the page loaded, and a drag of the window's corner. Scroll position and open hint stayed |
| Does leaving the app change the width? | Not seen on the iPad mini. The layout is kept in the background anyway |
| Does removing the stack report Ready as closed? | No. Home does not flash either, and an alert and a sheet of the outer view stay |
| Does hiding the list change the card? | No. Our own button can replace the system's |
| What does iOS's own edge swipe do? | Nothing, with the list hidden or shown. Ours shows it |
| Where are the window controls? | At the top left. The toolbar's buttons move aside by themselves, the side menu's Close button does not |

iOS's window buttons were not used to change the width, and the 11-inch iPad's window was not dragged.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Two layouts, chosen by width | One `NavigationSplitView` at every width | The open card moves between two web views. In return, the iPhone keeps the code it was tested with. With one split view, its card would lie over Home with a Back button |
| The card keeps `screen` at `.study` | Home with an open card | The side menu must treat Study as Home in a wide window |
| Load all decks after each grade | Only the deck that changed | More reading, but the daily limit and the other direction can change every row |
