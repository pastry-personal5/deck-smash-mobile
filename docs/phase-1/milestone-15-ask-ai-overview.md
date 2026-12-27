# P1-M15 overview: Ask AI

Status: Done

A menu on the answer that opens ChatGPT with a prompt about the card's word or the selected text. The parts are in the [architecture](milestone-15-ask-ai-architecture.md), the steps in the [execution plan](milestone-15-ask-ai-execution-plan.md).

## Goal

From an answer to a question about its word in two taps, plus Send if ChatGPT waits for it. The owner calls this the [first better feature](../research/research-items.md#decided-by-the-owner) than AnkiMobile.

## Already decided

- [Opening a link](../research/ai-prompts.md#decision) with the prompt filled in. The browser can submit the prompt immediately. See the [simulator results](milestone-15-ask-ai-execution-plan.md#verification-progress).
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

## Implementation choices

These choices were used when the owner asked to carry out the plan.

| Topic | Proposal |
|---|---|
| The other templates | [Compare, Examples and Remember](../../assets/templates/chatgpt) stay as they are now. Step 8 improves them |
| Word | The first field of the note, unless another one is chosen for the note type. In the owner's decks, the first field is `Headword` |
| Settings | A screen "Ask AI", below Appearance, that holds only this choice. It is shared by the user's devices |
| List of AI apps in Settings | None while ChatGPT is the only one. The owner's [earlier direction](../research/ai-prompts.md#decision), a list of the apps and which are on the device, waits for a second app |
| Two kinds of note with the same name | Each row also shows the name of one of its decks |
| Prompt too long for a link | The app copies the prompt above 4,000 characters after encoding. The [iPhone probe](../research/ai-prompts.md#p1-m15-probe) confirmed 4,000 characters |
| After copying | A line above the card, where the card warning is: "Too long for a link. The prompt was copied, so paste it in ChatGPT." It goes away with the next card or the next template. The word "Copied" alone would not say what to do |
| ChatGPT not installed | The link opens in the browser |
| Order in the menu | By name |

### The settings screen

```text
Ask AI
+-----------------------------------+
| <  Ask AI                         |
|                                   |
| Word                              |
| Basic                     Front v |
| Vocabulary             Headword v |
|                                   |
| The field that holds the word,    |
| for each kind of note.            |
+-----------------------------------+
```

Tapping a field opens a menu of the fields, not another screen. The row in Settings is called Ask AI and shows no value. Without decks, the screen says "No decks yet".

## In scope

- The Ask AI button and menu, on both layouts.
- The templates, read from their files.
- The word field for each note type.

## Out of scope

- Writing, changing or hiding templates in the app. The files are changed instead, and the app is installed again.
- Controlling when ChatGPT submits a prompt after opening the link.
- Answers inside Deck Smash, or any connection of its own to an AI service.
- Slots other than `{word}` and `{selection}`, and sending images or sound.
- Claude, Gemini, Muse and other AI apps.

## Completion checklist

- [x] Step 1 has a recorded result: reading the selection, long prompts, ChatGPT not installed, and the return to the card.
- [x] The bundle and template tests check every template file and its menu name, including invalid app folders, empty files, missing slots and misspelled slots such as `{wrod}`. The prompt text lives in the files.
- [x] A prompt with Korean text, quotes, line breaks, `&`, `+`, `=`, `%` and `#` arrives unchanged.
- [x] The word has no HTML, sound tags or cloze marks, also for words with line breaks and entities such as `&#x27;`. The word-cleaning test covers a 5 MB field and checks the 10,000-byte bound.
- [x] `{selection}` holds the selected text, across lines and in Korean, and the word if nothing is selected. The iPhone probe read a touch selection in the menu action. The page and model tests check line breaks, the fallback word and stale selections.
- [x] The study model exposes Ask AI only on an answer with a word. Tests cover the question, answer, done screen and deleted screen.
- [x] Without ChatGPT, the browser opens. A prompt that is too long is copied, and the line above the card says so.
- [x] Coming back shows the same card and side, silently.
- [x] A chosen word field is used at once, also for the open card, and reaches the second device. The model tests check that a failed save restores the old field and requests the [alert](../ux/messages.md#sync-and-settings).
- [x] No text from a deck can change which app or address is opened. The URL tests cover a value containing a second URL, a fragment and a query separator.
- [x] The button, the menu and the screen were reviewed in the simulator on iPhone and iPad, in light and dark mode and at the largest text size.
- [x] On the owner's iPhone, all four templates work from a real card.
- [x] On the owner's iPhone, Explain also uses selected text from a real card.
- [x] `make check` passes, and the affected docs are up to date. See the [format, lint and test results](milestone-15-ask-ai-execution-plan.md#verification-progress).
