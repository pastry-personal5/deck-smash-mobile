# P1-M13 architecture: iPad layout

Status: Draft

How one app model serves two layouts. Only the app layer changes. The goal is in the [overview](milestone-13-ipad-layout-overview.md).

**Not tested yet:** whether an open card survives the move between the two layouts. [Step 1](milestone-13-ipad-layout-execution-plan.md#order-of-work) answers it, and this page may change with the result.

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
- **The style is `balanced`,** which makes the card narrower instead of covering it. The list then stays beside the card in portrait too.
- **The list is about 375 points wide.** The [two-line deck names](../ux-design.md#home) were measured at that width.

## Parts

All in the app layer. No use case, table or log entry changes.

| Part | Change |
|---|---|
| `AppModel` | Knows whether the window is wide, which deck is open, and what the side menu's Home item leads to. Loads the numbers again after a grade |
| `MainView` | Chooses the layout, holds whether the list is hidden, and tells `StudyModel` whether it is on screen |
| `HomeView` | Highlights the open deck. The sheet for the sync folder moves to `MainView`, so that a change of width does not close it |
| `ReadyView`, `StudyView` | No Back or Go Back Home beside the list, and a readable width |
| `StudyModel` | Says which deck it studies, and when the card after a grade is shown |
| `SideMenu` | No change. `MainView` passes other values |

## What is open

**`screen == .home` still closes the card.** Three places rely on it: a saved import, a deck that is gone, and a failed start. In a wide window the open card therefore keeps `screen` at `.study`, although the list is visible too.

| State | Right side when wide | Screen when narrow |
|---|---|---|
| `.study` with a card | The card | The card |
| `.study`, deck done | Done screen | Done screen |
| `.home` with Ready | Ready | Ready, over Home |
| `.home` alone | "Choose a deck to study", "Import a deck to begin", or empty | Home |

- **No state changes with the width,** so nothing has to be converted when the window does.
- **The side menu's Home item** leads to `.study` in a wide window if a card or done screen is open. Otherwise it leads to `.home`.
- **Tapping a deck during study** first goes to `.home`, which closes the card and asks for a sync, then opens Ready.
- **A closed card can still answer.** Its last grade may be on its way to the database. `onDeckGone` and the reload count only if that `StudyModel` is still the open one.

## Sound

`StudyView` now turns sound on when it appears and off when it disappears. If the new view appears before the old one disappears, the card would stay silent. `MainView` therefore sets `isOnScreen` from the state: the screen is Study and the app is not in the background. `AppModel` turns it off when it closes a card.

## The numbers in the list

After a grade in a wide window, the list loads its numbers once the next card is on screen, so grading does not wait. The existing counter in `loadDecks` drops results that are out of date. When the window becomes wide, the numbers are loaded as well.

A failure to read shows the startup problem, as it does on Home today.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Two layouts, chosen by width | One `NavigationSplitView` at every width | The open card moves between two web views. In return, the iPhone keeps the code it was tested with. The other way is the fallback |
| The card keeps `screen` at `.study` | Home with an open card | The side menu must treat Study as Home in a wide window |
| Load all decks after each grade | Only the deck that changed | More reading, but the daily limit and the other direction can change every row |
