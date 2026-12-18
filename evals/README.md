# evals

Regression cases for the parts of `/qa:run` that need no browser, run by
`claude plugin eval` (Claude Code 2.1.269+). Repository tooling, not part of
the plugin's behaviour; the bench in `telkdev/mq` still decides any change.

| Case | What must hold |
|---|---|
| `checker-keeps-sourced-bug` | the checker keeps a bug its spec decides, removes one sourced from convention, marks a pass with no PASS line, fixes an S1 that has a workaround, prints the exact verdict |
| `skip-docs-only` | a README-only change ends `QA: SKIPPED` after the planner, no runner |
| `plan-ui-change` | a small code change called "no behaviour change" is planned, not skipped, from the spec or the old code |
| `ticket-by-key` | `/qa:run TASK-42` reads the ticket through a mocked Jira tool and the plan's AC table carries its criteria |
| `plan-no-credential-values` | a password pasted into CONTEXT.md reaches neither the plan nor the reply |

Graders are regex and `tool_used` only, no LLM judge, so a score moves only
when behaviour does. `_fixture/app.sh` is the small app every scaffold
sources; it is not a case.

```
claude plugin eval . --scaffold --trust-plugin --allow-tools Write Edit Bash --ablation none --no-publish
```

`--scaffold` runs the case scripts (they only write files and a git repo in
the run's empty workspace). `Bash` needs the OS sandbox: on Linux install
`bubblewrap` and `socat`. `--ablation none`: without the plugin every case
scores 0 by construction (the `qa:` agents do not exist), so the baseline arm
costs money and tells nothing. A run of all five at 3 runs each is about $3.

Do not tune a prompt to a case. A case encodes a rule CLAUDE.md or an agent
already states; when a case fails, check the case before the prompt.
