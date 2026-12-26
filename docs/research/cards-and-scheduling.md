# Cards, audio and scheduling

Status: Done

What the app must do to show a card, play its audio and choose the next review date. Researched 2026-12-25.

## Conclusion

- Show cards in a web view, using a small template engine of our own.
- Play audio with the iPhone's own player, not the web view.
- Schedule with `swift-fsrs` 6.0.0, its latest version, and FSRS-6. Give it local days instead of UTC days.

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
- Respect the deck's autoplay setting, and always offer a way to replay. The [UX design](../ux-design.md#sound) uses the play buttons inside the card.
- The [`playback`](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/playback) audio category plays even with the silent switch on. By default it stops other apps' audio. The owner chose to offer [four choices](../ux-design.md#sound), which are options of the same category.

| Format | Opened by Apple's player |
|---|---|
| MP3, M4A, WAV, FLAC, 3GP | Yes |
| Opus in `.opus` | Opened, but did not get ready to play |
| Opus in `.webm` | No |
| Ogg Vorbis | Not tested |

Tested on macOS 27. ai-anki-deck-creator uses MP3.

**Tested on the owner's iPhone on 2026-12-26:** two MP3 clips played from memory with `AVAudioPlayer` and the `playback` category. They started by themselves when the app opened, played in order through the speaker, and were heard with silent mode on. The other formats were not tried there.

## Scheduling

