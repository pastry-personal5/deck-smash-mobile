# P1-M6 overview: Reading deck files

Status: Done

Given a deck file, the package returns its decks, notes, cards and media, or one clear reason for refusing it. Nothing is visible in the app yet. The work is described in the [execution plan](milestone-06-reading-deck-files-execution-plan.md).

## Goal

A tested reader that import (P1-M8), the database (P1-M7) and showing cards (P1-M9) can build on, and that a [harmful file](../software-architecture.md#untrusted-decks) cannot crash or fill the phone with.

## Decided by the owner

Decided on 2026-12-26.

| Topic | Decision |
|---|---|
| Size limits | 50 MB for the database, 10 MB for one media file, 5 MB for the media list, 10 MB for each JSON text of a legacy database (note types, decks and deck options) and 20,000 files in the ZIP. Some large shared decks, or decks with video, are refused. The owner's largest file is about 15 MB with 673 files |
| Test decks | Only the generated files and a [note on how they were made](../../Packages/DeckSmashKit/Tests/InfrastructureTests/Decks/README.md) are committed. Anki's library is AGPL, so no script that uses it is |
| Broken cards | One broken card, such as a card without its note, refuses the whole file as damaged |
| Storage | This milestone only reads. Keeping files permanently comes in P1-M7 |

## In scope

- `.apkg` and `.colpkg` in all [three versions](../research/anki-formats.md#the-three-versions).
- Note types, fields, templates, CSS, autoplay for each deck, and whether the file holds progress from Anki.
- Reading one media file by name.

## Out of scope

- Keeping files, the log and the database (P1-M7).
- The import preview, the question about renamed decks and `ImportDeck` (P1-M8).
- Finding unsupported card features (P1-M9) and sibling keys (P1-M10).

## Completion checklist

- [x] Every test deck gives the expected decks, notes, cards and media, and the same content in every version. `PackageReaderTests` checks all 12.
- [x] Every harmful file is refused with the right reason or safely ignored, and no temporary file remains. `HarmfulPackageTests` checks this. In tests that were not kept, about 30,000 randomly corrupted files caused no crash, and a full disk was reported as not enough space. A code review then found crafted files that crashed the reader or took gigabytes of memory; those are fixed.
- [x] All 20 of the owner's decks read correctly: 1,704 cards and 4,481 different clips, with none missing. Reading them all, with every clip, took 6.7 seconds on a Mac in a debug build.
- [x] The app builds for a real iPhone with the three libraries. It was not installed, because nothing in it is visible yet.
- [x] `make check` passes.
