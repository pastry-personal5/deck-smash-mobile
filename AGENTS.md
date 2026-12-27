# Rules

## Working across sessions

- Keep shared project instructions here. Codex reads this file directly and Claude Code imports it from `CLAUDE.md`.
- Work one assistant at a time on the current branch. Start with `git status --short --branch`, `git diff --stat`, `git diff --cached --stat` and the active milestone checklist. Preserve staged, unstaged and untracked work from the previous session.
- Leave a handoff in the final response. Name the changes, checks run or skipped, and any open decisions or device checks. Keep milestone progress in the repository so another session can resume without chat history.

## Keep output quiet

- Format, lint, test, build, run and install through `make`, never with the tools directly.
- Use `make install` or `make install-iphone` for the physical iPhone and `make install-ipad` for the physical iPad.
- A step that passes prints at most one line. A step that fails prints only its errors. New `make` targets follow this too.
- If the errors are not enough, search `build/logs/<target>.log`. Never print a whole log.

## Run only the tests that are needed

- While working, run the suites of the code you changed. Name them all in one command, so that they share one build and one run: `make test-kit ONLY='DomainTests ApplicationTests'`.
- Before calling work finished, run `make check`. It skips the package tests or the app tests if none of their files changed since they last passed. "Up to date" means skipped.
- After updating Xcode or a simulator, run `make -B check`, which skips nothing.

## Keep test suites modular

- One `@Suite` per topic. It passes alone, in any order and next to other suites, so it shares no state with them.
- Put a test in `Packages/DeckSmashKit/Tests`, in the target of its layer. Use `AppTests` only for what needs the simulator, which is much slower.
- Add suites to an existing test target. Add a target only for tests slow enough to be worth skipping on their own.

## Work on the active milestone

- Follow the phase and milestone order in the [roadmap](docs/roadmap.md) and the [development process](docs/development-process.md). Read the milestone's plan and the design docs it needs first. A new plan is always [three docs](docs/development-process.md#plan-files): overview, architecture and execution plan.
- Change code, tests and the affected docs together.
- If a command cannot run, say so and leave its checklist item unchecked.
- Give every commit a body that explains why. See [Commit messages](docs/contribution-guide.md#commit-messages).
- Ask before changing dependencies or build tools, deleting user data, or restructuring the repository.

## Follow the layer rules

Imports, protocols, time and library types follow the [rules between layers](docs/software-architecture.md#rules).

## Decided

Ask before changing these, or anything else the [owner decided](docs/research/research-items.md#decided-by-the-owner).

- **Stack:** Swift 6 and SwiftUI for iOS 27. See [Software architecture](docs/software-architecture.md).
- **Screens and behavior:** [UX design](docs/ux-design.md). Names come from [UX terms](docs/ux-terms.md).
- **License:** Apache-2.0 for all project code. A dependency needs a compatible license.

## Undecided

Ask before building on anything listed here. Once one is settled, remove it here and [record the decision](docs/development-process.md#decisions).

Nothing is listed now.

## Documentation

- Name files in lowercase kebab-case. Start each doc with a title, a `Status:` line and a summary of one to three sentences.
- List each new doc in [docs/README.md](docs/README.md).
- Link to a fact instead of copying it.
- Update `README.md` for changes the user sees, and this file for new tools or commands.
- Move docs that are replaced or no longer used to `docs/archive/` with `git mv`, then update their status and the links to them. Archived docs are not maintained.

## Read only what is needed

- Skip `build/`, `DeckSmash.xcodeproj/`, `.build/`, `data/`, `LICENSE` and `docs/archive/`. Search with `git grep` or `rg`.
- Start at [docs/README.md](docs/README.md), then read only the relevant docs or sections.
- Look at `git diff --stat` before a full diff.
