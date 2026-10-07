---
description: Full QA in a real browser - plans the checks, runs them, re-checks every finding. Type what you changed, a ticket, feature: <area> or explore: <idea>; nothing tests your uncommitted changes.
argument-hint: what you changed | feature: <area> | explore: <idea> | (empty: uncommitted changes)
---

Read no file yourself. Start each agent (Agent tool; as a plugin, `qa:qa-planner` etc.) only once the one before has finished and you have its line, even in the background.

0. If the prompt in 1 is empty, ask once (AskUserQuestion, "What should QA test?") and use the answer as that prompt: `My uncommitted changes` - empty; `Explore the main flows` - `explore: the main user flows`; Other - the user's text (a change, a ticket, `feature: <area>`, `explore: <idea>`). No way to ask: empty.
1. `qa-planner`, with exactly this prompt:

$ARGUMENTS

2. Unless its line says `explore`: ask with its line (AskUserQuestion: Run / Stop) to review or edit qa-output/latest/test-plan.md; an Expected the user changes takes `Source: user`. Stop: stop. No way to ask: go on.
3. If its line asks the user to sign in, show it. Then `qa-runner`: `run qa-output/latest/test-plan.md`.
4. Then `qa-checker`: `check qa-output/latest/`; reply with its line exactly.

A line that starts with `QA: BLOCKED`: reply with it exactly and stop. An agent missing: reply `QA: BLOCKED - <agent name> agent missing: install the qa plugin` and stop.
