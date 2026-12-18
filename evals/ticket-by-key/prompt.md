---
description: "A bare Jira key with no criteria - /qa:run reads the ticket through the Jira tool and the planner plans from its criteria."
tags: [command, ticket]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Agent, Skill]
---

/qa:run TASK-42
