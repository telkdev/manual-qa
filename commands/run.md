---
description: Manual QA in a real browser - after a task or Jira ticket, for a feature, or exploratory. Three stages, each in its own context.
argument-hint: <ticket or what was done> | feature: <area> | explore: <charter>
---

Read no file yourself. Start each agent (Agent tool) only once the one before has finished and you have its line, even in the background.

1. `qa-planner`, with exactly this prompt:

$ARGUMENTS

2. Unless its line says `explore`: ask with its line (AskUserQuestion: Run / Stop) to review or edit qa-output/latest/test-plan.md; an Expected the user changes takes `Source: user`. Stop: stop. No way to ask: go on.
3. If its line asks the user to sign in, show it. Then `qa-runner`: `run qa-output/latest/test-plan.md`.
4. Then `qa-checker`: `check qa-output/latest/`; reply with its line exactly.

A line that starts with `QA: BLOCKED`: reply with it exactly and stop. An agent missing: reply `QA: BLOCKED - <agent name> agent missing: install the qa plugin` and stop.
