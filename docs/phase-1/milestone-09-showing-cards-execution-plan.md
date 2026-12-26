# P1-M9 execution plan: Showing cards

Status: Done

The order of work for showing cards, and how each step is checked. The goal and the checklist are in the [overview](milestone-09-showing-cards-overview.md), the parts in the [architecture](milestone-09-showing-cards-architecture.md).

## Approach

- **Risky parts first.** The [earlier checks](../software-architecture.md#checked) used `WKWebView` on a Mac. `WebPage` on iOS has not been tried.
- **Tests before code** for the renderer, the media and the import preview.
- **No new library**, and no change to the log or the database.

## Order of work

**1. Try the web view.** Throwaway code in the simulator, not committed, answers these questions. If an answer is no, change the architecture before going on.

| Question | If not |
|---|---|
| Do the content policy, the content rule and the navigation rule work in `WebPage`? | Use `WKWebView`, where they were tested |
| Does a test server on the same machine see requests when the protection is off? iOS may block plain `http` by itself, which would make the test worthless | Allow local addresses in the test build only |
| Does `-webkit-text-size-adjust` enlarge text given in pixels, on iPhone and iPad? | Try the CSS property `zoom` |
| Does a page open at `id=answer` when its address ends in `#answer`? | Try loading the page itself through `deck://` |
| Does replacing a page flash white in dark mode? | Keep the old page visible until the new one is ready |

**2. `CardRenderer`**, in `DomainTests`, one suite per topic:

1. Fields, conditions and special fields.
2. Filters, hints and cloze, with nested and broken input.
3. Sounds, image names and unsupported features.
4. The page: policy first, classes, dark mode, text size and the length limit.

The Anki manual does not say when a field counts as empty, or in which order filters apply. Compare both with Anki's own library, outside this repository, before fixing the expected results.

**3. Media.** `PackageReader` opens a kept file for its media, and `PackageLibrary` offers it. `InfrastructureTests` covers all three versions, a missing name, a missing file and a damaged image.

**4. Import preview.** `ImportDeck` collects the features, `ImportPreview` counts them and `Words` writes the lines. Measure the time to read the 4 decks before and after.

**5. The early `StudySession`**, in `ApplicationTests`: deck order, the end of the deck, and a deck whose file is missing.

**6. The sample deck.** `assets/sample-decks/card-features.apkg`, with a `README.md` that lists its cards and how to make it again. It is made like the [test decks](../../Packages/DeckSmashKit/Tests/InfrastructureTests/Decks/README.md): made-up content, with Anki's library, outside this repository, without keeping the script. `project.yml` adds it to the app's tests.

- **Supported:** each kind of field, condition and filter, cloze, a hint, a wide image, a long answer, `id=answer`, a web link, and styling with and without `nightMode`.
- **Unsupported:** one card for each [feature](../ux/messages.md#unsupported-features), and one with missing media.
- **Harmful:** a script, a redirect, a frame, a form, a connection hint, and a remote image, style sheet and font. They only point to `example.com`.

**7. `CardPage`**, in `AppTests`. The harmful cards are pointed at the test server, which must see nothing. A second run without the protection must see requests. Also test links, `play:` and another package's `deck://` address.

**8. The Study screen.** `StudyModel` with its tests, then `StudyView`, the card warning and opening a deck from Home. The deck rows become buttons.

**9. Check and finish.**

1. Go through the sample deck and the 4 decks in the simulator, in light mode, dark mode and the largest text size.
2. `make install`, then the owner checks the 4 decks on the iPhone. The sample deck [waits until P1-M17](milestone-09-showing-cards-overview.md#out-of-scope).
3. Update the docs: [folders](../software-architecture.md#folders) and `CardRenderer` in the software architecture, [what to check](../ux-design.md#to-check-once-coding-starts) in the UX design, and the [README](../../README.md), which says that the app cannot show cards yet.
4. `make check`.

## Easy to get wrong

- **Text from a field is not a template.** `{{…}}` inside a note must never be filled in.
- **`{{FrontSide}}` is the finished question**, not its template filled in again for the answer. For cloze, the word would otherwise already be revealed.
- **Media names** can hold Korean, spaces, `%` and `#`. A name can be percent-encoded in the HTML and plain in the media list, and Korean can be written in two Unicode forms.
- **A quick Show Answer.** A page that finishes loading late must not replace a newer one, and `deck://` must already answer for the new card.
- **CSS from a deck can contain `</style>`** and then add any HTML. This is harmless only because the policy comes first and the other protections do not depend on the page.
- **The last line** needs room below it, as tall as the button and its margin.
- **Rendering and reading media never run on the main actor.**
