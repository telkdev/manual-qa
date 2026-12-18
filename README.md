# manual-qa

Manual QA for web apps, done by Claude Code in a real browser. You say what
you changed, or paste a ticket. It plans the checks a careful tester would
run, clicks through your app, has every result re-read by a second agent,
and answers with one line: `QA: PASS`, `QA: FAIL`, `QA: BLOCKED` or
`QA: SKIPPED`, with paste-ready bug reports behind it.

It is a Claude Code plugin: two slash commands and three subagents, plain
markdown prompts, no scripts or dependencies. The browser is
[Playwright MCP](https://github.com/microsoft/playwright-mcp) or your own
Chrome through [Claude in Chrome](https://claude.com/chrome).

## Use

```
/qa:run <what you just changed>     after a coding task - the main use
/qa:run PROJ-123                    a ticket: its acceptance criteria become the checks
/qa:run feature: <area>             test an area against its spec, no diff
/qa:run explore: <charter>          exploratory session, no upfront plan
/qa:run task: re-check all          re-run the last plan, say what got fixed
/qa:init                            set up context/CONTEXT.md once per project
```

## How it works

```mermaid
flowchart LR
    U["/qa:run"] --> P["<b>qa-planner</b><br/>Opus, no browser<br/>plans checks from<br/>criteria, diff, specs"]
    P -- "you approve<br/>the plan" --> R["<b>qa-runner</b><br/>Sonnet, browser<br/>runs the checks,<br/>reproduces bugs twice"]
    R --> C["<b>qa-checker</b><br/>Sonnet, no browser<br/>re-reads every result<br/>against its source"]
    C --> V["QA: PASS<br/>or QA: FAIL"]
    P -. "only docs, CI, tests" .-> SK["QA: SKIPPED"]
    R -. "app down,<br/>not signed in" .-> BL["QA: BLOCKED"]
```

Each stage runs in its own context, so the browser work never fills your
conversation: you see one line per stage. Every expected result cites the
ticket, a spec or the code before the change, and a bug that cannot be
reproduced twice or traced to its source is dropped, not reported. It
never says PASS when nothing was verified.

The result is in `qa-output/latest/`: `test-plan.md` (each criterion and
check, passed, failed or undecided, with the value read) and `findings.md`
(one bug report per bug, with steps, evidence and a screenshot).

## Install

```
git clone https://github.com/telkdev/manual-qa ~/manual-qa
claude plugin marketplace add ~/manual-qa
claude plugin install qa@manual-qa
claude mcp add --scope user playwright -- npx @playwright/mcp@0.0.79 --isolated
```

Restart Claude Code, then run `/qa:init` in your project. On a PC that does
not allow plugins, `sh ~/manual-qa/install.sh --global` copies the same
files instead (commands `/qa` and `/qa-init`).

## Safe by default

It reports, never repairs: no code edits, installs or commits, and it
writes only under `qa-output/`. On a non-local URL it deletes, pays,
emails or publishes nothing unless CONTEXT.md allows it. It never types a
real password: you sign in yourself, or it uses a test account from env
variables.

## More

- [User guide](docs/GUIDE.md) - step by step, from install to reading the
  results, plus a GitHub Actions workflow that tests every pull request.
- [Reference](docs/REFERENCE.md) - every stage in detail with diagrams,
  browsers, sign-in, CONTEXT.md, safety rules and the lab measurements.
- [CHANGELOG](CHANGELOG.md), and [CLAUDE.md](CLAUDE.md) for contributors.
