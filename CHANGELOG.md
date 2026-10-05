# Changelog

Keep a Changelog format; semver applies to the two commands' behaviour and
reply lines.

## [Unreleased]

### Added

- Browser choice. On its first run `/qa-init` asks for `playwright`
  (default) or `chrome` (Claude in Chrome) and writes `Browser:` under
  `## App` in CONTEXT.md. `qa-runner` uses the chosen browser. With
  `chrome` it works in one new tab of the user's real Chrome and uses the
  session already signed in there. It never types a password, and stops
  with a BLOCKED line on a login page. A native dialog makes that check
  `[~]`.
  Run: none yet. This was requested by the user, not prompted by a miss.
  The `chrome` path is not measured in the lab. Text in both files was
  tightened to stay under their size limits.

## [0.1.0] - 2026-10-04

### Added

- `/qa` with three modes:
  - `task:` plans from the change;
  - `feature:` plans from the spec;
  - `explore:` runs from a charter.

  It works in one session with no subagents, through the Playwright MCP
  server, and writes `qa-output/latest/test-plan.md` and a paste-ready
  `findings.md`.
- `/qa-init` drafts or checks `context/CONTEXT.md` from the repo.
- `install.sh` copies the commands and registers the Playwright MCP server
  in the project's `.mcp.json`, creating it or adding the entry with jq.
  With `--global` it installs into `~/.claude/commands/`.
- `install.sh` detects the older five-agent pipeline, which used the same
  names. It replaces that pipeline's `/qa` and `/qa-init` and prints the
  command that removes the rest.
- Run output goes to `qa-output/latest/`, and the previous run moves to
  `qa-output/previous/`.
- `/qa` starts one subagent, `qa-runner`, and only prints its one line.
  The browser work never re-reads or fills the user's conversation, and the
  user's model is not switched mid-conversation.
- Safe by default: on a non-local Base URL `/qa` deletes no data it did not
  create, and never pays, emails, publishes or writes to an external API
  unless `Remote writes:` in CONTEXT.md lists it. Payments and real
  addresses must be listed on any host.
- Diffs over about 600 changed lines: only the files the task names or
  implies are read in full.
- `/qa` with no input on a clean tree stops with one BLOCKED line asking
  what to test.
- Ambiguous sources give no `[!]`. When the source's literal words also
  allow a reading under which the app is right, the check is
  `[~] ambiguous`.
  Run: lab e0-lite-heldout-bulk 003, the first agent-version run. It read
  "a notice says how many tasks the action applied to" as "changed", and
  filed the count including already-done tasks as a bug. That was a false
  alarm per the scenario's key.
- `browser_run_code_unsafe` may batch one check's user actions through
  role/label locators. Neither it nor `browser_evaluate` may call app code
  or the API.
  Run: the agent version started batching on its own, about 8 browser
  calls per run instead of dozens. Same finds, at $0.15-0.25 a run instead
  of $0.29-0.50.
- `/qa` stops with one BLOCKED line naming the fix when no `browser_*`
  tools are available.

The commands were extracted from the `lite/` directory of `telkdev/mq`,
where they were measured on 2026-10-03 against the five-agent pipeline
they replace. The figures are in README.md.
