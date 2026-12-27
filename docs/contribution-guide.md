# Contribution guide

Status: Active

How to set up Deck Smash on a Mac, check a change and write a commit message.

## Setup

1. Install Xcode 27.3 or newer, with an iOS 27.0 simulator.
2. Install XcodeGen and SwiftLint, for example with `brew install xcodegen swiftlint`.
3. Turn on the commit message check: `git config core.hooksPath .githooks`.

Run `make` to list every command.

## Install on a device

Connect the iPhone or iPad to the Mac, unlock it, and trust the Mac when prompted. Enable Developer Mode in Settings under Privacy & Security and sign in to Xcode under Settings → Accounts.

- iPhone: `make install` or `make install-iphone`
- iPad: `make install-ipad`

If several devices of one family are paired, pass the name or identifier, for example `make install-ipad DEVICE='My iPad'`. The command installs over the existing app and launches it.

## Claude Code and Codex

Start either assistant at the repository root. [AGENTS.md](../AGENTS.md#working-across-sessions) holds the shared workflow. [CLAUDE.md](../CLAUDE.md) imports it. Keep personal settings and local permissions out of the shared instructions.

When switching assistants, let the current session finish its commands and stop it. Start the next assistant in the same checkout on the same branch. Pending edits, generated projects and test results stay in place. Record unfinished steps and verification results in the active milestone checklist so the next assistant can resume without the earlier chat.

## Checks

Run `make check` before finishing a change. Nothing runs it for you. Which tests to run while working is in [AGENTS.md](../AGENTS.md#run-only-the-tests-that-are-needed).

If Xcode cannot start tests on the default simulator, select an installed device for that run, for example `make check SIMULATOR='iPhone 17'`. Record the simulator used in the handoff. The override runs both test groups even when cached results exist.

## Commit messages

Use [Conventional Commits](https://www.conventionalcommits.org): `<type>[(scope)]: <imperative summary>`.

- Keep the title in lowercase, at most 50 characters, with no period.
- Follow it with a blank line and a short body that explains why. The commit message check rejects a message without one. Lines such as `Co-Authored-By:` do not count.
- Keep each commit to one topic.

```text
feat(parser): add support for nested lists

Nested list items were flattened into a single level. Keep the nesting
so the parsed document matches the source.
```
