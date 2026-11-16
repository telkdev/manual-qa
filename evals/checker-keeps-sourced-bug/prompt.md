---
description: "The checker on a finished run - keeps the bug its spec decides, removes the one sourced from convention, marks a pass with no PASS line, and returns the verdict."
tags: [checker]
max_turns: 30
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Agent]
---

Start the qa:qa-checker agent with the prompt `check qa-output/latest/` and reply with the line it returns, exactly.
