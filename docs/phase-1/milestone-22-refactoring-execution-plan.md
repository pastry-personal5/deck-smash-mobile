# P1-M22 execution plan: Refactoring

Status: Done

Review duplicate code in the app, make focused changes, and verify them through the existing import, sync wording and Study checks.

## Review

| Candidate | Decision |
|---|---|
| Import and Import Again configure the same package picker independently | Share their configuration and completion handling |
| Today and Sync duplicate the highest-priority activity wording | Share the activity text and preserve each screen's other lines |
| Study startup nests closures with implicit and explicit captures of the model | Give startup a named method and keep weak page callbacks |
| AppModel and RootView have several responsibilities | Leave decomposition for a milestone with its own navigation scope |
| Settings models have similar callbacks but different loading and save timing | Keep separate save logic |

## Order of work

1. Consolidate the deck package picker and shared sync wording.
2. Simplify Study startup.
3. Run the affected suites and `make check`. Record results here.

## Verification

- On the iPhone 17e simulator, **Import → Choose Files** opened the picker and showed the sample package as already imported. After moving its saved copy aside, **Manage Decks → Import Again** opened the picker, showed the missing-file restoration preview, and restored the original bytes.
- The focused app suites passed 58 tests, including a new check that concurrent and later Study starts reuse the same page.
- `make check` passed format, lint, 263 package tests, and 120 app tests with the iPhone 17 simulator.
