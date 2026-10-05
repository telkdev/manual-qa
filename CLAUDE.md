# manual-qa - repo instructions

Two Claude Code slash commands, `commands/qa.md` and
`commands/qa-init.md`, two subagents, `agents/qa-runner.md` and
`agents/qa-checker.md`, plus `install.sh` and `CONTEXT.md.example`. Plain
markdown and POSIX sh. No build, no dependencies, no tests to compile.

It replaces a five-agent pipeline of 13 commands and ~742KB of prompts and
scripts. That pipeline grew by adding a rule for every failure it saw, and
it never once measured whether the rules helped. On its own fixture, the
~10KB first version matched or beat it on change-driven runs for 4.5-19% of
the cost, and trailed its latest version on the feature audit (11/15 vs
15/15), where a plain Claude session also scored 11/15. The two-stage
version exists to beat that plain session; it is not measured yet. Do not
rebuild the old pipeline here.

## Rules

- **Small is the feature.** `agents/qa-runner.md` stays under 19KB,
  `agents/qa-checker.md` under 4.5KB, `commands/qa.md` under 1KB and
  `qa-init.md` under 4KB (1KB = 1,000 bytes; check with `wc -c`). No
  scripts, no state kept between runs beyond `qa-output/previous/`, no
  further commands. A new check, rule, mode or file is added only
  when a run (real, or in the lab below) shows a miss or a false alarm it
  would have prevented. Write that run in the CHANGELOG entry.
- **Two stages, no more.** `/qa` starts `qa-runner` (plan, browser, gate,
  findings), then `qa-checker` (a fresh reader with no browser that
  re-checks every finding and pass against its source and writes the
  verdict). Each runs in its own context so the browser work never re-reads
  or fills the user's conversation; the command does nothing else. The
  checker exists because an independent second reader is what a plain
  Claude session lacks. Do not add a planner, a lead, a reporter or a
  browser to the checker - that is the pipeline this replaced.
- **Safe by default.** On a non-local Base URL nothing destructive or
  outward-facing happens unless `Remote writes:` lists it. On any host, no
  payment, message to a real address or write to another site happens
  unless it is listed, and a write that happened is never repeated. Safety
  and honest verdicts (never PASS when nothing was verified) are the rules
  that do not wait for a miss to justify them.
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
  (`mcp__claude-in-chrome__*`): the user's real profile, so it stays on the
  Base URL's origin, works in one tab it creates and closes, never types a
  password, signs out or touches cookies or storage, and uses only the
  tools `## Chrome` in qa-runner lists. The lab cannot drive Chrome
  (`claude -p` has no signed-in Chrome): test it by hand, see below. Do not
  add a third browser.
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
   ways. The bench stages every file in `agents/`, so both stages run.
4. Chrome, by hand: copy mq's `demo/` to a scratch directory, install there,
   set `Browser: chrome`, sign in to the demo in a testing Chrome profile,
   run `/qa task: ...` interactively, adjudicate, read `/cost`. Write the
   result as the CHANGELOG entry's Run: line.
