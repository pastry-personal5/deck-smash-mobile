# Alternatives for studying our decks on iPhone and iPad

Status: Archived

Written 2026-12-25, before the owner [decided to build the app](../research/research-items.md#decided-by-the-owner). The recommendation no longer applies, and prices are from that day. See also [feasibility.md](feasibility.md).

## Requirements

1. Imports the Anki `.apkg` files exported by ai-anki-deck-creator.
2. Plays the MP3 audio inside those decks.
3. Plays the audio automatically when a card front opens, without a tap.
4. **Syncs decks, audio and study progress across devices.**

## Conclusion

**AnkiMobile is the recommendation, at $24.99 once.** It is the only app found whose maker documents automatic playback and sync of decks, audio and progress. One purchase covers all devices on the same Apple ID, and sync has no extra fee.

- **Cheaper:** Deckstreak, $6.99 once. Its sync needs the paid version, and its notes do not say whether audio syncs.
- **Free:** MintDeck. It syncs audio through iCloud at no cost, but its automatic playback may be a synthetic voice instead of our MP3s.

No free app is confirmed to meet all four requirements. MintDeck is the only free one that might, so test it before paying.

No app has been tested with a real deck. The evidence comes from store pages, release notes, vendor sites and manuals. Prices are from the US App Store.

## Shortlist

| | AnkiMobile | Deckstreak | MintDeck |
|---|---|---|---|
| Store page | [App Store](https://apps.apple.com/us/app/id373493387) | [App Store](https://apps.apple.com/us/app/id6764139660) | [App Store](https://apps.apple.com/us/app/id6754179049) |
| **Cost with sync** | $24.99 once | $6.99 once | Free |
| **Automatic audio** | [Documented](https://docs.ankiweb.net/manual/deck-options.md); on by default | On by default, per release 1.9.1; does not say which side | "Auto audio reads the front, the back, or both" (1.7.0); may be a synthetic voice |
| **Syncs progress** | [Yes](https://docs.ankiweb.net/manual/syncing.md) | Yes (1.9.1) | Not stated separately from decks; likely |
| **Syncs audio** | [Yes](https://docs.ankiweb.net/manual/syncing.md) | Not stated | Yes (1.6.3), but must be turned on: new installs keep files on the device |
| Sync service | AnkiWeb account | iCloud | iCloud |
| Devices | iPhone, iPad, Mac, Windows, Linux, web; Android through AnkiDroid | iPhone, iPad, Mac with Apple silicon | iPhone, iPad |
| Older `.apkg` format we export | Inferred, since it is Anki's own app | Not stated; likely | Not stated; likely |
| First release | 2010-05 | 2026-05 | 2025-11 |
| US ratings | 2,538 (3.9 average) | 2 | 76 (4.7 average) |

## Sync details to know

**AnkiMobile**
- Anki on a computer is free. A deck can be imported there and synced to the phone, so there is no need to move files to each device.
- The first sync of a deck with many clips takes time, and [audio can be missing until it finishes](https://docs.ankiweb.net/ankimobile/syncing.md).
- Reviews made on two devices before syncing are normally merged.
- AnkiWeb [may delete decks](https://ankiweb.net/account/terms) from accounts unused for 6 months or longer. Copies on the devices are separate.

**Deckstreak**
- Sync was added in release 1.9.1, so it is new.

**MintDeck**
- Audio location is set in **Profile → Data & Storage → Where Your Files Live**.
- Past releases fixed sync faults, including decks that lost some cards after syncing (1.6.5). Keep backups.

## What our decks need

- Each audio clip is a `[sound:…]` tag in the card's HTML. Our exported deck settings also turn autoplay on, which AnkiMobile should respect. Other apps may ignore that setting.
- A front plays sound only if audio was generated for it: the headword for English → Korean, and the meanings for Korean → English.
- Korean → English fronts can hold several clips. The app should play them in order, not only the first.
- To hear example sentences on the front too, turn on **Include example sentences on the card front** in ai-anki-deck-creator. It is off by default.

## Removed

| App | Reason |
|---|---|
| StudyDaily | [Sync needs Premium](https://www.studydaily.app/en/pricing): $1.99 weekly, $29.99–$39.99 yearly or $69.99 once. Automatic playback of our MP3s is also unconfirmed |
| Cogni | Sync is free, but study is limited to 40 reviews a day. Unlimited costs $19.99–$49.99 yearly or $69.99–$99.99 once. Automatic playback is mentioned without detail |
| RivetCards | Audio is "tap-to-play"; no device sync |
| Deckmere, PASS LOOP, Remembin, Moku, Swiftflip, Discito, AnkiFlow, Ancurio, Guru, KinetMemory | No mention of automatic playback during normal review was found |

## Test before choosing

Use one real English → Korean deck and one Korean → English deck.

**Free first step:** import both decks into Anki on the Mac. This confirms at no cost that the decks, clips and automatic playback work in Anki itself. Then test MintDeck on the phone.

1. Does the front play by itself when the card opens?
2. Is it our MP3 or a synthetic voice?
3. Do all clips on a Korean → English front play, in order?
4. **Does the deck reach the second device with its audio?**
5. **After studying on one device, do the due cards change on the other?**
6. Does it still play with the silent switch on? AnkiMobile needs [**Always Duck + Ignore Mute**](https://docs.ankiweb.net/ankimobile/preferences.md) for this.
7. Are the layout, Korean text and IPA readable?
8. After importing an edited version of the deck, do cards update and keep their progress, or appear twice? Anki [updates existing notes](https://docs.ankiweb.net/manual/importing/packaged-decks.md).
