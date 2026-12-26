# P1-M19 execution plan: Grade buttons

Status: Done

Change the style and the layout, then look at both. See the [overview](milestone-19-grade-buttons-overview.md#completion-checklist) for the checklist and the [architecture](milestone-19-grade-buttons-architecture.md) for the parts.

## Order of work

1. **Style.** Give `StudyButton` a plain look and use it for the grades.
2. **Layout.** Put the buttons below the card.
3. **Simulator.** Look at a question and a long answer in light and dark mode and at the largest text size. Scroll the answer to its end. There is no unit test, because only the look changes.
4. **Finish.** Update the affected docs and run `make check`.

## Results

Checked on 2026-12-27.

- **Simulator:** iPhone 18 Pro, with a sample card and a long card from an owner's deck. The question was seen in light mode at the normal text size only. The iPad uses the same views and was not looked at.
- **`make check`:** passed, with 105 app tests. The package tests were up to date. A first run ended early with an incomplete app test log and no failed test. The cause was not found.
- **Accepted:** the owner closed P1-M19 after installing it on the iPhone with `make install`.
