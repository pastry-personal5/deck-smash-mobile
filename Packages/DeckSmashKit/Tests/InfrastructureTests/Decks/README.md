# Test decks

Status: Active

Twelve small Anki packages for the package reader tests. They hold made-up words, never the owner's decks. Made on 2026-12-26 with Anki 26.11's own Python library, outside this repository: that library is AGPL, so no script that uses it is kept here.

## Files

`<version>[-progress].<apkg|colpkg>`, where the version is `legacy1`, `legacy2` or `latest`.

## How to make them again

1. Create a collection with a note type `Word`: fields `Headword`, `Meaning`, `Audio`; templates `Forward` (`{{Headword}}`, then `{{Meaning}}{{Audio}}`) and `Backward` (`{{Meaning}}`, then `{{Headword}}{{Audio}}`); CSS `.card { color: teal; }`.
2. Add the notes `guid-apple`, `guid-pear` and `guid-fig` to `Sample::Words`, and the cloze note `guid-cloze` to `Sample::Cloze`. Apple uses `사과 소리.mp3` (the bytes `clip:apple`) and `pic.png` (one pixel). Pear uses `missing.mp3`, which does not exist.
3. Give `Sample::Cloze` its own deck options with autoplay off.
4. For the `-progress` files, also grade the first apple card Easy and move the fig cards into a filtered deck, `Cram`.
5. Export each collection as `.apkg` and `.colpkg`, with "Support older Anki versions" off (`latest`) and on (`legacy2`). Include scheduling only in the `-progress` files.
6. Anki no longer writes `legacy1`. Repack each `legacy2` file without `meta` and the decoy `collection.anki2`, and rename `collection.anki21` to `collection.anki2`.
