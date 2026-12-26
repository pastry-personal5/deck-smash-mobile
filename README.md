# Deck Smash

An app for iPhone and iPad that imports Anki decks, studies them offline and syncs through iCloud Drive.

**In development.** So far the app imports decks and studies them, with sound, grades and a daily schedule. Decks and progress sync through a folder in iCloud Drive that you pick in Settings. On iPad, the deck list stays beside the card. Decks can be deleted on all devices at once, and Settings holds the daily limit, appearance and how other apps’ audio behaves during study. Problems lists what in your decks cannot be shown or played, and warns two days before the weekly install stops opening. `make install` renews it. With your permission, a daily reminder says when cards are ready, and a notification warns before the install ends. On an answer, Ask AI opens ChatGPT with a prompt about the word or selected text. Safari may send the prompt immediately when you choose a template. Settings lets you choose which field holds the word for each kind of note. The [roadmap](docs/roadmap.md) shows what comes next.

## Contributing

Start with [AGENTS.md](AGENTS.md) and the [contribution guide](docs/contribution-guide.md).

## License

Apache-2.0. See [LICENSE](LICENSE).
