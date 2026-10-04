---
description: Manual QA in a real browser through Playwright MCP - after a task, for a feature, or exploratory. Runs in its own context.
argument-hint: task: <what was done> | feature: <area> | explore: <charter>
---

Start the `qa-runner` subagent (Agent tool) with exactly this prompt, nothing added:

$ARGUMENTS

Do not read the diff, the app or any file yourself first. The agent does all of it in its own context, which keeps this conversation small. When it returns, reply with its one line, exactly as it gave it. If no `qa-runner` agent is available, reply `QA: BLOCKED - qa-runner agent missing: re-run install.sh` and stop.
