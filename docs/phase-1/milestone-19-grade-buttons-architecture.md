# P1-M19 architecture: Grade buttons

Status: Active

Only views in the app layer change. See the [overview](milestone-19-grade-buttons-overview.md) for the scope and the [execution plan](milestone-19-grade-buttons-execution-plan.md) for the checks.

## Parts

| Part | Layer | What it does |
|---|---|---|
| `StudyView` | App, `Study/` | Puts the buttons below the card in one stack. They were a safe area inset over it |
| `StudyButton` | App, `Study/` | Blue (`.glassProminent`) unless `isProminent` is false, then plain (`.glass`) |
| `GradeButtons` | App, `Study/` | Asks for the plain look for all four grades |

## Decisions

| Choice | Instead of | Cost |
|---|---|---|
| The same layout for question and answer | Changing only the answer | A long question shows less text at once too |
