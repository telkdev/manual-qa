---
description: Manual QA in a real browser - after a task or Jira ticket, for a feature, or exploratory. Three stages, each in its own context.
argument-hint: <ticket or what was done> | feature: <area> | explore: <charter>
---

Do not read the diff, the app or any file yourself. The agents do all of it in their own contexts. Run each in the foreground (`run_in_background: false`) and wait for its line before the next.

1. Start the `qa-planner` subagent (Agent tool) with exactly this prompt, nothing added:

$ARGUMENTS

2. If its line asks the user to sign in, show it to the user first. Then start the `qa-runner` subagent with the prompt `run qa-output/latest/test-plan.md`.
3. Then the `qa-checker` subagent with the prompt `check qa-output/latest/`, and reply with its one line, exactly as it gave it.

A line that starts with `QA: BLOCKED`: reply with that line exactly and stop. An agent is not available: reply `QA: BLOCKED - <agent name> agent missing: re-run install.sh` and stop.
