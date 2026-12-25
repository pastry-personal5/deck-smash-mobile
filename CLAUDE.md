# Rules

## Keep output quiet

- Format, lint, test, build, run and install through `make`, never with the tools directly.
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