**Use [`swift-fsrs`](https://github.com/open-spaced-repetition/swift-fsrs) 6.0.0 with FSRS-6.** This is the library's latest version, released 2026-11-12. We read its source code on 2026-12-25. Points marked "from the code" have not been run.

### Why not FSRS-7

[FSRS-7 was released](https://github.com/open-spaced-repetition/fsrs-rs/releases/tag/v7.0.0) on 2026-11-10. It uses exact times instead of whole days, which would also remove the day problem below. The owner agreed on 2026-12-26 to start with FSRS-6 and move to FSRS-7 later:

- **No established Swift library has it.** `swift-fsrs` does not. [FSRSKit](https://github.com/yasinErdemli/FSRSKit) does, and its default weights match the official release. But it is a single version, 0.1.0, by one author, with no change since 2026-10-11.
- **Anki has not adopted it.** Anki 26.11 and the 26.12 beta use FSRS-6, through `fsrs` 6.6.2. The [change that adds FSRS-7](https://github.com/ankitects/anki/pull/5687) is a draft, and what happens to learning steps is still being discussed there.
- **It would change our design.** FSRS-7 can ask for a card again after some hours. A deck could then have cards again later on a day when it was already done.
- **The gain for us is unclear.** In the [benchmark](https://github.com/open-spaced-repetition/srs-benchmark), FSRS-7 is clearly better for reviews on the same day. For reviews at least a day apart, tuned FSRS-7 has an error of 0.340, tuned FSRS-6 0.346, and FSRS-7 with default weights 0.362. We use default weights, and the benchmark's page gives no figure for FSRS-6 with those.

**Waiting costs little.** The log keeps every review with its exact time, so a later version can recalculate everything with FSRS-7. No review is lost. Due dates would change, and both devices would need the new version. Look again when `swift-fsrs` or Anki supports it.

### Settings

| Setting | Value | Note |
|---|---|---|
| Weights | `FSRSDefaults.defaultWv6` | **Must be passed.** Without them the library uses the older FSRS-5 and ignores the steps below, with no warning |
| Target retention | 90% | Library default |
| Learning steps | 1 and 10 minutes | Library default |
| Relearning step, for a learned card after Again | 10 minutes | Library default |
| Fuzz | Off | Library default |

When a card comes back with these settings. All 20 combinations were run on 2026-12-26, and `SchedulerTests` holds the exact days:

| Card | Again | Hard | Good | Easy |
|---|---|---|---|---|
| New | 1 minute | 6 minutes | 10 minutes | 8 days |
| Learning, first step | 1 minute | 6 minutes | 10 minutes | Days |
| Learning, second step | 1 minute | 6 minutes | Days | Days |
| Learned | 10 minutes | Days | Days | Days |
| Learned, after Again | 10 minutes | 15 minutes | Days | Days |

No short step is longer than 15 minutes. The queue shows cards [up to 20 minutes early](../software-architecture.md#domain), so a deck is never finished while a card in short steps is still waiting.

### Adding the library

Added in P1-M10, as `FSRSScheduler`. These rules still apply:

- **Name the exact version**, because an update can change due dates: `.package(url: "https://github.com/open-spaced-repetition/swift-fsrs", exact: "6.0.0")`. The product is `FSRS`. Only the Infrastructure layer uses it.
- **Replay a card with `next`, one review at a time.** Do not use `reschedule`: it skips a review that fails and only prints the error.
- **Pass every date.** `Card()` takes the current time if none is given.
- **Test fixed reviews against fixed due dates**, so that an update that changes them is noticed.

| Point | Finding |
|---|---|
| License and size | MIT, no further dependencies, about 2,600 lines |
| Needs | iOS 14 or macOS 10.13 |
| Threads | One scheduler can be shared between threads |
| Upkeep | One person prepared version 6.0.0, two years after 5.0.0. If it stops, only our `Scheduler` part changes, and the license lets us keep a copy |
| Reported faults, not fixed yet | Wrong intervals [without short steps](https://github.com/open-spaced-repetition/swift-fsrs/pull/38) and a wrong limit [with several relearning steps](https://github.com/open-spaced-repetition/swift-fsrs/pull/35). Our settings avoid both |

**Other libraries:**

| Library | Why not |
|---|---|
| [4rays/swift-fsrs](https://github.com/4rays/swift-fsrs) | FSRS-5; no change since October 2024 |
| [bootuz/SwiftFSRS](https://github.com/bootuz/SwiftFSRS) | FSRS-6; its author now maintains `swift-fsrs` |
| [bitbemol/swift-fsrs](https://github.com/bitbemol/swift-fsrs) | FSRS-6; no released version |
| [fsrs-rs](https://github.com/open-spaced-repetition/fsrs-rs) | The official library, with FSRS-7 and tuning. Written in Rust, so we would have to build and maintain a bridge to Swift |

### Days

**The day problem.** FSRS treats two reviews on the same day differently from reviews on separate days. `swift-fsrs` changes day at midnight UTC, which is 09:00 in Korea. Anki changes day at 04:00 local time.

We ran the same reviews through both. The gap is in memory stability, which sets the next interval:

| Study times in Korea | Largest gap | After the fix |
|---|---|---|
| Around noon every day | 0% | 0% |
| 10:00, then 08:00 the next day | 68% | 0% |
| 08:00, then 10:00 the same day | 217% | 0% |
| 23:30, then 00:30 | 0% | 0% |

**The fix:** before calling the library, add the local UTC offset and subtract 4 hours. Reverse it on the due date. When local time goes back, as on a flight west, use the previous review's time instead. Without that, `swift-fsrs` counted −1 days and stability came out 7% too low. Daylight saving time makes no difference, because every review has its own offset.

**With FSRS-6 weights,** `next` refuses −1 days with an error, tested on 2026-12-26. The fix is the same.

**Compared with Anki 26.11's own library** on 2026-12-26: stability and difficulty agree in 7 histories of up to 8 reviews, to 0.0001. The only difference is a review at exactly 04:00:00, which Anki counts as the day before.

A [proposed change](https://github.com/open-spaced-repetition/swift-fsrs/pull/37) would let an app set the start of the day. We would still need the fix: it sets one time zone for the whole scheduler, and our log keeps one for each review.

### What `swift-fsrs` does not do

- Build the daily queue: new-card and review limits, card order, hiding sibling cards until tomorrow. We write this.
- Tune its settings to the user. Default settings work, and a deck exported with its presets can carry its own.
- Convert SM-2 progress.

## Scripts in cards

Decks are web pages written by strangers, and many contain scripts. Deck Smash [runs none of them](../software-architecture.md#untrusted-decks).

If that changes: App Review [rule 2.5.2](https://developer.apple.com/app-store/review/guidelines/#software-requirements) bars downloaded code that changes an app's features. Scripts inside cards are common in Anki apps, but we found no Apple statement about them.
