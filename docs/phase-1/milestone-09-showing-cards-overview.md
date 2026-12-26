# P1-M9 overview: Showing cards

Status: Done

Tapping a deck opens its cards, question and answer, as the deck's author designed them. No card can run code or reach the internet by itself. The parts are in the [architecture](milestone-09-showing-cards-architecture.md), the steps in the [execution plan](milestone-09-showing-cards-execution-plan.md).

## Goal

The owner can read every card of the 4 development decks on the iPhone, in light and dark mode, on the screen that [studying](../ux-design.md#study) (P1-M11) will use.

## Decided by the owner

Decided on 2026-12-26.

| Topic | Decision |
|---|---|
| Seeing cards before P1-M11 | Tapping a deck opens an early Study screen: Show Answer, then a temporary Next Card button instead of the grades. Nothing is recorded |
| After the last card | The [done screen](../ux-design.md#leaving-and-finishing) appears, not Home. Its early form says "This deck is done", how many cards were shown, and Go Back Home. It leaves out "for today", because nothing is recorded yet and the deck can be opened again at once. P1-M11 adds the rest |
| Play buttons | Final look and size, but silent until P1-M11 |
| Typed answers | Left out completely, even if the answer is then empty. The card warning says so |
| Gestures | A long press selects text, for Copy, Look Up and Translate. No zoom |
| Light page in dark mode | Only a deck's styling can cause it, never colours inside a note |
| Scripts | Mentioned in the import preview, not on the cards |
| Sample deck | One made-up deck with supported, unsupported and harmful cards, in `assets/sample-decks/`. The owner imports it on the iPhone, where it stays until decks can be deleted (P1-M14) |

These were proposed in the plan, and the owner accepted it:

- Going Home closes the card.
- `{{Tags}}` counts as unsupported, because the app does not save tags.
- Furigana and maths show their raw text, with a card warning.
- A smaller iOS text size does not make cards smaller.

After trying it on the iPhone, the owner asked for smaller text on answers. They are now shown at 85% of the deck's text size. This becomes the default of a [setting](../ux-design.md#settings), which P1-M14 adds.

## In scope

- Everything in [support level 1](../research/cards-and-scheduling.md#support-levels) except playing sound.
- The [page defaults](../ux-design.md#how-cards-look): colours, dark mode, text size, play buttons and image width.
- Every protection for cards in [Untrusted decks](../software-architecture.md#untrusted-decks).
- Reading images from the imported deck files.
- The card warning, and the import preview's line about [unsupported features](../ux/messages.md#unsupported-features).
- The early Study screen and the sample deck.

## Out of scope

- The numbers above Show Answer, and choosing the next card (P1-M10). Until then, cards come in deck order.
- Ready, grades, sound, the 0.3-second wait, the Study item in the side menu, and returning to an open card (P1-M11).
- The iPad layout (P1-M13). Until then, the iPad shows the iPhone's screen.
- The owner's test of the sample deck on the iPhone (P1-M17): its images, cloze, hints and warnings, selecting a word with a long press, and opening a web link in Safari. The owner exempted this milestone from it on 2026-12-26.
- The setting for the text size of answers (P1-M14).
- Ask AI (P1-M15).
- Support levels 2 and 3.

## Completion checklist

- [x] Tests cover fields, conditions, filters, cloze, hints, sounds and broken templates. Every unsupported feature is named, and the rest of its card is shown. `CardTemplateTests`, `CardClozeTests` and `CardFeatureTests` check this. The rules were compared with Anki 26.11's own library.
- [x] Tests cover the page in light and dark mode, with and without the deck's own colours and `nightMode` rules, and the limits of the text size. `CardHTMLTests` checks this.
- [x] Harmful cards contact no server, run no script and open no page by themselves. The same test without the protection does see requests, which proves that it can. `CardPageTests` checks this. The form and the links were also tapped in the simulator, and did nothing.
- [x] A card gets images only from its own deck file. Missing media is named in the card warning. `CardPageTests`, `StudyModelTests` and `PackageFolderTests` check this.
- [x] The import preview counts the cards with unsupported features, and names the same features as the cards do, plus scripts. `ImportPreviewTests`, `ImportDeckTests` and `ImportModelTests` check this.
- [x] In the simulator, the sample deck and the 4 decks were checked in light mode, dark mode and the largest text size. The last line of the longest answer scrolls clear of the button. Every card of the sample deck was seen in light and dark mode, but at the largest text size only cards of an owner's deck. Of the 4 decks, the first cards were seen. In dark mode, no page change flashed white. Not looked at: iPad and landscape.
- [x] A card with `id=answer` opens there, with scripts off. `CardPageTests` checks this.
- [x] After the last card, the done screen appears, and a double tap on Next Card does not skip it. Seen in the simulator.
- [x] On the owner's iPhone, cards of the 4 decks look right in light and dark mode, and the play buttons look easy to hit. The owner confirmed it on 2026-12-26.
- [x] `make check` passes.
