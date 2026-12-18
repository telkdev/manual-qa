# manual-qa - repo instructions

A Claude Code plugin named `qa` (`.claude-plugin/plugin.json`; the repo is
also its own local marketplace, `.claude-plugin/marketplace.json`): two
slash commands, `commands/run.md` (`/qa:run`) and `commands/init.md`
(`/qa:init`), three subagents, `agents/qa-planner.md`,
`agents/qa-runner.md` and `agents/qa-checker.md`, plus `install.sh` (copies
them into a project as `/qa` and `/qa-init`, for use without the plugin)
and `CONTEXT.md.example`. Plain markdown, JSON and POSIX sh. No build, no
dependencies, no tests to compile. Playwright is not bundled in the
plugin: a plugin's server gets other tool names than the `mcp__playwright`
qa-runner allows, so it stays a user- or project-scope server.

It replaces a five-agent pipeline of 13 commands and ~742KB of prompts and
scripts. That pipeline grew by adding a rule for every failure it saw, and
it never once measured whether the rules helped. On its own fixture, the
~10KB first version matched or beat it on change-driven runs for 4.5-19% of
the cost, and trailed its latest version on the feature audit (11/15 vs
15/15), where a plain Claude session also scored 11/15. The staged
version exists to beat that plain session: on 2026-10-06 (three runs a
cell) it scored 14/15 on the subtle audit against the plain session's
12/15, a gap too small to call settled. 0.8.0 (2026-10-19, three runs)
scored 15/15 on both; its double submit never fired and screenshots came
with 7 of 36 findings. Claude Code's bundled `/verify` (2026-11-16, on
Fable 5.2) matched it on the blind task (15/15, at about the same price), flagged
a documented non-defect on both clean runs, and scored 12/15 on the audit,
like the plain session: the gap is the audit, the gate and the price, not
change-driven recall. Do not rebuild the old pipeline here.

## Rules

- **Small is the feature.** `agents/qa-planner.md` stays under 9.5KB,
  `agents/qa-runner.md` under 18KB, `agents/qa-checker.md` under 5.5KB,
  `commands/run.md` under 2KB and
  `commands/init.md` under 4KB (1KB = 1,000 bytes; check with `wc -c`). No
  scripts, no state kept between runs beyond `qa-output/previous/`, no
  further commands. A new check, rule, mode or file is added only
  when a run (real, or in the lab below) shows a miss or a false alarm it
  would have prevented. Write that run in the CHANGELOG entry.
- **Three stages, no more.** `/qa:run` starts `qa-planner` (Opus, no browser:
  acceptance criteria, change and specs -> the plan, with every check's
  Expected and Source), then `qa-runner` (Sonnet, browser: walks the app,
  adapts Steps to the real page, runs the plan, gates and files findings;
  never changes an Expected or Source), then `qa-checker` (Sonnet, no
  browser: re-checks every finding, pass and criterion against its source
  and writes the verdict). Each runs in its own context so the browser work
  never re-reads or fills the user's conversation; the command does nothing
  else. The planner exists because test design is reasoning work that
  should not share a context with 90 browser calls; the checker because an
  independent second reader is what a plain Claude session lacks. Do not
  add a lead, a scout, a reporter, a browser to the planner or checker, or
  state across runs - that is the pipeline this replaced.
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
- **Two browsers, chosen once.** `/qa:init` asks and writes `Browser:` in
  CONTEXT.md. `playwright` (the default, and the measured one) uses the
  `browser_*` tools of `@playwright/mcp@0.0.79`; changing the pin needs one
  lab run on the new version. From 0.0.82 Playwright MCP exposes tools the
  page itself registers (WebMCP), and qa-runner allows all of
  `mcp__playwright`: a pin past 0.0.81 adds `--no-webmcp` everywhere the
  pin is written, in the same change. `chrome` uses Claude in Chrome
  (`mcp__claude-in-chrome__*`): the user's real profile, so it stays on the
  Base URL's origin, works in one tab it creates and closes, never types a
  password, signs out or touches cookies or storage, and uses only the
  tools `## Chrome` in qa-runner lists. The lab cannot drive Chrome
  (`claude -p` has no signed-in Chrome): test it by hand, see below. The
  owner reported a working Chrome run on 2026-10-19, not adjudicated. Do not
  add a third browser.
