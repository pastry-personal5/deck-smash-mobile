# Studying the owner's decks

Status: Done

What the owner's real decks contain, and what they demand from the study screen. Researched 2026-12-25 from 20 decks in the local `data/` folder, which is not in Git.

## The decks

| | |
|---|---|
| Decks | 20: ten book units, each English to Korean and Korean to English |
| Cards | 1,704, all new |
| Format | [Legacy 1](anki-formats.md#the-three-versions), written by ai-anki-deck-creator |
| Content | Text, CSS and MP3. No images, scripts, cloze or maths |
| Audio | 4,481 different clips, 120 MB. The 20 files total 254 MB because both directions repeat the clips |

The Swift reader opened all 20 decks. Apple's audio player opened every clip on a Mac. The [first support level](cards-and-scheduling.md#support-levels) covers these decks.

**Match decks by name, not ID.** All ten decks of one direction share the same internal deck ID. Anki also matches by name.

## Repeated words

**Problem:** 32 words appear in two or three units, always with different example sentences. Importing all 20 decks into Anki 26.11 left 1,634 cards. The other 70 were merged into earlier cards, and the newer unit's text replaced the older text.

**Cause:** ai-anki-deck-creator deliberately builds the note `guid` from the headword and direction, not the unit. Anki then sees one note.

| Option | Result |
|---|---|
| A. Copy Anki | One card per word. Older examples are lost, and later units look incomplete |
| **B. One card per deck** (chosen) | Nothing is lost. A repeated word is studied once per unit, with separate progress |
| C. One card, all versions on the answer | Least studying and nothing lost, but needs merging code and makes long answers longer |

**The owner chose B on 2026-12-25.** Identify a card by deck name, note `guid` and card number. Renaming a deck in the exporter would then start it fresh, so the app should ask when a new deck shares most of its notes with an existing one. B adds 70 cards to 1,634, about 4%.

## Audio length

| Direction | Question side, typical | Answer side, typical | Answer side, longest |
|---|---|---|---|
| English to Korean | 1.3 s | 15.2 s | 40.8 s |
| Korean to English | 2.7 s | 14.1 s | 60.7 s |

**The owner chose on 2026-12-25 to play all answer audio, in order.** At 100 reviews a day, hearing every answer in full takes about 25 minutes. The [UX design](../ux-design.md#sound) says what stops it and how to play a clip again.

[AnkiMobile](https://docs.ankiweb.net/ankimobile/preferences.md) can hide play buttons and replay audio with a tap or swipe. Anki's deck option only turns autoplay [on or off](https://docs.ankiweb.net/manual/deck-options.md#audio).

**Hands-free listening** is possible later. A free Apple account [allows background modes](https://developer.apple.com/help/account/reference/supported-capabilities-ios), which audio needs to continue on the lock screen.

## Daily workload

Simulated with Anki 26.11's own FSRS simulator: 1,704 cards, default settings, 90% target retention, no review limit.

| New cards a day | All cards introduced by | Average reviews a day, first 90 days | Busiest day |
|---|---|---|---|
| 10 | Day 171 | 38 | 81 |
| 20 | Day 86 | 79 | 118 |
| 40 | Day 43 | 94 | 177 |

Aiming for 85% retention instead cuts reviews by roughly a quarter to a third. These are model estimates, not the owner's results.

**One limit for everything.** Anki's default of 20 new cards applies to each deck. Studying 20 separate decks could introduce 400 new cards a day. Deck Smash therefore began with one daily limit across all decks. The owner chose 20 as the default, and on 2026-12-27 made it [per deck, with one limit for all decks as a choice](../phase-1/milestone-20-polish-settings-overview.md#decided-by-the-owner).

**Both directions of a word.** They are separate notes, so Anki's [sibling burying](https://docs.ankiweb.net/manual/deck-options.md#burying) does not keep them apart. The owner chose to keep them on different days. The app can pair them by unit and `Headword`. We found no solid study of how much this matters.

**Unit order.** File names mix `unit11` and `unit-31`. Sort by the number, not the text.

## Reminders

Daily reminders can use [local notifications](https://developer.apple.com/documentation/usernotifications/scheduling-a-notification-locally-from-your-app), which the phone schedules itself. Push notifications need the paid program and are not needed.

## Not tested

Nothing here ran on an iPhone. How the cards look in the app's web view has not been checked.
