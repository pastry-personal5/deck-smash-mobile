# Cards, audio and scheduling

Status: Done

What the app must do to show a card, play its audio and choose the next review date. Researched 2026-12-25.

## Conclusion

- Show cards in a web view, using a small template engine of our own.
- Play audio with the iPhone's own player, not the web view.
- Schedule with `swift-fsrs` 6.0.0, but give it local days instead of UTC days.

## Showing cards

Each note type has a front template, a back template and CSS. The app fills in the fields and shows the HTML.

What [Anki's templates](https://docs.ankiweb.net/manual/templates/fields.md) can contain:

| Feature | Syntax | Notes |
|---|---|---|
| Field | `{{Front}}` | Names are case sensitive |
| Front side on the back | `{{FrontSide}}` | Its audio does not autoplay again |
| Conditions | `{{#Field}}…{{/Field}}`, `{{^Field}}…{{/Field}}` | |
| Special fields | `{{Tags}}`, `{{Deck}}`, `{{Card}}` and others | |
| Filters | `text:`, `hint:`, `furigana:`, `kana:`, `kanji:` | Can be combined |
| Cloze | `{{cloze:Text}}` with `{{c1::answer::hint}}` | Can be nested; one deletion can have several numbers |
| Typed answer | `{{type:Field}}` | Needs an input box and a comparison |
| Spoken text | `{{tts en_US:Field}}` | iOS has built-in voices |
| Maths | `\( … \)`, `\[ … \]` | Needs MathJax, a JavaScript library |
| LaTeX | `[latex]…[/latex]` | Shows an image Anki made earlier, `latex-<hash>.png` or `.svg` |
| Image occlusion | Cloze text starting with `image-occlusion:` | Needs our own drawing code |
| Old syntax | `{{=<% %>=}}` | Rare |

ai-anki-deck-creator decks use only `{{Front}}`, `{{Back}}`, CSS and `[sound:…]`.

**Web view:** SwiftUI's own [`WebPage`](https://developer.apple.com/documentation/webkit/webpage) works on iOS 26 and later, and our minimum is iOS 27. It can load images from inside the app through a custom address such as `deck://`.

## Support levels

The owner chose level 1 for the first version. The later levels are a proposal.

1. **First version:** all package versions, fields, conditions, `text:`, `hint:`, cloze, images, CSS and `[sound:…]`.
2. **Next:** typed answers, spoken text, furigana, MathJax, ready-made LaTeX images, image occlusion.
3. **Not planned:** scripts that depend on Anki add-ons, filtered decks, custom scheduling scripts, creating LaTeX images.

For anything unsupported, show the card as well as possible and say what is missing.

## Audio

- Find `[sound:file]` tags in the finished card, remove them from the HTML, and play the files in order. This avoids the web view's autoplay limits.
- When the answer appears, do not replay sounds that came from `{{FrontSide}}`.
- Respect the deck's autoplay setting, and always offer a replay button.
- The [`playback`](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/playback) audio category plays even with the silent switch on. By default it stops other apps' audio.

| Format | Opened by Apple's player |
|---|---|
| MP3, M4A, WAV, FLAC, 3GP | Yes |
| Opus in `.opus` | Opened, but did not get ready to play |
| Opus in `.webm` | No |
| Ogg Vorbis | Not tested |

Tested on macOS 27, not on an iPhone. ai-anki-deck-creator uses MP3.

## Scheduling

**Version:** use FSRS-6. Anki 26.11 uses it too, through `fsrs` 6.6.2. [FSRS-7 was released](https://github.com/open-spaced-repetition/fsrs-rs/releases/tag/v7.0.0) on 2026-11-10, but Anki and [`swift-fsrs`](https://github.com/open-spaced-repetition/swift-fsrs) do not support it yet.

**The day problem.** FSRS treats two reviews on the same day differently from reviews on separate days. `swift-fsrs` changes day at midnight UTC, which is 09:00 in Korea. Anki changes day at 04:00 local time.

We ran the same reviews through both. The gap is in memory stability, which sets the next interval:

| Study times in Korea | Largest gap | After the fix |
|---|---|---|
| Around noon every day | 0% | 0% |
| 10:00, then 08:00 the next day | 68% | 0% |
| 08:00, then 10:00 the same day | 217% | 0% |
| 23:30, then 00:30 | 0% | 0% |

**The fix:** before calling the library, add the local UTC offset and subtract 4 hours. Reverse it on the due date. When local time goes back, as on a flight west, use the previous review's time instead. Without that, `swift-fsrs` counted −1 days and stability came out 7% too low. Daylight saving time was not tested.

**What `swift-fsrs` does not do:**

- Build the daily queue: new-card and review limits, card order, hiding sibling cards until tomorrow. We write this.
- Tune its settings to the user. Default settings work, and a deck exported with its presets can carry its own.
- Convert SM-2 progress.

## Safety

Decks are web pages written by strangers, and many contain scripts. Proposed rules:

- Block network access from cards, and open links in Safari only when tapped.
- Keep no cookies or stored data, and give scripts no access to the app.
- Accept only plain media file names, and limit unpacked size so a harmful file cannot fill the phone.
- Never run code from a deck outside the web view.

App Review [rule 2.5.2](https://developer.apple.com/app-store/review/guidelines/#software-requirements) bars downloaded code that changes an app's features. Scripts inside cards are common in Anki apps, but we found no Apple statement about them.
