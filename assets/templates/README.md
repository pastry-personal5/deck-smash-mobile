# Prompt templates

Status: Active

The templates of [Ask AI](../../docs/phase-1/milestone-15-ask-ai-overview.md), as plain text files. Deck Smash reads these files from its app bundle.

- **One folder for each AI app.** So far only `chatgpt`. A new folder also needs its link in the app's code.
- **One `.txt` file for each template.** The file name is the name in the Ask AI menu, and the content is the prompt.
- **Two slots:** `{word}` is the card's word. `{selection}` is the text selected on the card, or the word if nothing is selected. Each template needs at least one.
- **To change, add or remove a template,** edit the files, run `make check` and install the app again with `make install`.
