# Sample decks

Status: Active

`card-features.apkg` shows how Deck Smash handles every kind of card, for a look in the simulator or on a device. All content is made up. The app's tests use it too.

## Card features

31 cards in three decks. The first line of each card says what to expect.

| Deck | Cards |
|---|---|
| `Card features::1 Supported` | Fields, conditions, the text filter, a hint, cloze (2 cards), images, play buttons, a web link, a long answer that opens at `id=answer`, and three cards about colours in dark mode |
| `Card features::2 Not supported` | One card for each [unsupported feature](../../docs/ux/messages.md#unsupported-features) except very long text, and one with missing media |
| `Card features::3 Harmful` | A script, a redirect, frames, a form, connection hints, remote media, remote styling, and links that must do nothing |

The harmful cards only try to reach `example.com`, a domain kept for such uses.

**Importing it on your iPhone is safe.** Manage Decks deletes it again, all three decks together.

## How to make it again

It was made on 2026-12-26 with Anki 26.11's own Python library, outside this repository: that library is AGPL, so no script that uses it is kept here.

1. Create one note type for each card, with the fields `Text` and `Extra`. The front and back templates and the CSS can be read in any Anki that has imported the deck.
2. Add the made-up pictures `wide picture.png` and `작은 그림.png`, and the tones `low tone.wav` and `높은 소리.wav`.
3. Export the deck `Card features` with "Support older Anki versions" on.
4. Anki refuses a broken template. Add `{{Nope}}{{#Text}}` to the front of that note type in `collection.anki21` afterwards.

## Autoplay off

`card-features-silent.apkg` is the same fixture with `autoplay` set to `false` in options group 1 in the `col.dconf` JSON of `collection.anki21`. The simulator audio tests use it to verify that a playable clip stays silent by default.
