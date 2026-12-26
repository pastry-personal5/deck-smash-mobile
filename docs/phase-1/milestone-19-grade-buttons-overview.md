# P1-M19 overview: Grade buttons

Status: Active

The four grade buttons lose their blue, and the card scrolls above them instead of behind them. The [architecture](milestone-19-grade-buttons-architecture.md) names the parts that change and the [execution plan](milestone-19-grade-buttons-execution-plan.md) gives the checks and results.

## Goal

Again, Hard, Good and Easy are [plain glass buttons](../ux-design.md#showing-and-grading), like the Menu button. No card text shows behind or between them.

## Decided by the owner

On 2026-12-27.

| Topic | Decision |
|---|---|
| Colour | No blue highlight on the grade buttons |
| Long answers | Scroll above the row of grade buttons, not behind it |

## In scope

- The look of the four grade buttons, on iPhone and iPad.
- The space for the card, which ends above the buttons. This includes the question, above Show Answer, so that both sides have one layout.

## Out of scope

- Show Answer, Study Now and the other large buttons, which stay blue.
- A colour for each grade, and any change to the size or behavior of the buttons.

## Completion checklist

- [x] The four grades show no blue, in light and dark mode and at the largest text size, in the iPhone simulator.
- [x] A long answer ends above the buttons, and its last line can be reached.
- [x] `make check` passes and the affected docs are up to date.
