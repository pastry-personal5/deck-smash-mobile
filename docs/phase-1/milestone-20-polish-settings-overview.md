# P1-M20 overview: Polish Settings

Status: Done

Let the user choose what the daily limit of new cards counts, and remove two texts from Appearance. The [architecture](milestone-20-polish-settings-architecture.md) describes the parts and the [execution plan](milestone-20-polish-settings-execution-plan.md) the order of work.

## Goal

New Cards in [Settings](../ux-design.md#settings) says whether the number is for each deck or for all decks. Appearance shows only what is needed.

## Decided by the owner

On 2026-12-27.

| Topic | Decision |
|---|---|
| What the limit counts | One of two choices: per deck, or all decks together. The request said "per device" for the second |
| Cards started on another device | Count too, once synced. The limit is for the user, so the choice is not called "per device" |
| Default | Per deck |
| Appearance, Answers | No sample text, and no "100% is the deck's own size." |

## Decided for this milestone

As proposed in the plan. Accepted when the owner had it carried out on 2026-12-27.

| Topic | Decision |
|---|---|
| Installs that never chose | They get the new default too. With 20 decks and a limit of 20, up to 400 new cards a day |
| The number | One number for both choices, 0 to 999. 0 still stops new cards |
| Saving the choice | At once, and shared by the user's devices, like the number |
| Today | Adds up what the decks give. Both directions of a word still count once |
| Appearance | Keeps "Appearance is only for this iPhone." |

## The screen

```text
+--------------------------------------+
| <  New Cards                         |
|                                      |
| New cards a day                   20 |
|                                      |
| Daily limit                          |
|   Per deck                       (x) |
|   All decks together                 |
|                                      |
| Each deck gives up to 20 new cards   |
| a day.                               |
+--------------------------------------+
```

With the second choice, the text is: "All decks together give up to 20 new cards a day." It shows the saved number. With 1, it says "1 new card". With 0, it says "New cards are off."

## In scope

- The choice on New Cards, on iPhone and iPad.
- Home, Ready, Study, the done screen and Today, which follow the choice.
- Removing the two texts from Appearance.

## Out of scope

- A different number for each deck.
- Changes to the other Settings screens.

## Completion checklist

- [x] Without a saved choice, each deck has its own limit. Studying new cards in one deck leaves the limit of the others alone.
- [x] With the second choice, all decks share the limit, as before P1-M20.
- [x] Home, Ready, Study, the done screen and Today agree for both choices, also after changing it in the middle of a day.
- [x] The choice survives a restart and syncs. If saving fails, the old choice comes back with the usual alert.
- [x] Appearance shows neither text. The text size of answers still works.
- [x] Both screens were reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [x] `make check` passes and the affected docs are up to date.
