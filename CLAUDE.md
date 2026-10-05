# manual-qa - repo instructions

Two Claude Code slash commands, `commands/qa.md` and
`commands/qa-init.md`, one subagent, `agents/qa-runner.md`, plus
`install.sh` and `CONTEXT.md.example`. Plain
markdown and POSIX sh. No build, no dependencies, no tests to compile.

It replaces a five-agent pipeline of 13 commands and ~742KB of prompts and
scripts. That pipeline grew by adding a rule for every failure it saw, and
it never once measured whether the rules helped. On its own fixture, this
~10KB version found as much or more for 10-25% of the cost. Do not rebuild
the pipeline here.

## Rules

- **Small is the feature.** `agents/qa-runner.md` stays under 9KB,
  `commands/qa.md` under 1KB and `qa-init.md` under 3KB. A new check, rule, mode or file is added only
  when a run (real, or in the lab below) shows a miss or a false alarm it
  would have prevented. Write that run in the CHANGELOG entry.
- **One agent, for isolation only.** `/qa` starts `qa-runner` so that the
  browser work never re-reads, or fills, the user's conversation; the
  command itself does nothing else. Do not split the agent into planner,
  tester and reporter - that is the pipeline this replaced.
- **Safe by default.** On a non-local Base URL nothing destructive or
  outward-facing happens unless `Remote writes:` lists it. This is the one
  rule that is not waiting for a miss to justify it.
- **It reports, never repairs.** The commands never edit app code, install,
  or commit. They write only under `qa-output/` (plus `context/CONTEXT.md`
  and `.gitignore` for init).
- **No false alarms over recall.** Every `[!]` needs a sourced expectation,
  a second reproduction and an environment check. Do not weaken that gate
  to find more.
- **Two browsers, chosen once.** `/qa-init` asks and writes `Browser:` in
  CONTEXT.md. `playwright` (the default, and the measured one) uses the
  `browser_*` tools of `@playwright/mcp@0.0.79`; changing the pin needs one
  lab run on the new version. `chrome` uses Claude in Chrome
  (`mcp__claude-in-chrome__*`): the user's real profile, so it never types a
  password and works in one tab it creates. Do not add a third.
- **Credentials by name only.** Never write a credential value anywhere.
- **Paths and style.** Every path in a reply or output starts with
  `qa-output/`. Markdown only, no emojis. Never `$1`, `$2`... in a command
  file - Claude Code substitutes them; use `$ARGUMENTS`.
- **Every change gets a line under `## [Unreleased]` in CHANGELOG.md.**

## How to test a change

1. `sh -n install.sh`, then install into a scratch project and read what it
   printed.
2. Run the command you changed on a real app: `/qa task: ...` after a
   real change, then read `qa-output/latest/`. Check `/cost` too: the
   main conversation should grow by a few hundred tokens, not by the run.
3. Measure before you merge anything that changes behaviour. The lab is the
   private `telkdev/mq` repository: a fixture app with seeded defects, a
   blind held-out scenario, and `scripts/bench.sh`. From an mq checkout:
   ```
   BENCH_LITE_DIR=/path/to/manual-qa/commands sh scripts/bench.sh drive e3-lite-heldout-bulk 3
   BENCH_LITE_DIR=/path/to/manual-qa/commands sh scripts/bench.sh drive e0-lite-heldout-bulk 2
   sh scripts/bench.sh report
   ```
   Adjudicate every finding by hand: the regex signatures misattribute both
   ways.
