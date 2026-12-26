# P1-M15 overview: Ask AI

Status: Draft

A menu on the answer that opens ChatGPT with a prompt about the card's word or the selected text. The parts are in the [architecture](milestone-15-ask-ai-architecture.md), the steps in the [execution plan](milestone-15-ask-ai-execution-plan.md).

## Goal

From an answer to a question about its word in two taps, plus Send in ChatGPT. The owner calls this the [first better feature](../research/research-items.md#decided-by-the-owner) than AnkiMobile.

## Already decided

- [Opening a link](../research/ai-prompts.md#decision) with the prompt filled in. The user taps Send.
- The [Ask AI button](../ux-design.md#ask-ai) is at the top right, only on the answer.
- The ChatGPT link [works on the owner's iPhone](../research/ai-prompts.md#tested-on-an-iphone).

## Decided by the owner

On 2026-12-26, in answer to questions about this plan.

| Topic | Decision |
|---|---|
| AI app | Only ChatGPT for now. This replaces the earlier plan of ChatGPT and Claude. [Gemini and Muse](../research/ai-prompts.md#gemini-and-muse) were looked at: no working link with a prompt was found for either |
| Templates | Text files in [`assets/templates`](../../assets/templates/README.md), in a folder for each AI app. Never in the code. They are written in the project, not in the app, so there is no form for them and nothing to sync |
| Slots in a prompt | `{word}`, and `{selection}` for the text selected on the card |
| `{selection}` without a selection | The word takes its place, so every template always works |
| The Explain template | Explains the selected text, or else the word: meaning, origin and usage, with photos and diagrams if ChatGPT has any |

## Proposed

Waiting for the owner. Accepted if the owner has the plan carried out without changing them.

| Topic | Proposal |
|---|---|
| Word | The first field of the note, unless another one is chosen for the note type. In the owner's decks, the first field is `Headword` |
| Settings | A screen "Ask AI" that holds only this choice. It is shared by the user's devices |
| Prompt too long for a link | It is copied instead. The limit is measured in step 1, and is about 2,000 characters until then |
| After copying | The Ask AI button says "Copied" for two seconds |
| ChatGPT not installed | The link opens in the browser |
| Order in the menu | By name |

### The settings screen

```text
Ask AI
+-----------------------------------+
| <  Ask AI                         |
|                                   |
| Word                              |
| Vocabulary             Headword > |
| Basic                     Front > |
|                                   |
| The field that holds the word,    |
| for each kind of note.            |
+-----------------------------------+
```

The row in Settings is called Ask AI and shows no value. Without decks, the screen says "No decks yet".

## In scope

- The Ask AI button and menu, on both layouts.
- The templates, read from their files.
- The word field for each note type.

## Out of scope

- Writing, changing or hiding templates in the app. The files are changed instead, and the app is installed again.
- Sending the prompt automatically, which a link cannot do.
- Answers inside Deck Smash, or any connection of its own to an AI service.
- Slots other than `{word}` and `{selection}`, and sending images or sound.
- Claude, Gemini, Muse and other AI apps.

## Completion checklist

- [ ] Step 1 has a recorded result: reading the selection, long prompts, ChatGPT not installed, and the return to the card.
- [ ] Every file in `assets/templates` appears in the menu under its file name. No prompt text is in the Swift code. A test fails for a folder without a known AI app, an empty file or one without a slot.
- [ ] A prompt with Korean text, quotes, line breaks, `&`, `+`, `=`, `%` and `#` arrives unchanged.
- [ ] The word has no HTML, sound tags or cloze marks, also for words with line breaks and entities.
- [ ] `{selection}` holds the selected text, across lines and in Korean, and the word if nothing is selected. A selection from the last card is never used.
- [ ] The button appears only on the answer, and only if the card has a word.
- [ ] Without ChatGPT, the browser opens. A prompt that is too long is copied.
- [ ] Coming back shows the same card and side, silently.
- [ ] A chosen word field is used at once, and reaches the second device.
- [ ] No text from a deck can change which app or address is opened.
- [ ] The button, the menu and the screen were reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [ ] On the owner's iPhone: every template once from a real card, and Explain also with a selection.
- [ ] `make check` passes, and the affected docs are up to date.
