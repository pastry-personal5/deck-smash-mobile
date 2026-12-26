# P1-M9 architecture: Showing cards

Status: Done

The parts that turn a stored note into a card on screen, and how they keep a harmful card contained. It adds detail to the [software architecture](../software-architecture.md), whose rules apply. The goal is in the [overview](milestone-09-showing-cards-overview.md).

## From note to screen

```mermaid
flowchart LR
    Store["Store<br/>note and note type"] --> Session
    Library["PackageLibrary<br/>media"] --> Session["StudySession<br/>next card"]
    Session --> Model["StudyModel<br/>card and side"]
    Model --> Renderer["CardRenderer<br/>page, sounds, features"]
    Renderer --> Page["CardPage<br/>web view"]
    Library -. "deck:// images" .-> Page
```

A page is made each time a side is shown, and again when dark mode or the text size changes. Nothing made here is saved, so the database and the log stay as they are.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `CardRenderer` | Domain | A pure function from a note, its note type, the card number, the deck name, the side and the look to a `CardSide` |
| `CardSide` | Domain | The whole HTML page, whether it is dark, its sounds, the names of its images, and its unsupported features |
| `ClozeText`, `HTMLText`, `CardHTML` | Domain | Parts of the renderer: cloze deletions, the little it needs to know about HTML, and the page around a card |
| `CardLook` | Domain | Dark or light, and the text scale from 1 to 2. The page of an answer takes 85% of it |
| `CardFeature` | Domain | One case for each [unsupported feature](../ux/messages.md#unsupported-features) |
| `ImportPreview` | Domain | Gains the number of cards for each feature in each deck |
| `PackageLibrary` | Application | Gains one method: the media of a kept file, as a `PackageMedia` |
| `PackageMedia` | Application | A function that reads one sound or image by name. A plain value, not a fifth port |
| `StudySession` | Application | An early version. For one deck, gives the next card in deck order with its note, note type and media. P1-M10 and P1-M11 add the queue, the numbers and grading |
| `StudyCard` | Application | One card: makes its sides, and finds the media that cannot be read |
| `MediaReader` | Infrastructure | Taken out of `PackageReader`. Opens a kept file for its media only, without a temporary copy and without reading the database |
| `CardPage` | App, `Device/` | Owns the `WebPage`, its protection and the `deck://` images |
| `StudyModel`, `StudyView` | App, `Study/` | The open card, its side and warning, Show Answer and Next Card. After the last card, the early done screen |

## The renderer

**Templates**

- It reads a template once from left to right, without regular expressions and without recursion that a deck controls. Conditions and cloze deletions can be nested.
- A field counts as empty if it holds only spaces, `<br>` and `<div>`, as in Anki.
- Filters apply from the field outwards, so `{{text:hint:Field}}` makes the hint first.
- `{{Deck}}`, `{{Subdeck}}`, `{{Card}}`, `{{Type}}` and `{{FrontSide}}` work. `{{Tags}}` and `{{CardFlag}}` give nothing, and `{{Tags}}` is reported.
- `{{hint:Field}}` becomes a `<details>` element, or nothing if the field is empty.
- An unknown field or an unclosed condition is reported as a broken template. An unknown filter is reported, and the field is shown without it.
- One side holds at most 5 million characters. Otherwise, a small file could repeat a long field until memory runs out. Text that fields and filters read again and again counts too, up to four times that length, even if nothing of it is shown.

**Sounds**

- Each `[sound:…]` tag becomes a link to `play:<n>`, where `n` is its place in the list of sounds.
- Sounds from `{{FrontSide}}` keep their buttons on the answer, but are marked so that P1-M11 does not play them by itself.

**Images:** a file name with `#` or `%` is percent-encoded, because both have a meaning of their own in an address.

**The page**, in this order:

1. The content policy. Nothing from the deck comes before it.
2. The app's [defaults](../ux-design.md#how-cards-look).
3. The deck's CSS, which can therefore change the defaults.
4. A body with the classes `card`, `card<n>` and `mobile`. For cloze, `n` is the cloze number, as in Anki. In dark mode it also gets `nightMode` and the older `night_mode`.

**Light page in dark mode:** used when the CSS or the templates set `color` or `background`, and neither mentions `nightMode`, `night_mode` or `prefers-color-scheme`. Notes are not looked at.

## The import preview

`ImportDeck` renders both sides of every card once, while it reads the file, and keeps only the features. Answering a question or adding a file does not render again. This takes about 0.15 ms for a card of the owner's decks, measured on a Mac. The preview and the cards share this code, so they cannot disagree. A card that is in two of the chosen files counts once.

## Protection

Each row works without the others.

| Layer | Rule |
|---|---|
| Scripts | `allowsContentJavaScript` is off, for every load |
| Content policy | Everything is forbidden except images and fonts from `deck:` and `data:`, and inline styles. Frames, forms and `<base>` are forbidden too |
| Content rule | Blocks every address except `deck:` and `data:`. No card is shown until this rule is ready. If it cannot be made, no card is shown at all |
| Navigation | Only the one load that the app started is allowed, and jumps within the page. A tapped `http` or `https` link opens in Safari, and a tapped `play:` link goes to the app. Everything else is cancelled, also on a redirect to the same page |
| `deck://` | Answers only with media of the package that the current card comes from. The name is looked up in the media list, never used as a path. Every page gets a new random address, so late requests of the last card find nothing |
| Storage | `WKWebsiteDataStore.nonPersistent()` |
| Gestures | Text selection is on. Zoom, link previews, and swiping back or forward are off |

## Checked

Tried on 2026-12-26 in the iOS 27.0 simulator, on iPhone and iPad.

| Check | Result |
|---|---|
| A page with 11 kinds of web requests, in `WebPage` | Without protection, 9 connections. With all of it, none |
| Each protection alone | The content policy still let the redirect through, and opened one more connection. The content rule alone stopped all requests, but scripts still ran. The navigation rule alone let images and styles load |
| `-webkit-text-size-adjust` at 200% | Text of 20 pixels becomes 40, also on iPad. Corrected in P1-M13: a 13-inch iPad ignored it until the app [asked for mobile pages](milestone-13-ipad-layout-architecture.md#text-size-on-large-ipads) |
| A page address that ends in `#answer`, with scripts off | The page opens there |

## When something fails

| Failure | Result |
|---|---|
| The deck file is not on this device, for example after a backup is restored | The card is shown, and all its media count as missing |
| An image is damaged or too large | It counts as missing. The card is shown first, and the warning follows once all its media were read |
| The database cannot be read | The existing full screen for [startup problems](../ux/messages.md#startup) |
| The web view's process ends | The same side is loaded again, also when this happens later, such as in the background. If it ends again within 10 seconds, the card stays empty |

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| Make the page when it is shown | Saving finished pages at import, which would need a rebuild after every fix, and for each look | Every import renders all cards once to count features |
| An early `StudySession` and Study screen | A separate card browser, which P1-M11 would throw away | Next Card is temporary |
| Serve images one by one through `deck://` | Putting them into the page as `data:` text | A small handler in the app |
