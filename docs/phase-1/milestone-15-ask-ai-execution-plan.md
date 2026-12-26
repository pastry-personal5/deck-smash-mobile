# P1-M15 execution plan: Ask AI

Status: Draft

The order of work for Ask AI, and how each step is checked. The goal and the checklist are in the [overview](milestone-15-ask-ai-overview.md), the parts in the [architecture](milestone-15-ask-ai-architecture.md).

## Order of work

Tests come before code in steps 2 to 5.

1. **The owner's iPhone,** with a throwaway app, as in P1-M5:
   - Select text on a card in a `WebPage` with scripts off. Read it from the app, before and after a tap on a menu in the toolbar. If this fails, stop and ask the owner about `{selection}`.
   - Send prompts of about 1,000, 2,000, 4,000 and 8,000 encoded characters to ChatGPT. Korean text takes 9 characters for each syllable.
   - Try the link without ChatGPT installed.
2. **`CardWord` and `PromptTemplate`,** in `DomainTests`: each step of cleaning, a missing and an empty field, cloze, both slots, no selection, and a word that contains `{word}`.
3. **The word field,** in `ApplicationTests`: the note types in use, two files that use one ID for different fields, and a changed field. Add it to `TwoDevicesTests`.
4. **`TemplateFiles` and `PromptLink`,** in `AppTests`: every shipped file is valid and listed, the exact link, every special character, the limit, and that a hostile word stays inside `q`. Opening is passed in, so no test leaves the app.
5. **`StudyModel`,** in `AppTests`: when the button appears, a word field that changes while a card is open, and a selection that belongs to the last card.
6. **The screens:** the button and its menu, and Ask AI in Settings.
7. **The simulator,** as in the checklist. It has no ChatGPT app, so this also covers the browser.
8. **The owner's iPhone,** after `make install`: every template from one real card, and Explain also with a selection. Improve the prompts with the owner if an answer is not useful.
9. **Finish:** the docs below and `make check`.

## Docs to change

- [AI prompt buttons](../research/ai-prompts.md): the results of step 1.
- [Data and sync](../architecture/data-and-sync.md#log-entries): remove the planned key `promptTemplate`, which was never written.
- [Software architecture](../software-architecture.md): the new parts, and templates that are no longer a setting.
- [UX design](../ux-design.md#settings), [UX terms](../ux-terms.md) and [Messages](../ux/messages.md): the screen, "Copied", and that the button no longer waits for a first template.
- The [templates' README](../../assets/templates/README.md), which says that the app does not read them yet.
- [Research items](../research/research-items.md#still-open): the open topic about AI apps is settled.
- [Phase 1](phase-1.md), the README, and the [changelog](changelog.md) if the work departs from this plan.

## Easy to get wrong

- **`+` in a link** means a space to some servers. It must be encoded.
- **Line breaks in the prompt text** belong to the template and stay. Only the word loses its own.
- **Two decks can use one note type ID** for different fields. The screen offers the fields of both.
- **The menu must not stop taps on the grades** after it closes.
- **Opening ChatGPT counts as leaving the app.** Sound stops, a sync starts, and nothing else changes.