- **Credentials by name only.** `/qa:init` asks how the user signs in:
  by hand (`Method: manual`, the default), through SSO (`Method: sso`), or
  with a test account from env variables (`Method: env`, Playwright only;
  restored by the owner on 2026-10-06 so the lab and repeat runs need no
  human). `/qa:run` never types a real password or code except the
  `## Test accounts` variables `Method: env` names, into the Login route's
  form, once; it types nothing into an identity-provider page, writes no
  credential value to any file or reply, never looks for one elsewhere,
  and passes through the identity provider's origin only while signing
  in. CONTEXT.md holds variable names, never values.
- **Paths and style.** Every path in a reply or output starts with
  `qa-output/`. Markdown only, no emojis. Never `$1`, `$2`... in a command
  file - Claude Code substitutes them; use `$ARGUMENTS`.
- **Every change gets a line under `## [Unreleased]` in CHANGELOG.md.** A
  change to `commands/` or `agents/` also bumps `version` in
  `.claude-plugin/plugin.json`: installs are cached copies and
  `claude plugin update` skips an unchanged version. When it merges, tag
  the merge `v<version>` and move the `[Unreleased]` entries under that
  version. `.github/workflows/checks.yml` enforces the byte limits, the
  bump and the CHANGELOG line; change a limit there and here together.

## How to test a change

1. `claude plugin validate .` (the CLAUDE.md-at-root warning is expected),
   `sh -n install.sh`, then install into a scratch project and read what
   it printed.
   For a change to `agents/` or `commands/`, also run `evals/` (see
   `evals/README.md`; about $3, no browser). A failing case is a lead, not
   a merge gate: check the case before the prompt, and never tune a prompt
   to a case.
2. Run the command you changed on a real app, with the checkout loaded live
   (`claude --plugin-dir /path/to/manual-qa`; an installed plugin is a
   cached copy and does not see the checkout): `/qa:run task: ...` after a
   real change, then read `qa-output/latest/`. Check `/cost` too: the
   main conversation should grow by a few hundred tokens, not by the run.
3. Measure before you merge anything that changes behaviour. The lab is the
   private `telkdev/mq` repository: a fixture app with seeded defects, a
   blind held-out scenario, and `scripts/bench.sh`. The bench reads
   `$BENCH_LITE_DIR/qa.md` and `$BENCH_LITE_DIR/../agents/`, so stage
   `commands/run.md` as `qa.md` beside a link to `agents/`, then from an
   mq checkout:
   ```
   L=$(mktemp -d); mkdir "$L/commands"; cp /path/to/manual-qa/commands/run.md "$L/commands/qa.md"; ln -s /path/to/manual-qa/agents "$L/agents"
   BENCH_LITE_DIR=$L/commands sh scripts/bench.sh drive e3-lite-heldout-bulk 3
   BENCH_LITE_DIR=$L/commands sh scripts/bench.sh drive e0-lite-heldout-bulk 2
   sh scripts/bench.sh report
   ```
   Adjudicate every finding by hand: the regex signatures misattribute both
   ways. Nobody can sign in by hand in a lab run, so the lab uses
   `Method: env`: the demo's CONTEXT.md declares `Method: form` with
   `## Test accounts`, which `/qa:run` reads as env, and the bench adds
   `Credentials: mcp-secrets` with a `--secrets` file, so the runner signs
   in by itself and the values never reach the model. The bench stages every file in `agents/`, so all three stages run;
   the planner runs on Opus, so expect a higher cost per run than the
   single-agent rows.
4. Chrome, by hand: copy mq's `demo/` to a scratch directory, load the plugin there,
   set `Browser: chrome`, sign in to the demo in a testing Chrome profile,
   run `/qa:run task: ...` interactively, adjudicate, read `/cost`. Write the
   result as the CHANGELOG entry's Run: line.
