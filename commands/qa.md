---
description: Manual QA in a real browser (Playwright MCP or Claude in Chrome) - after a task, for a feature, or exploratory. Two stages, each in its own context.
argument-hint: task: <what was done> | feature: <area> | explore: <charter>
---

Do not read the diff, the app or any file yourself. The two agents do all of it in their own contexts, which keeps this conversation small. Run each in the foreground (`run_in_background: false`) and wait for its line.

1. Start the `qa-runner` subagent (Agent tool) with exactly this prompt, nothing added:

$ARGUMENTS

2. Its line starts with `QA: BLOCKED`: reply with that line exactly and stop. Otherwise start the `qa-checker` subagent with the prompt `check qa-output/latest/` and reply with its one line, exactly as it gave it.

An agent is not available: reply `QA: BLOCKED - <agent name> agent missing: re-run install.sh` and stop.
