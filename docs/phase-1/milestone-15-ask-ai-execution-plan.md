# P1-M15 execution plan: Ask AI

Status: Done

The order of work for Ask AI, and how each step is checked. The goal and the checklist are in the [overview](milestone-15-ask-ai-overview.md), the parts in the [architecture](milestone-15-ask-ai-architecture.md).

## Order of work

The owner approved proceeding while the [last P1-M14 check](milestone-14-managing-decks-overview.md#completion-checklist) was open. Tests come before code in steps 2 to 5.

1. **A throwaway app,** as in P1-M5. The first item runs in the simulator and then on the owner's iPhone, the others only on the iPhone:
   - Select text by hand on a card in a `WebPage` with scripts off. Read it at three moments: before any tap, after opening a menu in the toolbar, and in the action of a menu item. The result decides [how it is read](milestone-15-ask-ai-architecture.md#the-selected-text).
   - Open the link with `openURL`. It must open ChatGPT, not the browser.
   - Send prompts of about 1,000, 2,000, 4,000 and 8,000 encoded characters to ChatGPT. Korean text takes 9 characters for each syllable.
   - Try the link without ChatGPT installed.
2. **`CardWord` and `PromptTemplate`,** in `DomainTests`, as `CardWordTests` and `PromptTemplateTests`: each step of cleaning, a missing field, a field with only a sound, cloze, a field of 5 MB, `&#x27;` and `&amp;#39;`, both slots, no selection, and a word that contains `{word}`. The tests of the text filter still pass.
3. **The word field,** in `ApplicationTests`: the note types in use, one whose notes were all replaced, two files that use one ID for different fields, two IDs with one name, and a changed field. Add it to the random histories of `TwoDevicesTests`.
4. **`TemplateFiles` and `PromptLink`,** in `AppTests`: every file in the project is valid and listed, a misspelled slot, the exact link, every special character, a prompt just below and just above the limit, and that a hostile word stays inside `q`. `project.yml` gets the folder in this step.
5. **`StudyModel`, `CardPage` and `AskAIModel`,** in `AppTests`: when the button appears, also after the last card, a word field that changes while a card is open, reading the selection from a real page, a card that changes while it is read, copying, and a field that cannot be saved. Opening and copying are passed in, so no test leaves the app or touches the clipboard.
6. **The screens:** the button and its menu, the line after copying, and Ask AI in Settings.
7. **The simulator,** as in the checklist. It has no ChatGPT app, so this also covers the browser. Then change one template, run `make run` again and look for the change: the build must notice a file that changes inside the copied folder.
8. **The owner's iPhone,** after `make install`: every template from one real card, and Explain also with a selection. Improve the prompts with the owner if an answer is not useful.
9. **Finish:** the docs below and `make check`.

## Verification progress

- In M15 Probe on the owner's iPhone, choosing Read Selection from Ask AI returned the highlighted Korean word. The probe returned to its screen after all four link attempts. The owner confirmed the 4,000-character draft worked and the 8,000-character draft failed.
- The probe built for the iPhone 18 Pro and iPhone 17 simulators. Simulator screenshots and touch inspection were unavailable during that run, which deferred the selection check and the P1-M14 Files picker check.
- The Release build with the measured limit installed and launched on the owner's iPhone. The owner confirmed that all four templates work from a real card and that Explain also works with selected text.
- Format and lint passed. The combined check reported 256 passing package tests and 97 passing app tests on the iPhone 17 simulator before stalling at Xcode finalization. The test run used `SIMULATOR='iPhone 17'` and added `-parallel-testing-enabled NO` to `XCODEBUILD`.
- An in-place template edit reached the app bundle on the next `make run`. The original template was restored and verified in the rebuilt bundle.
- On 2026-12-27 the iPhone 18 Pro simulator opened Explain in Safari for “civilian”. ChatGPT submitted the prompt before any tap on Send. A temporary template with Korean, both quotes, a line break and `&+=%#` appeared in the conversation with those characters intact. Returning showed the same answer without a sound. With 450 Korean syllables and the word, the copy message appeared and the simulator clipboard matched exactly. Both original files were restored.
- Reviewed the menu and answer in light mode on iPhone 18 Pro and iPad mini (A17 Pro). The word-field rows had excess space and clipped text. After changing the layout, checked Settings in dark mode at the largest text size on both devices and in light mode on both. Reviewed the answer and menu in dark mode at maximum size on both.
- A clean `make check` on iPhone 18 Pro with parallel testing disabled passed 256 package and 97 app tests. After the Settings fix the same check passed again with 97 app tests and the package tests up to date.

## Docs to change

- [AI prompt buttons](../research/ai-prompts.md): the results of step 1.
- [Data and sync](../architecture/data-and-sync.md#log-entries): remove the planned key `promptTemplate`, which was never written.
- [Software architecture](../software-architecture.md): the new parts, and templates that are no longer a setting.
- [UX design](../ux-design.md#settings), [UX terms](../ux-terms.md) and [Messages](../ux/messages.md): the screen, the line after copying, "kind of note" as the app's words for a note type, and that the button no longer waits for a first template.
- The [templates' README](../../assets/templates/README.md): the app reads them now, and `make check` comes before `make install`.
- [Research items](../research/research-items.md#still-open): the open topic about AI apps is settled.
- [Phase 1](phase-1.md), the README, and the [changelog](changelog.md) if the work departs from this plan.

## Easy to get wrong

- **`+` in a link** means a space to some servers. It must be encoded.
- **Line breaks in the prompt text** belong to the template and stay. Only the word loses its own.
- **Two decks can use one note type ID** for different fields. The screen offers the fields of both.
- **`StudyModel.kind` stays `answer`** on the done screen and the deleted screen. The button must not follow it alone.
- **`<br/>` is a tag named `br/`** to `HTMLText`, and `</div>` one named `/div`. Both must become spaces.
- **A second screen below Ask AI** would tell Settings that no screen is open, and the edge swipe would open the side menu instead of going back. The fields are therefore a menu.
- **The menu must not stop taps on the grades** after it closes.
- **Opening ChatGPT counts as leaving the app.** Sound stops, a sync starts, and nothing else changes.
