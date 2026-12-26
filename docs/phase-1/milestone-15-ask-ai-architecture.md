# P1-M15 architecture: Ask AI

Status: Draft

How a word or a selection becomes a prompt, and how the prompt reaches ChatGPT. It adds detail to the [software architecture](../software-architecture.md). The goal is in the [overview](milestone-15-ask-ai-overview.md).

## From word to link

```mermaid
flowchart LR
    Note["Note and its type"] --> Word["CardWord"]
    Field["Word field"] --> Word
    Word --> Fill["PromptTemplate"]
    Selection["Selected text"] --> Fill
    Files["Template files"] --> Fill
    Fill -->|prompt| Link["PromptLink"]
    Link -->|"link, or browser"| AI["ChatGPT"]
    Link -->|"too long"| Clipboard
```

**The log format and the version of the tables stay as they are.** `wordField` can be read and written since P1-M7. It only gets its screen now.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `PromptTemplate` | Domain, new | Name, AI app and text. Fills in `{word}` and `{selection}` |
| `CardWord` | Domain, new | A pure function from a note, its type and the word field to a clean word |
| `StudyCard` | Application | Gives the word of its note for a chosen field |
| `BrowseLibrary` | Application | Also lists the note types in use with their fields |
| `StoreTables` | Application | One new read, for that list |
| `ChangeSetting` | Application | No change. It records any setting since P1-M14 |
| `TemplateFiles` | App, `Device/`, new | Reads the template files from the app |
| `PromptLink` | App, `Device/`, new | The only file that knows the addresses of AI apps. Opens the link, or copies |
| `CardPage` | App, `Device/` | Also gives the text that is selected on the page |
| `AskAIView` | App, `Settings/`, new | The word fields |
| `StudyModel`, `StudyView` | App, `Study/` | The button and its menu |

## Template files

```text
assets/templates/
  chatgpt/
    Explain.txt
```

- **The folder is the AI app, the file name is the name, and the content is the prompt.** There is no other format to read. Spaces and line breaks at both ends are removed.
- **`project.yml` copies the folder into the app as it is,** like the sample decks for the tests. A new file needs no change there.
- **A folder that `PromptLink` does not know is skipped,** and so is a file directly in `templates`, such as the README. A test finds a wrong folder before the install.
- **Each device has the templates of its own install.** Until both have the same one, their menus can differ.

## The word

In this order:

1. Take the chosen field. If the note type does not have it, or it is empty, take the first field.
2. Fill in cloze deletions with their answers.
3. Remove `[sound:…]` tags.
4. Turn `<br>` and the ends of blocks into spaces, then remove all other HTML. `HTMLText.plain` alone would join "a<br>b" to "ab".
5. Decode entities, then join runs of spaces and trim.

If nothing is left, there is no Ask AI button for that card.

Both slots are filled in one pass. A word or a selection that contains `{word}` itself is not filled in again.

## The selected text

**Not tested yet.** [Step 1](milestone-15-ask-ai-execution-plan.md#order-of-work) must answer whether the app can read the selection, and whether it is still there after a tap on Ask AI.

- **The app asks the page with one fixed line of its own script,** run apart from the page. [Scripts of the deck stay off](../software-architecture.md#untrusted-decks), and nothing from the deck becomes part of that line.
- **It is read when the menu opens,** not when a template is chosen, because the tap may clear it.
- **The selection is plain text.** It is trimmed and otherwise left as it is. An empty one counts as none, and the word is used.
- **It counts toward the length limit,** so a long one leads to copying.

## Opening

- **Everything except ASCII letters and digits is percent-encoded,** as in the [test on the iPhone](../research/ai-prompts.md#tested-on-an-iphone).
- **First with `universalLinksOnly`,** which opens the link only in an installed app. If iOS says no, the same link opens in the browser.
- **The address is fixed in the code.** Text from a deck only ever becomes the value of `q`, so it cannot lead elsewhere. The user reads the prompt before tapping Send, which matters because [decks are untrusted](../software-architecture.md#untrusted-decks).
- **ChatGPT's own list of links** [names this address with `q`](../research/ai-prompts.md#gemini-and-muse), so the app is meant to take it.

## The word field changes while a card is open

The user can visit Settings and come back to the same card. The word is therefore worked out when the menu opens, not once for each card.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Templates only as files | A form in the app, with templates in the permanent log | Changing one needs a new install, which happens every week anyway |
| ChatGPT only | Several apps from the start | If its link stops working, Ask AI needs an app update |
| Fall back to the first field without a message | A warning | A prompt can hold the wrong field, which the user sees before Send |
