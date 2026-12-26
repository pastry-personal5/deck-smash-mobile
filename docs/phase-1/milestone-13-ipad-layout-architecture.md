# P1-M13 architecture: iPad layout

Status: Draft

How one app model serves two layouts. Only the app layer changes. The goal is in the [overview](milestone-13-ipad-layout-overview.md).

**Not tested yet:** whether an open card survives the move between the two layouts, and how wide the list and the card really get. [Step 1](milestone-13-ipad-layout-execution-plan.md#order-of-work) answers it, and this page may change with the result.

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
- **The style is `balanced`,** which makes the card narrower instead of covering it, and the list starts as shown, not as `automatic`. iOS treats both as preferences, so step 1 checks that the list stays beside the card in portrait.
- **The list asks for 375 points** with `navigationSplitViewColumnWidth`, because the [two-line deck names](../ux-design.md#home) were measured at that width. iOS may give it another width.
- **The list keeps Home's solid background.** The [colours of the numbers](../ux-design.md#the-numbers) were chosen on white and black, but iOS makes such a column of glass.

## Parts

All in the app layer. No use case, table or log entry changes.

| Part | Change |
|---|---|
| `AppModel` | Knows whether the window is wide, the name of the open deck, and what the side menu's Home item leads to. Turns the card's sound on and off. Loads the numbers again after a grade. Tapping a deck waits for a grade that is being saved |
| `MainView` | Chooses the layout. Holds whether the list is hidden, and shows it again when neither Ready nor a card is open any more, at every width. Owns what must survive a change of width: the sheet for the sync folder and the alert for a grade that was not saved |
| `HomeView` | Highlights the open deck, on a solid background. Its sheet moves to `MainView`. Its task that loads the numbers stays with it in both layouts |
| `ReadyView`, `StudyView` | No Back or Go Back Home beside the list, and a readable width. `StudyView` loses its alert and its two lines about sound |
| `StudyModel` | Reports a saved grade once it knows what follows: the next card, the done screen or a deck that is gone. Lets a tap wait for the saving. Starts only once, although two views can ask for it |
| `SideMenu` | Its Close button stays clear of iOS's window controls, for example with `containerCornerOffset`. Otherwise `MainView` only passes other values |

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

The next card does not wait for this, but a grade given during the reading does, because the database does one thing at a time. Step 5 checks that it cannot be noticed with the owner's decks.

A failure to read shows the startup problem, as it does on Home today.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Two layouts, chosen by width | One `NavigationSplitView` at every width | The open card moves between two web views. In return, the iPhone keeps the code it was tested with. With one split view, its card would lie over Home with a Back button |
| The card keeps `screen` at `.study` | Home with an open card | The side menu must treat Study as Home in a wide window |
| Load all decks after each grade | Only the deck that changed | More reading, but the daily limit and the other direction can change every row |
