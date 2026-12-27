# P1-M22 overview: Refactoring

Status: Done

Make the app easier to maintain by consolidating duplicated presentation code and clarifying Study page initialization.

## In scope

- Deck package picking from Import and Manage Decks.
- Status wording shared by Today and Sync.
- The task that starts Study and its callbacks into the model.

## Completion checklist

- [x] Both deck import entry points share one package-picker configuration.
- [x] Today and Sync share their common activity wording and keep their respective status priorities.
- [x] Study initialization has clear task and callback ownership.
- [x] Relevant suites and `make check` pass.
