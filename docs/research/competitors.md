# Alternatives for studying our decks on iPhone and iPad

Researched 2026-12-25. See [feasibility.md](feasibility.md) for the deck format and the case for building an app.

## Conclusion

**We can probably study our decks for free, for as long as we like.** Eight of the 16 apps below state no limit on cards, decks or reviews in their free version. In most of them, paid plans sell extras such as AI card generation, sync, statistics or authoring tools, which our decks do not need. The decks already come with text, audio and layout.

### Recommendations

| Situation | App | Why |
|---|---|---|
| **Try first** | Deckmere | Free "with no cap and no time limit"; confirms it reads the older package format we export; iPhone and iPad |
| Deckmere's layout is too plain | StudyDaily | Free with unlimited cards and decks; iPhone and iPad; shows ads, but never on a review card |
| iPhone only | PASS LOOP | Promises "everything that is free today stays free"; no ads |
| iOS 26 and no paid tier wanted | Remembin | Entirely free, no ads, own iCloud sync; but a new 1.0 app |
| Willing to pay once | RivetCards or AnkiMobile | RivetCards has the best documented match with our files; AnkiMobile is the official app with the longest record |

If a free app passes the [test](#test-before-choosing) below, building our own app is hard to justify for personal use.

### How far to trust "free forever"

- It is a promise, not a guarantee. A developer can change the terms or withdraw the app.
- Most of these apps were released in 2026 and have few or no US ratings.
- Our risk is small: ai-anki-deck-creator can export the decks again. **Study progress is what we could lose**, so choose an app that can export or back it up, and do so regularly.

## What qualifies

An app is listed only if its maker states that it imports Anki `.apkg` files and keeps or plays the audio in imported decks.

ai-anki-deck-creator writes Anki's **older** package format (`collection.anki2`) with **MP3** audio. RivetCards and Deckmere say they read older packages. For AnkiMobile this is inferred, because it is Anki's own app. The other 13 say `.apkg` without naming a version; they will probably work.

**No app has been tested with a real deck.** Everything here comes from store pages, vendor sites and manuals. Prices are from the US App Store.

## Free versus paid

### No stated study limit in the free version

| App | Free | Paid adds | Price |
|---|---|---|---|
| [Deckmere](https://apps.apple.com/us/app/id6801221665) | Unlimited cards, decks and review; import, export, backup; 5 generated cards a day | Creating cards with images, audio or cloze; cards from PDFs and photos; mistake list; goal dates; bulk editing | $14.99 once |
| [StudyDaily](https://apps.apple.com/us/app/id6799936066) | Unlimited cards and decks; import, export, offline study, backup. [Has ads](https://www.studydaily.app/en/pricing) | No ads; sync between devices; AI cards, tutor and practice tests | $1.99 weekly, $29.99–$39.99 yearly, $69.99 once |
| [PASS LOOP](https://apps.apple.com/us/app/id6812357809) | All study modes, import, export, statistics, widgets; no daily limit or ads | Hands-free Listen Mode; schedule tuned to your history; cosmetic items | $9.99 once |
| [Remembin](https://apps.apple.com/us/app/id6826001249) | Everything, including iCloud sync, import and export; no ads | Nothing is sold | Free |
| [Moku](https://apps.apple.com/us/app/id6791656113) | Everything listed, including statistics and Apple Watch | Nothing is sold; no promise about the future | Free |
| [MintDeck](https://apps.apple.com/us/app/id6754179049) | [Unlimited decks and cards](https://www.mintdeck.app/), import, export, quizzes, audio mode, iCloud sync; no ads | Cloud AI generation and premium voices; optional supporter payments | Credits $4.99 for 100, $9.99 for 400 |
| [Swiftflip](https://apps.apple.com/us/app/id6746496551) | [Unlimited decks and cards](https://hksw.io/products/swiftflip/pricing/), practice, import, export | Folders and Smart Decks; AI generation; full statistics; themes | $4.99 monthly, $39.99 yearly, $79.99 once |
| [Deckstreak](https://apps.apple.com/us/app/id6764139660) | Importing, studying, creating and editing "stay free" | Listen mode; statistics; widgets | $6.99 once |

### Limited free version

| App | Free limit | Paid adds | Price |
|---|---|---|---|
| [RivetCards](https://apps.apple.com/us/app/id6837375492) | Study 100 of your own cards; every feature included; unlimited import, editing and export | Unlimited study cards | $9.99 once; [$14.99 after 2027-01-31](https://rivetcards.com/) |
| [Discito](https://apps.apple.com/us/app/id6762582317) | Store page says 200 cards; [its website](https://discito.app) says unlimited | **Updating an imported deck without losing progress**; `.apkg` export; exam plan; AI cards; quiz modes | $14.99 once |
| [AnkiFlow](https://apps.apple.com/us/app/id6759084027) | 3 top-level decks | Unlimited decks; iCloud sync; custom study; advanced statistics | $0.99 once |
| [Ancurio](https://apps.apple.com/us/app/id6761021228) | [5 decks](https://ancurio.net/), unlimited cards and reviews; 7 days of statistics | Unlimited decks; sync; web version; deck library; AI helper; full statistics | $5.99 monthly, $29.99 yearly, $79.99 once; medical decks cost more |
| [Guru](https://apps.apple.com/us/app/id6757980593) | 5 decks | Unlimited decks; card editing; sync; Study Lock | $4.99 monthly, $39.99 yearly, $24.99 once |
| [Cogni](https://apps.apple.com/us/app/id6737768905) | 40 card reviews a day; one AI generation | Unlimited reviews; text-to-speech; AI generation | $7.99–$14.99 monthly, $19.99–$49.99 yearly, $69.99–$99.99 once |

Deck limits matter less to us than card limits. Two packages, one per direction, fit within three or five decks. Exporting each book unit as its own deck would not.

### Paid only

| App | What you get | Price |
|---|---|---|
| [AnkiMobile](https://apps.apple.com/us/app/id373493387) | Everything, including free AnkiWeb sync with Anki on a computer | $24.99 once |
| [KinetMemory](https://apps.apple.com/us/app/id6815923723) | Everything; no sync, and deleting the app deletes all data | $6.99 once |

## Known issues for our decks

| App | Issue |
|---|---|
| Deckmere | [Removes style blocks](https://deckmere.com/import-anki) and simplifies some formatting. Custom note types need their fields mapped |
| RivetCards | [200 MB limit](https://rivetcards.com/apkg/) per package. Scripts are removed; our cards use none |
| AnkiFlow | Importing an updated deck [creates a second copy](https://ankiflow.app/guides/import-apkg) |
| Swiftflip | Needs iOS 26. Merging an updated deck [skips duplicates](https://hksw.io/products/swiftflip/guides/import-an-anki-deck/) |
| Discito | Updating an imported deck is a paid feature, with a trial |
| PASS LOOP | iPhone app, not designed for iPad. No cloud sync; backup is by file |
| StudyDaily | Custom templates are not guaranteed |
| Remembin | Needs iOS 26 |

AnkiMobile should handle updates best: Anki's manual says re-importing a newer package [updates existing notes](https://docs.ankiweb.net/manual/importing/packaged-decks.md).

## Track record

| App | First release | US ratings |
|---|---|---|
| AnkiMobile | 2010-05 | 2,538 (3.9) |
| Cogni | 2024-11 | 1,736 (4.7) |
| MintDeck | 2025-11 | 76 (4.7) |
| Ancurio | 2026-04 | 19 (4.7) |
| Swiftflip | 2025-05 | 3 |
| Discito | 2026-06 | 3 |
| Guru | 2026-05 | 3 |
| Deckstreak | 2026-05 | 2 |
| StudyDaily | 2026-08 | 1 |
| Moku | 2026-08 | 1 |
| Deckmere | 2026-08 | 0 |
| KinetMemory | 2026-09 | 0 |
| Remembin | 2026-10 | 0 |
| PASS LOOP | 2026-11 | 0 |
| RivetCards | 2026-11 | 0 |
| AnkiFlow | 2026-12 | 0 |

Average scores are shown only for apps with more than ten ratings.

## Test before choosing

Use one real English → Korean deck and one Korean → English deck. Start with Deckmere, then StudyDaily.

1. Does the package import with the right number of cards?
2. Does every clip play? Some cards have several clips for the headword, meanings and examples.
3. Is the layout readable? Our cards carry their styling inside the `Front` and `Back` fields, which some apps remove.
4. Do Korean text and IPA display correctly?
5. After studying a few cards, re-export the deck with a small edit and import it again. Do cards update and keep their progress, or appear twice?
6. Can study progress be backed up or exported without paying?
