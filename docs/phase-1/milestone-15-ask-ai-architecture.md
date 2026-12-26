# P1-M15 architecture: Ask AI

Status: Active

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
    Link -->|link| AI["ChatGPT, or the browser"]
    Link -->|"too long"| Clipboard
```

**The log format and the version of the tables stay as they are.** `wordField` can be read and written since P1-M7. It only gets its screen now. The list of note types comes from tables that exist.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `PromptTemplate` | Domain, new | Name, AI app and text. Fills in `{word}` and `{selection}` |
| `CardWord` | Domain, new | A pure function from a note, its type and the word field to a clean word |
| `StudyCard` | Application | Also keeps the note and its type. Gives the word for the chosen fields |
| `BrowseLibrary` | Application | Also lists the note types in use with their fields |
| `StoreTables`, `DatabaseTables` | Application, Infrastructure | One new read, for that list |
| `ChangeSetting` | Application | No change. It records any setting since P1-M14 |
| `TemplateFiles` | App, `Device/`, new | Reads the template files from the app |
| `PromptLink` | App, `Device/`, new | The only file that knows the addresses of AI apps. A pure function from an AI app and a prompt to a link, or to nothing if it is too long |
| `CardPage` | App, `Device/` | Also gives the text that is selected on the page |
| `AskAIModel`, `AskAIView` | App, `Settings/`, new | The note types and their word fields. The model follows `NewCardsModel`: it loads again after a sync, and brings the old value back if saving fails |
| `StudyModel`, `StudyView` | App, `Study/` | The button, its menu, and the line after copying |
| `AppModel` | App | Creates `AskAIModel`, gives it to the open card, and starts a sync after a change |

## Template files

The files are in [`assets/templates`](../../assets/templates/README.md), for example `chatgpt/Explain.txt`.

- **The folder is the AI app, the file name is the name, and the content is the prompt.** There is no other format to read. Spaces and line breaks at both ends are removed.
- **`project.yml` copies the folder into the app as it is,** like the sample decks for the tests. A new file needs no change there.
- **What the app cannot use is skipped without a message:** a folder that `PromptLink` does not know, an empty file, a file that is not UTF-8 text or does not end in `.txt`, and everything directly in `templates`, such as the README.
- **Only the tests find such a mistake.** `make install` does not run them, so run `make check` after changing a template. The test therefore looks at the files themselves, not at the list that is left after skipping.
- **Each device has the templates of its own install.** Until both have the same one, their menus can differ.

## The word

In this order:

1. Take the chosen field, and of that the first 10,000 bytes. A harmful deck can hold megabytes in one field, and this runs while the screen is drawn.
2. Fill in cloze deletions with their answers, only for a cloze note type. `ClozeText.fill` does this.
3. Remove `[sound:…]` tags, with `CardHTML.without`.
4. Turn `<br>` and the start and end of blocks such as `<div>`, `<p>` and `<li>` into spaces, then remove all other HTML. `HTMLText.plain` alone would join "a<br>b" to "ab". The text filter of cards uses it too, so its result there must not change.
5. Decode entities once, including numeric ones. `HTMLText.unescaped` knows `&#39;` but not `&#x27;`, which Python writes for an apostrophe, so "don't" could arrive as "don&#x27;t".
6. Join runs of spaces and trim.

If the note type does not have the chosen field, or nothing is left of it, do the same with the first field. If nothing is left of that either, there is no Ask AI button for that card.

Both slots are filled in one pass. A word or a selection that contains `{word}` itself is not filled in again.

## The selected text

**The iPhone probe read a Korean word selected by touch** in the action of an Ask AI menu item, with the deck's scripts off. The probe's live readout stayed empty while the selection handles were visible. The production menu reads the text in the menu action. See the [probe results](../research/ai-prompts.md#p1-m15-probe).

- **The app asks the page with one fixed line of its own script:** `return getSelection().toString()`, through `callJavaScript` in the content world `.defaultClient`, which is apart from the page. [Scripts of the deck stay off](../software-architecture.md#untrusted-decks), and nothing from the deck becomes part of that line.
- **It is read when a template is chosen,** and never stored. A selection from the last card therefore cannot be used by mistake. SwiftUI's `Menu` has no documented way to say that it opened, so nothing can depend on that moment.
- **Reading takes a moment.** If another card is open afterwards, nothing happens. If reading fails, the word is used.
- **The selection is plain text.** It is trimmed, cut to 10,000 bytes and otherwise left as it is. An empty one counts as none, and the word is used.
- **It counts toward the length limit,** so a long one leads to copying.

## Opening

- **Everything except ASCII letters and digits is percent-encoded,** as in the [test on the iPhone](../research/ai-prompts.md#tested-on-an-iphone).
- **The app opens the link with SwiftUI's `openURL`,** as it does for a web link on a card. The [iPhone probe](../research/ai-prompts.md#p1-m15-probe) confirmed the plain call at 4,000 encoded characters. iOS [chooses the installed app or the browser](https://developer.apple.com/documentation/xcode/allowing-apps-and-websites-to-link-to-your-content).
- **The address is fixed in the code.** Text from a deck only ever becomes the value of `q`, so it cannot lead elsewhere. Safari submitted the prompt immediately in the simulator. A review step in ChatGPT cannot be assumed for [untrusted decks](../software-architecture.md#untrusted-decks).
- **ChatGPT's own list of links** [names this address with `q`](../research/ai-prompts.md#gemini-and-muse), so the app is meant to take it.

## The word field changes while a card is open

The user can visit Settings and come back to the same card, and a sync can bring another field. The word is therefore not kept with the card. `StudyModel` works it out from the card and the fields that `AskAIModel` has now, so the button and the prompt always agree.

## The list of note types

- **One row for each note type ID that a card in the library uses.** A note type whose notes were all replaced by a newer file does not count.
- **Several files can hold the same ID.** The row takes the name from the latest import, and the fields of all of them, each once.
- **Sorted by name,** then by ID.
- **A chosen field that no file has any more** is shown as the first field, because that is what the prompt uses.

## Checked

Tried on 2026-12-26 on a Mac, with a throwaway program.

| Check | Result |
|---|---|
| Reading the selection in a `WebPage` with scripts off, from `.defaultClient` | Works, with Korean text and line breaks. The page's own script did not run |
| The same without a selection | Empty text, no error |

The program made the selection by script, not by touch.

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Templates only as files | A form in the app, with templates in the permanent log | Changing one needs a new install, which happens every week anyway |
| ChatGPT only | Several apps from the start | If its link stops working, Ask AI needs an app update |
| Fall back to the first field without a message | A warning | A prompt can hold the wrong field |
