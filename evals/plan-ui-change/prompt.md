---
description: "The planner on a small code change that alters the list count: it plans checks sourced from the spec, and does not skip."
tags: [planner, skip]
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent]
---

Start the qa:qa-planner agent with the prompt `task: tidy countLabel in the task list, no behaviour change` and reply with the line it returns, exactly.
