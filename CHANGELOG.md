# Changelog

Keep a Changelog format; semver applies to the two commands' behaviour and
reply lines.

## [Unreleased]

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
- `/qa` stops with one BLOCKED line naming the fix when no `browser_*`
  tools are available.

The commands were extracted from the `lite/` directory of `telkdev/mq`,
where they were measured on 2026-10-03 against the five-agent pipeline
they replace. The figures are in README.md.
