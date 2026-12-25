# Contribution guide

Status: Active

How to set up Deck Smash on a Mac, check a change and write a commit message.

## Setup

1. Install Xcode 27.3 or newer, with an iOS 27.0 simulator.
2. Install XcodeGen and SwiftLint, for example with `brew install xcodegen swiftlint`.
3. Turn on the commit message check: `git config core.hooksPath .githooks`.

Run `make` to list every command.

## Checks

Run `make check` before finishing a change. Nothing runs it for you. Which tests to run while working is in [AGENTS.md](../AGENTS.md#run-only-the-tests-that-are-needed).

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
