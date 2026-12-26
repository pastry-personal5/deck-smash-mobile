# Development process

Status: Active

Work is organized into numbered phases and milestones. The rules for writing docs are in [AGENTS.md](../AGENTS.md#documentation).

## Phases and milestones

- A **phase** is a product increment with a goal and a condition for being finished. Status: `Planned`, `Active` or `Done`.
- A **milestone** is a small step that can be checked and fits one reviewable change or a short series. Status: `Planned`, `Active`, `Done` or `Dropped`, with a one-line reason if dropped.
- IDs look like `P1-M2`. Milestone numbers restart in each phase. If a number changes, update IDs, file names and links together.
- Only one phase is active. Its milestones are done in order, unless its page says otherwise.

## Definition of done

A milestone is done when:

1. Every item of its completion checklist is checked, with evidence. P1-M4 has no checklist and uses its [condition on the phase page](phase-1/phase-1.md#milestones) instead.
2. `make check` passes, unless the phase page exempts the milestone.
3. The affected docs and the milestone's status are updated in the same change.

A phase is done when every milestone is `Done` or `Dropped` and the phase's own condition is met.

## Plan files

| File | Purpose |
|---|---|
| [`docs/roadmap.md`](roadmap.md) | All phases and their status |
| `docs/phase-N/phase-N.md` | The phase's goal, when it is finished, its milestones and its exemptions. [Phase 1](phase-1/phase-1.md) is the model |
| `docs/phase-N/milestone-NN-<theme>-overview.md` | The milestone's goal, what is in and out of scope, and its completion checklist |
| `docs/phase-N/milestone-NN-<theme>-architecture.md` | The affected modules, the parts and their interfaces, and the technical decisions |
| `docs/phase-N/milestone-NN-<theme>-execution-plan.md` | The approach, the order of work, and how each step is checked |
| `docs/phase-N/changelog.md` | Changes of plan: milestones reordered or dropped, and departures from an execution plan. Newest first |

**From P1-M9 on, every milestone plan is three docs: overview, architecture and execution plan.** Write all three before implementation starts, and link them from the phase page. Earlier milestones stay as they are: P1-M5 to P1-M8 have no architecture doc, and P1-M1 to P1-M4 have no plan docs. Decided by the owner on 2026-12-26.

## Decisions

- **Settle open questions first.** Resolve any related item under [Undecided](../AGENTS.md#undecided) before building on it.
- **Record a decision once**, in the page it belongs to: product and project decisions in [Research items](research/research-items.md#decided-by-the-owner), the rest in the Decisions table of the [architecture](software-architecture.md#decisions) or the [UX design](ux-design.md#decisions).

## Status of other docs

| Status | Meaning |
|---|---|
| `Draft` | Being written, or waiting for the owner's review. Not a decision |
| `Active` | In use, and changes often |
| `Done` | Accepted by the owner. Still kept correct when the code or a decision changes |
| `Archived` | Replaced or no longer used. Kept in `docs/archive/`, not maintained |
