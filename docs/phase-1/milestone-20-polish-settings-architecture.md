# P1-M20 architecture: Polish Settings

Status: Done

The choice is one more synced setting, and the queue counts today's new cards by deck. The [overview](milestone-20-polish-settings-overview.md) gives the scope and the [execution plan](milestone-20-polish-settings-execution-plan.md) the order of work.

## Parts

| Part | Layer | What changes |
|---|---|---|
| `Settings`, `Setting` | Domain | The new setting, per deck by default |
| `LogEntry` | Domain | Reads and writes its key |
| `StudiedToday` | Domain | Holds the number of cards started today for each deck, not one total |
| `StudyQueue`, `DeckSummary` | Domain | Apply the limit to each deck or to all |
| `StoreTables.studied(on:)` | Application, Infrastructure | Counts by deck. The `schedule` table already has the deck of each card, so no table changes |
| `BrowseLibrary`, `StudySession` | Application | Pass the choice on |
| `NewCardsModel`, `NewCardsView` | App, `Settings/` | The two choices, with a checkmark as on Sound |
| `AppearanceView` | App, `Settings/` | Loses the two texts and the code only they use |

## The setting

The [log](../architecture/data-and-sync.md#log-entries) gets the key `newCardsLimit`, with the value `deck` or `all`. Without an entry it is `deck`. `newCardsPerDay` stays as it is, so the number needs no change.

An older app keeps the entry but does not apply it, and [asks for an update](../architecture/data-and-sync.md#log-entries). Until then it shares the limit between all decks.

## Counting

| Choice | What is left for a deck |
|---|---|
| Per deck | The limit, less the cards of this deck started today |
| All decks together | The limit, less the cards of all decks started today, as now |

- **One queue for a deck and for Today.** Today passes the cards of all decks at once, so the queue keeps what is left for each deck.
- **Both directions of a word** stay on different days. A card held back for this does not use up the limit, as now.
- **Deleted decks** count only with the second choice.
- **Changing the choice** changes no saved progress. The next count simply uses the other rule.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| A second key in the log | A new form of `newCardsPerDay` | Two entries to read. An older app still understands the number |
| Syncing the choice | Each device keeps its own | Changing it on one device changes the other. Otherwise the same number would mean two things |
