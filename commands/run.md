---
description: QA in a real browser: planned, run and re-checked. Type what you changed, a ticket, feature: <area>, explore: <idea>, or nothing.
argument-hint: what you changed | feature: <area> | explore: <idea> | (empty: asks)
---

Read no file yourself but in 2 and 4. Start each agent (Agent tool; plugin: `qa:qa-planner` etc.) only after the one before returns its line, even in the background.

0. Prompt in 1 empty: ask once (AskUserQuestion, "What should QA test?"); the answer is that prompt: `My uncommitted changes` - empty; `Explore the main flows` - `explore: the main user flows`; Other - the user's text. No way to ask: empty. Prompt starts with a ticket key (not TC-/INC-) or issue URL, no criteria: append its title, text and criteria (read-only: gh, Jira or Linear tool).
1. `qa-planner`, with this prompt as 0 left it:

$ARGUMENTS

2. Unless its line says `explore`: open the plan (desktop app: `show_pane` file pane via ToolSearch, else `code <plan>` if found), then ask with its line, the plan's path, the checks, `TC-01 <title>` a line, by `grep '^### ' qa-output/latest/test-plan.md` (AskUserQuestion: Run / Stop); an Expected the user edits first takes `Source: user`. Stop: stop. No way to ask: go on.
3. If its line asks the user to sign in, show it. Then `qa-runner`: `run qa-output/latest/test-plan.md`.
4. Then `qa-checker`: `check qa-output/latest/`. Reply with its line exactly, the plan's `Since last run:` line if any, then the checks by `grep -A1 '^### ' qa-output/latest/test-plan.md`, under bold headings `**Bugs (n)**`, `**Undecided (n)**`, `**Passed (n)**`, empty ones left out; a `- ` item each, `**[TC-01]** <title>`, for bugs and undecided plus a sub-item with its result, cut to ~100 chars; never a `[x]` checkbox; open qa-output/latest/findings.md if FAIL, else the plan, as in 2.

A `QA: BLOCKED` or `QA: SKIPPED` line: reply with it exactly and stop. An agent missing: reply `QA: BLOCKED - <agent name> agent missing: install the qa plugin` and stop.
