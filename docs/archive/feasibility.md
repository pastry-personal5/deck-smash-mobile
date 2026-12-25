# Feasibility: iOS app for studying Anki decks

Status: Archived

Written 2026-12-25, before the owner [decided to build the app](../research/research-items.md#decided-by-the-owner). It covers only decks from ai-anki-deck-creator. Replaced by the [research](../research/research-items.md). See [competitors.md](competitors.md) for existing apps and their prices.

## Question

Can we build an iOS app that helps a user memorize material, as AnkiMobile does, using decks exported by ai-anki-deck-creator (private repository)?

## Conclusion

Yes. A native, offline reviewer for those decks is low-risk technically. The main limits are AnkiWeb's terms and the license on Anki's engine.

## Recommendation

Not yet decided by the owner.

**Do not build the app now. Use an existing app for personal study.** Building is feasible, but [AnkiMobile](competitors.md) is documented to cover what we need: our decks, automatic front audio, and sync of decks, audio and progress. It costs $24.99 once. Our own app would need its own sync, because AnkiWeb does not accept third-party clients.

1. Import one real deck per direction into the free Anki app on a Mac.
2. Try the same decks in MintDeck, the only free app that might meet every requirement.
3. If MintDeck falls short, buy AnkiMobile.

**Reconsider building if** a real deck fails in these apps in a way that re-exporting cannot fix, if daily study shows a need they do not meet, or if the goal becomes a public app with a clear difference.

**If we build,** use native Swift, and design sync before writing the app. Sync is now a requirement, and it affects how progress is stored.

## Deck format

Read from the exporter source (`crates/deck-adapters/src/anki.rs`, `anki/collection.rs` and `anki/render.rs`).

- The `.apkg` is an uncompressed ZIP holding `collection.anki2` (SQLite, schema 11), `media` (a JSON map of number to filename) and numbered MP3 files.
- This is Anki's legacy format. Newer Anki exports use zstd and Protobuf, which the app would not need for these decks.
- Each direction (English → Korean, Korean → English) is a separate package.
- Notes have three fields, `Headword`, `Front` and `Back`, separated by `\x1f`. Each note has one card, with templates `{{Front}}` and `{{Back}}`.
- `Front` and `Back` are HTML with embedded CSS. Audio appears as `[sound:aadc-<sha256>.mp3]`.
- All cards are exported as new, with no review history.
- The note GUID is a hash of the key version, direction and normalized headword. It can link a card to its progress across re-imports. Changing the normalized headword changes the GUID, so that card would start over.

The app therefore needs a ZIP reader, SQLite, a web view, MP3 playback and a scheduler. It does not need Anki's full template engine.

## Probe

A throwaway Swift package used ZIPFoundation 0.9.21, the system SQLite and swift-fsrs 6.0.0.

| Check | Result |
|---|---|
| Import 2,000 cards and match 2,000 sound tags to media, on macOS | Passed; 0.33 s including one scheduled review |
| Schedule one new card with FSRS-6, rated Easy | Due in 8 days |
| Compile the same import and scheduling code for iOS | Passed |

Limits: the deck was synthetic. It used the exporter's schema, but simplified HTML and 8 KB dummy audio files. Nothing ran on an iPhone or simulator, and no UI, HTML rendering or audio playback was tested.

## Options

| | Native Swift | Wrap Anki's Rust engine |
|---|---|---|
| Reads our decks | Yes, tested with a synthetic deck | Expected; not tested |
| Reads any Anki deck | Needs more work | Yes |
| Scheduling | [swift-fsrs](https://github.com/open-spaced-repetition/swift-fsrs) (MIT, FSRS-6) | Anki's own |
| Sync | We must build it; not researched | Self-hosted Anki sync server |
| License | Our choice | AGPL-3.0 |
| Evidence | The probe above | [Amgi](https://github.com/antigluten/amgi), an open-source iOS app |

Native Swift fits because our decks use only a small part of what Anki supports. Wrapping the engine makes sense if arbitrary decks or Anki-compatible sync become requirements.

## Constraints

- **AnkiWeb sync is not available.** The [AnkiWeb terms](https://ankiweb.net/account/terms) allow only approved clients. Amgi [removed AnkiWeb support](https://github.com/antigluten/amgi/pull/127) on 2026-12-13 after clarification from the Anki team. Progress in a native app stays separate from Anki's.
- **AGPL on the App Store is a legal risk, not a settled ban.** Apple [removed GNU Go in 2010](https://lwn.net/Articles/391423) after a GPL complaint. Current App Store terms were not checked. A native app that uses no Anki code avoids the issue.
- **Book content may be copyrighted.** The decks come from scanned vocabulary books. Bundling or sharing them in a public app is a different matter from personal study.

## Proposed first version, if we build

- Import a deck from Files or AirDrop.
- Show due cards and play the front audio automatically when a card opens.
- Rate each card Again, Hard, Good or Easy.
- Save progress on the device.
- Sync decks, audio and progress across devices. The method is not researched yet; iCloud is the likely candidate.

Left out: card editing, statistics, AI features and support for arbitrary Anki decks.

## Open questions

1. Is this for personal use or the App Store?
2. Does a real exported deck import, render and play correctly on an iPhone?
3. For the App Store: what do the current review rules, signing costs and content rights require?
