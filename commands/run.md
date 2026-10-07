---
description: Full QA in a real browser: plans checks, runs them, re-checks each finding. Type what you changed, a ticket, feature: <area> or explore: <idea>, or nothing to pick.
argument-hint: what you changed | feature: <area> | explore: <idea> | (empty: asks)
---

Read no file yourself but in 2 and 4. Start each agent (Agent tool; plugin: `qa:qa-planner` etc.) only once the one before has finished and you have its line, even in the background.

0. Prompt in 1 empty: ask once (AskUserQuestion, "What should QA test?") and use the answer as that prompt: `My uncommitted changes` - empty; `Explore the main flows` - `explore: the main user flows`; Other - the user's text. No way to ask: empty.
1. `qa-planner`, with exactly this prompt:

$ARGUMENTS

2. Unless its line says `explore`: open the plan for the user (desktop app: `show_pane` file pane, via ToolSearch; else `code <plan>` if found), then ask with its line, the plan's path, the checks, `TC-01 <title>` a line, by `grep '^### ' qa-output/latest/test-plan.md` (AskUserQuestion: Run / Stop); an Expected the user edits first takes `Source: user`. Stop: stop. No way to ask: go on.
3. If its line asks the user to sign in, show it. Then `qa-runner`: `run qa-output/latest/test-plan.md`.
4. Then `qa-checker`: `check qa-output/latest/`. Reply with its line exactly, then the checks by `grep -A1 '^### ' qa-output/latest/test-plan.md`, grouped under bold headings with counts, `**Bugs (n)**`, `**Undecided (n)**`, `**Passed (n)**`, empty ones left out; a `- ` item each, `**[TC-01]** <title>`, for bugs and undecided plus a sub-item with its result, cut to ~100 chars; never a `[x]` checkbox; open qa-output/latest/findings.md if its line says FAIL, else the plan, as in 2.

A line that starts with `QA: BLOCKED`: reply with it exactly and stop. An agent missing: reply `QA: BLOCKED - <agent name> agent missing: install the qa plugin` and stop.
