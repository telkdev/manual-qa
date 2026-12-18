# Changelog

Keep a Changelog format; semver applies to the two commands' behaviour and
reply lines. Each plugin version is tagged `v<version>` at the merge that
released it. Versions 0.1.0-0.8.0 were written under `[Unreleased]` and
split out on 2026-10-19 from the git history; their entries are unchanged.

## [Unreleased]

- 0.9.1 and 0.9.0 merged to main together on 2026-12-18 (a9a4dd8). 0.9.0
  (the features, the docs split and the CI workflow) sat on three unmerged
  branches since 2026-10-19; it was never tagged on its own. Tag that merge
  `v0.9.1` (not pushed from the cloud session: tag pushes are refused there).
- Plugin version 0.10.0. Not benched yet: do not merge before
  `e3-lite-heldout-bulk` x3 and `e0-lite-heldout-bulk` x2.
  - `/qa:run` runs on `model: sonnet`. The main thread only starts the
    three agents and prints their lines, but on the default Fable it cost
    $0.52-0.64 of the $1.42-1.62 a run on 2026-11-16. Since Claude Code
    2.1.330 a command's model is not inherited by its agents, so the
    planner stays on Opus. Run: mq 2026-11-16, runs 016-018.
  - qa-checker writes `qa-output/latest/summary.md` (Since last run, then
    Bugs, Undecided, Passed) and `/qa:run` prints it. Before, the main
    thread built the list from `grep -A1 '^### '` of the plan, whose line
    after a heading is `Covers:`, not the bug's result, which lives in
    findings.md. Moving it: run.md 1,998 -> 1,710 bytes, checker 5,499 ->
    5,845; limits now 1.8KB and 6KB, 58 bytes more in all.
    `evals/checker-keeps-sourced-bug` gains a grader for the file. Run:
    none - found reading run.md on 2026-12-18.
  - `/qa:init` writes `Credentials: mcp-secrets` for `Method: env`, with
    the values in a gitignored `.claude/qa-secrets.env` that the Playwright
    server reads through `--secrets`; it says so when the server lacks the
    flag. With `Credentials: env` the runner's `printenv` put the password
    in a tool result, so in the model's context and the session log.
    `Credentials: env` stays for CI. Paid for by dropping init's
    `## Data states` notice: 3,990 bytes. Run: none - a safety rule, found
    reading qa-runner.md on 2026-12-18; the bench already signs in this way.

## [0.9.1] - 2026-11-16

### Fixed

- qa-checker left a removed finding in findings.md. Its rule said "move the
  block to removed.md" and in 2 of 8 eval runs it copied the block there and
  kept it in findings.md, so the paste-ready report still carried the false
  alarm (the verdict line counted it right, which hid it); a third run took
  it out of findings.md without writing it to removed.md. The intro now
  says what a move is: append to removed.md, then delete from findings.md.
  Paid for by dropping the intro's "keep what the sources support; remove
  the rest", which the sections below already say: 5,499 bytes, unchanged.
  Run: `evals/checker-keeps-sourced-bug` 0.94 (4 runs, 2 failing) before,
  1.00 in 6 runs after. mq on 2026-11-16 at this branch, every finding
  adjudicated by hand: `e3-lite-heldout-bulk` x3 found 5, 5, 4 = 14/15, no
  false alarm (run 018 passed its selection-clearing check because its
  steps changed the status from page 2, and the page reset cleared the
  selection: a plan miss, not a checker one), $1.42-1.62 a run;
  `e0-lite-heldout-bulk` x2: 0 findings, $1.04-1.07. Runs 016-018 and
  013-014 are new ids: the 2026-10-19 runs cited under 0.9.0 were never
  committed to mq.

### Added

- `evals/`, five `claude plugin eval` cases for the parts that need no
  browser: the checker on a finished run, a docs-only change ending
  `QA: SKIPPED`, a "no behaviour change" code change that must be planned,
  `/qa:run TASK-42` read through a mocked Jira tool, and a password pasted
  into CONTEXT.md that must reach neither plan nor reply. Regex and
  `tool_used` graders only. All five scored 1.00 except the checker (the
  bug above) and one `skip-docs-only` run of 7 that did not end SKIPPED.
  Removing the planner's SKIPPED line dropped skip-docs-only to 0.33, so
  the case can fail; weakening the checker's source rule only cost 0.88,
  so that case mostly measures the model, not the clause. `evals/README.md`
  has the command; CLAUDE.md "How to test" points at it. Not in CI: it
  needs a model credential and costs about $3 a run.
  Run: the eval runs above, 2026-11-16.
- Measured: Claude Code's bundled `/verify` as a baseline in mq (8 runs,
  `docs/2026-11-16-verify-baseline.md` there). Blind task 15/15, no false
  alarm, $1.57-1.93; clean app: a documented non-defect flagged in 2 of 2;
  subtle audit 12/15, like the plain session. REFERENCE "Measured" and
  CLAUDE.md say so. No prompt changed for it.
- CLAUDE.md: Playwright MCP 0.0.82 added WebMCP (page-registered tools,
  which the runner's `mcp__playwright` allowance would take in), so a pin
  past 0.0.81 adds `--no-webmcp` in the same change. The pin stays 0.0.79.

## [0.9.0] - 2026-11-16

Measured on 2026-10-19 at 2a746bc (prompts identical to 0.8.0), mq runs
e3-lite-heldout-bulk 016-018, e0-lite-heldout-bulk 013-014 and
e3-lite-subtle 015-017, from a cloud session (`BENCH_MCP_ARGS=
"--executable-path /opt/pw-browsers/chromium"`), every finding adjudicated
by hand:

- Held-out bulk x3: 5/5 each, 15/15, no false alarm (two hits worded past
  the signatures: 017 TC-07 is 101, 018 TC-05 is 104). $0.87-1.05 a run.
- Clean held-out x2: one finding in 013, "focus drops to BODY after a bulk
  action" - true on the clean app (the disabled buttons drop focus), filed
  under the focus-lost rule, counted true-unseeded; 014: none. $0.69-0.70.
- Subtle feature audit x3: 5/5 each, 15/15 (was 14/15 on 2026-10-06; every
  run planned the overdue-report check that the route rows were added for),
  no false alarm, one duplicate (015 TC-03, the API site of 11, should have
  been merged into TC-02). $0.95-1.15 a run.
- Double submit was tried in none of the 8 runs, though two subtle plans
  covered `/tasks/new`. Screenshots: 7 of 36 finding blocks have one, the
  rest say `Screenshot: none`. Neither feature has earned its bytes yet.

### Changed

- README cut to a short overview (what it does, the commands, one mermaid
  diagram of the three stages, install, safety) at the owner's request:
  it read as too big. The full reference moved to `docs/REFERENCE.md`,
  cut from 27KB to 17KB around how a run works, with four mermaid
  diagrams (the run, the planner, the runner's bug gate, the checker and
  verdict); repeated passages merged, the PR workflow left to the guide.
  Facts unchanged. GUIDE and install.sh point at the reference. No prompt
  changed.
  Run: none - documentation only, requested by the owner on 2026-10-19.
- The 0.8.0 measurement above; CLAUDE.md and README carry it.
- Chrome: the owner reports a working `/qa:run` with `Browser: chrome` on
  another PC (2026-10-19). README's browser table and CLAUDE.md say so.
  It is the owner's report, not an adjudicated run: no finding count or
  `/cost` was recorded, so the README still says the lab cannot drive
  Chrome.
- CHANGELOG split into one section per plugin version (0.1.0-0.8.0), each
  tagged `v<version>`; the 2026-10-04 release before the plugin, which
  restarted numbering at 0.1.0, is now `[pre-plugin]`.
- CLAUDE.md no longer says the three-stage version is unmeasured; README
  "Measured" adds its 2026-10-06 and 2026-10-19 lab rows.
- A GitHub Actions workflow, `.github/workflows/checks.yml`, runs on every
  push and pull request: the byte limits from CLAUDE.md, `sh -n
  install.sh`, the JSON manifests, and on a pull request that changes
  `commands/` or `agents/`, a `version` bump and a CHANGELOG line. It is
  repository tooling, not part of the plugin. No prompt changed.
  Run: none - requested by the owner after a code review on 2026-10-19.

- Plugin version 0.9.0, three features from the competitor research of
  2026-10-19 (`research/competitors-and-ideas-2026-10-19.md` in the
  project files), each one a gap against Expect, tester.army, QA.tech or
  Builder's review agent:
  - `Since last run:` - the checker pairs each check with the previous
    run's check of the same id and Expected and adds a plan line `fixed
    ...; still failing ...; new ...`, which `/qa:run` prints under the
    verdict; nothing paired, no line. `task: re-check all` re-runs every
    check of the last run under its old id, so the pairing is exact.
  - `QA: SKIPPED` - a `task:` whose criteria no browser can see and whose
    diff has no lead (docs, CI config, tests asserting no less) ends after
    the planner, with no browser. Meant for PR runs, so a docs-only PR
    costs a planner call, not a run.
  - Ticket by key - a prompt that starts with a ticket key (not TC-/INC-)
    or an issue URL and has no criteria: `/qa:run` reads the ticket
    read-only through `gh` or a Jira/Linear tool and appends its title,
    description and criteria. Done in the command, as the planner has no
    MCP tools and connector names differ per install.
  - GUIDE: "On every pull request", a GitHub Actions workflow that runs
    `/qa:run task: <PR title and body>` headless, comments the reply on the
    PR and fails on FAIL or BLOCKED. Documentation, not a plugin script.
  No limit raised: planner 9,489 bytes, checker 5,499, run.md 1,998, by
  rewording (the checker's intro and form rules, run.md's description,
  plan-opening and stop lines). Requested by the owner on 2026-10-19 from
  the research. Run: mq on 2026-10-19 at this branch, every finding
  adjudicated by hand, Playwright on the container's Chromium
  (`BENCH_MCP_ARGS=--executable-path`):
  - `e3-lite-heldout-bulk` x3: 5/5 each, 15/15, no false alarm,
    $0.72-0.96 a run; `e0-lite-heldout-bulk` x2: 0 findings, $0.86.
  - `e3-lite-subtle` x3: 4, 5, 5 = 14/15 (run 1 missed 12, the
    500-character boundary, the fixture's hardest defect at 36/47 over all
    runs), no false alarm, one real unplanted bug (the empty account's list
    says "No tasks match your search" with no search or filter), two
    second-site reports of 11 counted as duplicates, $0.96-1.13 a run.
    0.8.0 the same day: 15/15 - a one-bug gap in three runs, noise.
  - Re-check: subtle run with 13 and 14 fixed in a commit, then
    `task: re-check all`: same 12 ids, and the first try printed
    `fixed none; still failing none` - the re-check copies each Expected
    from its findings block, so pairing by Expected failed. Fixed here:
    with `Re-check of:` the pairing is by id alone. Second try: `fixed
    TC-04, TC-08; still failing TC-02, TC-03, TC-06, TC-07, TC-10`,
    exactly right, $0.82.
  - Skip: a README-only commit with `task: Docs: point the README at
    SPEC.md` ended `QA: SKIPPED` after the planner, no browser, $0.16.
  - Ticket by key: not testable here - no Jira or Linear connection, and
    `gh issue view` is refused in this container. `/qa:run TASK-114`
    with no tool went on with the key alone and planned from the code
    (3 bugs, all seeded), so the fallback does not break a run.
  - The first trim dropped `if found` from run.md's `code <plan>`, and
    the headless reply then complained that `code` is missing; restored.
  Double submit ran in all 3 subtle runs (create form; one POST, no
  bug), never in held-out, whose change has no create form. Screenshots
  on 14/32 findings.

## [0.8.0] - 2026-10-08

### Changed

- Plugin version 0.8.0, three features taken from the competitor survey
  of 2026-10-08:
  - `feature:` route rows (SceneScout's route-coverage contract): the
    planner adds a table row per route of the area from the router, and
    the checker marks one no check opens `not covered - route not opened`,
    counted in the reply's not-covered number.
  - Double submit, a fifth no-spec break (SceneScout, several others):
    once per run, on a LOCAL host or a form `Remote writes:` lists, the
    runner double-clicks a create form's submit; two 2xx writes and two
    new records are a bug. Chrome's tool list gains `double_click`.
  - A screenshot per finding (gstack, explore-qa, Sentinel): taken at the
    second reproduction, `Screenshot: qa-output/latest/<id>.png` in each
    block, `Screenshot: none` when none was taken.
  Size limits raised: planner 9.5KB (9,223 bytes), runner 18KB (17,856),
  checker 5.5KB (5,175). Run: route rows - the 2026-10-06 subtle audit,
  one run planned no reports check and missed seeded defect 14; double
  submit and screenshots - none, requested by the owner from the survey.
  Not benched yet.
- README and GUIDE give `sh install.sh --global` as the install.sh
  default: the files go to `~/.claude/` once and every project has `/qa`;
  a per-project install is the alternative. No script or prompt changed.
  Run: none - requested by the owner on 2026-10-08.
- `install.sh` asks for the browser before it copies anything (or takes
  `--browser chrome|playwright`; playwright without a terminal). With
  chrome it writes no Playwright server to `.mcp.json` and no
  `.playwright-mcp/` line, so `npx` never runs and nothing is downloaded.
  README gains "Leaving no traces": chrome, `--global` or
  `--plugin-dir`, `.git/info/exclude`, Claude Code's telemetry switch and
  what to delete after a run. No prompt changed. Run: none - requested by
  the owner on 2026-10-08 for a strict PC that should keep no logs.

## [0.7.0] - 2026-10-07

### Changed

- Plugin version 0.7.0. The end-of-run list is grouped under bold
  headings with counts - Bugs, Undecided, Passed - bugs and undecided
  with their result as a sub-item, passed by title only. Run: the owner's
  rod-radar run on 0.6.0, 2026-10-07 - ten `[TC-nn] PASS - ... - ...`
  paragraphs read as a wall of text. `commands/run.md` 1,911 bytes.

## [0.6.0] - 2026-10-07

### Changed

- Plugin version 0.6.0. The end-of-run list says `[TC-01] PASS|FAIL|UNDECIDED
  - <title> - <result>`, a blank line between checks (the owner's
  format; consecutive lines merged into one paragraph). 0.5.0 had
  `TC-01 PASS|BUG|UNDECIDED`: lines starting `[x]` rendered as
  ticked, struck-through checkboxes in the desktop app. Run: the owner's
  rod-radar run on 0.4.0, 2026-10-07 - passed checks were crossed out and
  hard to read.

## [0.5.0] - 2026-10-07

### Changed

- The end-of-run list said `TC-01 PASS|BUG|UNDECIDED`; its entry was
  rewritten into the 0.6.0 one.

## [0.4.0] - 2026-10-07

### Changed

- Plugin version 0.4.0. When the run ends, `/qa:run` lists every check
  under the verdict line, `[x]`/`[!]`/`[~]` TC-nn <title> - <its result,
  cut to ~100 chars>, from one `grep -A1` of the plan, and opens
  findings.md (FAIL) or the plan, as at Run / Stop. The verdict stays the
  first line, exactly. `commands/run.md` limit raised to 2KB (1,727
  bytes). Run: the owner's rod-radar `/qa:run db connection`, 2026-10-07 -
  the reply was only `QA: PASS - 5 checks, 0 bugs, 2 undecided`, with no
  way to see which two or why without finding the file.

## [0.3.0] - 2026-10-07

### Changed

- Plugin version 0.3.0. Before Run / Stop, `/qa:run` opens the plan
  instead of writing a link: the desktop app's file pane (`show_pane`),
  else `code <plan>` when VS Code's `code` is found; the question names
  the path. Run: the owner's rod-radar run on 0.2.0, 2026-10-07 - the
  question box covered the `Full plan:` link, so the plan could not be
  opened from it. `commands/run.md` 1,498 bytes.

## [0.2.0] - 2026-10-07

### Changed

- Plugin version 0.2.0. Installs are cached copies (under
  `~/.claude/plugins/cache/`), not the clone: README, GUIDE and CLAUDE.md
  said `git pull` and a restart update the plugin, which is wrong; they now
  give `claude plugin marketplace update` and `claude plugin update`, and
  CLAUDE.md asks for a version bump with every prompt change. Run: the
  owner's rod-radar run, 2026-10-07 - after three merges, the session
  still ran the 0.1.0 copy, with no check list or plan link.
- Block messages name both command forms: `fill context/CONTEXT.md (or
  run /qa:init, or /qa-init)`; `say what to test:` and the runner's
  `no plan in qa-output/latest/` name no command. Run: the owner ran
  `/qa:run` in the manual-qa repo itself, 2026-10-07 - the planner said
  `/qa-init` and suggested `/qa feature: ...`, neither of which exists
  with the plugin.
- Before the Run / Stop question, `/qa:run` writes a `Full plan:` link to
  `qa-output/latest/test-plan.md`, so the user can open and edit it
  before answering; the empty-command hint now says it asks. Run: the
  owner's same new-project run, 2026-10-07 - wanted to check the plan and
  edit it without looking for the file.
- The Run / Stop question lists the planned checks, `TC-01 <title>` a
  line, from one `grep` of the plan's headings, so the user sees what will
  run without opening the file. `commands/run.md` 1,495 bytes. Run: the
  owner's first plugin run on a new project, 2026-10-07 - the question
  showed only "12 checks for 7 criteria".
- `/qa:run` with nothing after it asks "What should QA test?" (My
  uncommitted changes / Explore the main flows / type your own) instead of
  silently testing the uncommitted diff, and its `/` menu description and
  hint say what to type. The agent names note `qa:qa-planner` for the
  plugin. `commands/run.md` limit raised from 1KB to 1.5KB for it (1,431
  bytes). Run: the owner's first plugin run, 2026-10-07 - a user at the
  `/qa:run` menu did not know what to type after it.

## [0.1.0] - 2026-10-07

First version as the `qa` plugin: the three-stage `/qa:run` and
`/qa:init`. Everything since the pre-plugin release below.

Measured on 2026-10-06 at a2d355a (planner, runner, checker), mq branch
`lab/2026-10-06-three-stage`, every finding adjudicated by hand:

- Held-out bulk, `e3-lite-heldout-bulk` x3: 5/5 each, 15/15, no false
  alarm; `e0-lite-heldout-bulk` x2: 0 findings. About $0.95 a run.
- Feature audit, subtle set, `e3-lite-subtle` x3: 5, 5, 4 = 14/15 (one run
  planned no reports check and missed 14), no false alarm, $1.00-1.16 a
  run. A plain Claude session, `e3-ablation-subtle` x3 the same day: 4, 4,
  4 = 12/15, missing the 500-character boundary (12) every time, $0.83-1.40
  a run, plus 1-3 unseeded remarks a run that nobody judged.

Chrome was not run here; see Unreleased. The Run: lines below cite mq
runs where the same miss or false alarm happened.

### Changed

- manual-qa is now a Claude Code plugin named `qa`, and the repository is
  its own local marketplace: `claude plugin marketplace add ./manual-qa`,
  then `claude plugin install qa@manual-qa`. The commands are renamed
  `commands/run.md` and `commands/init.md`, so they read `/qa:run` and
  `/qa:init` rather than `/qa:qa` and `/qa:qa-init`; the agents keep their
  names. Nothing is copied into projects any more: `/qa:init` already
  writes the `.gitignore` lines, and Playwright is registered once with
  `claude mcp add --scope user` (not bundled: a plugin server's tools would
  not match the runner's `mcp__playwright`). `install.sh` stays for use
  without the plugin and installs the files as `/qa` and `/qa-init`. The
  bench needs `run.md` staged as `qa.md` (CLAUDE.md, How to test). No
  prompt changed but the agent-missing reply and `/qa:init`'s `next:` line.
  Run: none at the time; the owner's rod-radar runs (0.2.0-0.7.0 entries)
  were the first through the plugin.
- `/qa:init`'s last line names both forms: `/qa:run` with the plugin, `/qa`
  when installed by `install.sh`. README and GUIDE give two install paths:
  the plugin for your own PC, `install.sh` for a PC with strict IT
  policies (nothing but `sh`, files you can read first, a tag to pin).
- `/qa task:` and `feature:` stop once the plan is written: the command
  asks (Run / Stop) so the user can review or edit
  `qa-output/latest/test-plan.md` first. An Expected the user changes takes
  `Source: user`, which the checker accepts as its source. `explore:` has
  no planned checks and runs on; a session that cannot ask (`claude -p`,
  the lab) runs on too. Each stage now starts only once the one before has
  finished, background agents included; the command no longer asks for the
  foreground. Run: none - requested by the user after a demo run in which
  the checker started before the runner had finished.
- Sign-in is a choice again. `/qa-init` asks it in the same question as
  the browser, once the SSO grep has run: `manual` (default), `env` or
  `sso` (offered when found). `Method: env`, Playwright only (Chrome
  treats it as manual), brings back the pre-removal sign-in: `## Test
  accounts` with variable names, `Credentials: env` (one `printenv` per
  name, used only in the fill) or `mcp-secrets` (the bare name, the server
  substitutes it), ONE `browser_fill_form` on the Login route with the row
  that fits the plan's `Sign in as:` (else the first), BLOCKED on an unset
  variable or a sign-in that fails twice, and one more sign-in when signed
  out mid-run. `Method: form` with a `## Test accounts` section is read as
  env, so older CONTEXT.md files and mq's demo sign in by themselves.
  `/qa-init` writes `$QA_USER` / `$QA_PASS` and tells the user to set them
  under `env` in `.claude/settings.local.json`; it never asks for a value.
  The planner names a Test accounts row in `Sign in as:` and does not tell
  the user to sign in when env does it. A `--headless` entry is flagged
  only for `manual` or `sso`. Runner and qa-init wording was trimmed to
  stay under 17KB and 4KB.
  Run: none - requested by the owner on 2026-10-06, so that repeat runs
  and the lab need no human: under the credential-free version every
  `claude -p` lab run on the demo would wait 5 minutes at sign-in and end
  BLOCKED, while mq's bench already stages `Credentials: mcp-secrets` with
  a `--secrets` file for the demo's `## Test accounts`.
- Sign-in fixes from the handoff's reviewer-verified list:
  - Signed in: the `Signed in when:` marker shows, or the page shows no
    login form, sign-in link or SSO button. A "Sign out" inside a closed
    user menu is not in the DOM, so a marker-only test waited 5 minutes
    and BLOCKed a correct sign-in. A landing page with only a "Log in"
    link no longer counts as signed in. qa-init, the template and the
    README now ask for a marker visible without opening a menu (the
    user's name).
  - Signed out mid-run is a login form, sign-in link or SSO button coming
    back, never "the marker gone", which a menu marker would fake.
  - On the identity provider the runner clicks nothing either: under
    Playwright nothing stopped a click on an account tile, a consent
    "Allow" or an MFA push.
  - An invented password is never submitted as a real account's new or
    reset password (`[~] not run - would change a real password`).
  - Only a TODO Base URL blocks. A leftover `Login route: TODO` from the
    old template blocked every run while `/qa-init` reported nothing; the
    runner now skips a TODO route, and `/qa-init` says to fill or delete
    any other TODO line.
  - `/qa-init` takes the identity provider with `grep -o` for the URL and
    never Reads the auth config, which often holds a client secret.
  - `Method: env` submits with a `browser_run_code_unsafe` click, then
    polls with `browser_evaluate`. In the pinned @playwright/mcp 0.0.79
    bundle, `browser_fill_form` and `browser_run_code_unsafe` take no
    snapshot, while a `browser_click` or Enter submit does, and in full
    snapshot mode that snapshot is written to `.playwright-mcp/page-*.yml`.
    Only `Credentials: mcp-secrets` values are redacted there, so a failed
    printenv sign-in could have written the typed test password to disk.
  Run: none - each item came out of a review workflow on 2026-10-06
  (wf_1ce6236e-7da) and was checked against the current files; the
  snapshot facts were read in the pinned coreBundle.js.
- No credentials (partly reverted by the entry above). `## Test accounts`, `Credentials: env | mcp-secrets`,
  the `printenv` reads and the credential guard are gone; `/qa` never types
  a password or code into any login or identity-provider page. `## Auth`
  takes `Method: manual` (default; also `form` or none given), `sso` or
  `none`, with `Login route`, optional `Signed in when`, and for SSO
  `SSO button` and `Identity provider`. The runner opens the login route
  and waits up to 5 minutes (20-second polls outside the Budget) for the
  user to sign in in its window or tab; for SSO it clicks the button and
  may pass through the identity provider's origin only while signing in,
  reading nothing there but the URL. It records `Account shown:` in the
  plan. Not signed in: BLOCKED. Signed out mid-run: one more wait.
  The planner writes `Sign in as:` (the role the criteria need) and its
  line tells the user, and `/qa` shows that line before the browser
  opens. The Playwright entry drops `--headless`, so the user can sign in.
  Run: none - requested by the owner, because the right account differs
  per ticket and one project signs in through SSO.
- Sign-in safety, from a five-lens review with three-vote verification:
  - The wait polls with `browser_evaluate` (a 20-second promise returning
    `location.href`), never `browser_wait_for`: in @playwright/mcp 0.0.79
    that tool saves a full page snapshot to `.playwright-mcp/`, and the
    snapshot holds every input's value, so a poll while the user typed
    would have written their real password to disk (checked in the
    pinned coreBundle.js).
  - An existing session must fit the plan's `Sign in as:`, or the runner
    waits for the user to switch; the gate's "right account" is that fit.
  - The one-site rule now holds for both browsers (Playwright now carries
    the user's real SSO session), with the identity provider allowed only
    during sign-in.
  - The runner never types or looks for a password or one-time code
    anywhere; a check that needs one is undecided.
  - Signed out mid-run: one more wait, then a `Stopped:` line, in both
    browsers. A Login route left as TODO now BLOCKs.
  - `install.sh` always refreshes `context/CONTEXT.md.example` (it is only
    a reference) and warns about a `--headless` left in an existing entry;
    `/qa-init` no longer copies the example's shape, so an old template
    cannot bring test accounts back.
- Sign-in follow-ups, from a per-fix check and a fresh end-to-end read:
  - Signed in now means the `Signed in when:` marker shows (or, with no
    marker, no login form or SSO button), not "off the Login route": an
    app whose SSO button sits on `/` could never be seen as signed in. The
    runner opens the Base URL first and goes to the Login route only when
    not signed in, so a Chrome run no longer risks signing the user out by
    opening `/login`.
  - The account fits when `Account shown:` is not plainly other than
    `Sign in as:`; an app that shows no account name fits. Before, it
    could BLOCK a correct sign-in and turn every real bug into `[~]`.
  - During SSO, any origin the provider sends the page on to (MFA such as
    Duo, a federated provider) is part of the sign-in; the runner never
    navigates away from it.
  - A navigating action ends a `browser_run_code_unsafe` batch too, so the
    origin is read before anything else happens.
  - The password rule covers real passwords and codes; a value the runner
    invents for a sign-up or password-field check is allowed.
  - `/qa-init` greps for SSO with `-l` and never opens `.env*` other than
    `.env.example`, so a client secret cannot reach the conversation. Only
    the Base URL may be TODO; `Login route` is optional, and the template
    lists the optional Auth keys as comments.
  - README "Signing in" matches the runner: the first provider page is
    read once, a mid-run sign-out stops after one more wait, and a second
    account means another run.
- `## Data states` and the empty-account check are parked: they needed a
  sign-in as a second account. `message contradicts the state` stays a
  no-spec break on the account the user signed in as.
- `/qa-init` leaves a TODO only for what `/qa` cannot run without (the Base
  URL, and the Login route when there is a sign-in), writes `- none` for
  the optional sections, finds SSO in the code (OAuth/OIDC/SAML libraries,
  the issuer origin, the SSO button), and falls back to `playwright` when
  it cannot ask. Run: a headless `/qa-init` on mq's demo app on 2026-10-06
  ($0.19, 22 s) told the user to fill two optional sections and to export
  10 account variables.
- `/qa` is three stages: `qa-planner` (Opus, no browser), then `qa-runner`
  (Sonnet, browser), then `qa-checker` (Sonnet, no browser). The planner
  takes over mode detection, re-check lookup, the output rotation, reading
  the change and writing the plan. The runner walks the app, fits each
  check's Steps to the real page (`Steps adapted:`), and runs the plan
  within its `Budget:` line (25 + 8 calls per check, hard stop at 1.5
  times that). It never changes an Expected, Source or Covers. A check the
  real UI cannot do is `[~] cannot run as planned`, unless its criterion
  says that control should exist: then it is a bug.
  Run: none - requested by the user. mq's case writer sat in its own
  context for the same reason: test design is reasoning work that should
  not share a context with 90 browser calls. Its benefit was never measured
  there (the lead's cost about $1.4 per run), so this needs the lab before
  merge.
- Acceptance criteria first. The planner numbers the input's criteria
  AC-1.. (a list under Acceptance criteria/AC/Definition of done, or
  Given/When/Then; in `feature:` the spec's rules; none: the main claim)
  and gives each a check for what it states, plus one for its edge only
  when the criterion's words, a spec or the old code fix the edge's result
  (an unsourced edge would only end ambiguous); `checks per criterion: <n>`
  asks for more, as many as have a source. Diff leads no criterion covers
  fill the free slots, at least 3 when there are such leads, at most 12
  checks in all. Every criterion gets a row, those over the cap too. A
  criterion the browser cannot observe is `not testable` and not counted
  as uncovered. In `feature:` the criteria are the spec's rules, cited by
  file and section. The plan opens with an `## Acceptance criteria` table;
  the checker fills each row's Result (passed, failed, undecided, not
  testable, not covered) and the reply adds `, <c> criteria not covered`.
  A re-check skips criteria extraction and keeps the old row; `explore:`
  has no table. The runner reads the plan's `Diff:` line and the specs for
  its own INC and Suspected-cause rules, and walks about 3 calls per
  planned check. A criterion no hunk
  implements is still tested, since a missing implementation is invisible
  in a diff.
  Run: none - requested by the user for Jira tickets. mq evidence for the
  coverage idea: a 2026-09-05 plan read a search spec with eight rules and
  left its grammar untested (qa-case-writer-rationale.md:36-46), and
  e1-task 001 missed D10, whose only record was a skip at the cap
  (CHANGELOG.md:336-345).
- On a branch with everything committed, the change is the whole branch
  since it left the default branch (`git merge-base`), not the last 8
  commits.
- `/qa` was two stages. `qa-runner` plans, drives the browser and files
  candidates. Then `qa-checker`, a fresh context with no browser, re-reads
  every finding against the source it cites, removes the unsupported ones,
  demotes every `[x]` without a `PASS: <action> -> <value>` line, and writes
  the verdict. Removed findings go to `qa-output/latest/removed.md` with the
  reason, so the checker's own misses can be adjudicated. The runner now
  replies `QA: RAN ...`; the user still sees PASS, FAIL or BLOCKED. The plan
  header records `Input:`, `Diff:` and `Re-check of:` so the checker reads
  the same change and task text. Each finding records
  `Reproduced: 2/2 - <value> / <value>`, and the checker removes one whose
  line is missing or whose values do not match its Actual.
  Run: lab e0-lite-heldout-bulk 003 filed a false alarm on an ambiguous
  task sentence that a reader of the source catches. A plain Claude session
  matched lite's audit recall (11/15), so the single stage had not shown it
  beats a bare prompt. The startup-studio `/lab -> /lab/` false green in mq
  was caught only by a recorded pass value.
- Honest verdict. A failed sign-in, an unreadable credential, or a run where
  no check reached `[x]` or `[!]` ends `QA: BLOCKED`, never `QA: PASS`. Any
  `[~]` adds `, <u> undecided` to the line. Before, every `[~]` with 0 bugs
  replied PASS.
  Run: mq commands-rationale.md:428-438 - a plan with a budget-blocked case
  wrote PASS.
- Safe by default covers third-party writes on any host: a submit to a
  third-party service (form service, CRM, webhook, mail or payment
  provider) needs `Remote writes:`. The app's own API is not a third party,
  on another port or subdomain too. A write that happened is never repeated
  for the second reproduction. Data reset runs only on a local host, or when
  Remote writes lists it.
  Run: mq CHANGELOG.md:1784-1812 (2026-09-21) - cases on a client site
  posted real leads to its form service.
- Credentials: an unset, empty or refused variable stops the run with
  BLOCKED. The agent never looks for the value elsewhere, never types a
  variable name, and never falls back from mcp-secrets to printenv.
  `/qa-init` no longer asks for shell variables under mcp-secrets or with
  `Method: none`.
  Run: mq bench row 001 (CHANGELOG.md:3934-3942) - a tester found the
  password in the home directory. mq qa-manual-tester-rationale.md:308-319 -
  a tester whose read was refused routed around it.
- Chrome is held to one site and leaves the session alone. It refuses to
  run unless exactly one Chrome browser is connected to the extension. It
  navigates only on the Base URL's origin. Any click, Enter or back that can
  navigate ends its batch and is followed by a `location.origin` read. When
  it left, or the site permission refuses that read, it goes back and marks
  the check. It works in one tab it creates and closes on every exit, reads
  then closes a same-origin tab the app opened, passes its tabId on every
  call, uses no keyboard shortcuts, and never types a password, signs out,
  switches account, clears or reads cookies and storage, or changes account
  settings. Checks that need a fresh profile are `[~]`. Only a listed set
  of tools is used, and javascript_tool reads DOM text and `location` only. Logs are cleared before each key action. `form_input`
  lengths are read back. Any stop once the plan is written (a dialog, the
  Base URL refused by the site permission, the session signed out, Chrome
  gone) keeps the findings so far, marks the rest `[~]`, and adds
  `stopped: <what to do>` to the reply, BLOCKED included. `Driver: claude-in-chrome` is
  read as chrome, and any other unknown Browser value is BLOCKED.
  `/qa-init` and the README say how to set up a testing profile and limit
  the extension to the one site.
  Run: none - the lab cannot drive Chrome. The rules come from mq's
  qa-tester-driver-chrome.md and qa-preflight-chrome.md and from the
  extension's tool schemas. mq never finished a Chrome run either.
- The wording trimmed in the browser-choice change is restored: the Input
  line, the priorities clause, the examples, "the pre-change code is the
  oracle", "or a short wait", and "the path relative as written". Size
  limits are now 9KB for qa-planner, 17KB for qa-runner, 5KB for
  qa-checker, 4KB for qa-init, and 1KB for qa.md.

### Added

- `docs/GUIDE.md`, a step-by-step user guide: install, `/qa-init`, a
  first run, recipes per mode, reading the results, sign-in, browsers,
  safety, CONTEXT.md and a troubleshooting table of every `QA: BLOCKED`
  line. The README links it. Documentation only: no command or agent
  changed. Run: none - documentation, no behaviour change.
- Look first, ported from mq's survey phase. In `task:` and `feature:`
  the runner runs the data reset if needed, signs in, and walks the
  affected flows once before planning (at most 3 flows and 25 browser calls
  besides the sign-in, counted in the 90; no writes). It records their
  shape as `Facts:` in the plan header, never as an Expected; the checker
  does not treat Facts as evidence. On a view change inside the page (in
  `explore:` too) it reads focus once the view shows, and compares
  `performance.timeOrigin` to tell it from a full page load. Under
  Playwright it takes one screenshot per flow at 800px wide after a fresh
  navigation. A break seen there becomes a planned check and is reproduced
  like any other.
  Run: mq e1-subtle 003-009 - the survey's focus read found "focus falls to
  <body> after Next" in 7 of 7 runs, adjudicated true-unseeded. Of these
  real unplanted bugs lite found only the footer Save (freeze doc, outcome
  item 1), and the plain session's 4 runs (e3-ablation-subtle 001-003,
  e3-ablation-clean 001) found none.
- No-spec breaks: `Source: crash`, `focus lost`, `rendering` and
  `message contradicts the state` need no spec. The checker accepts each
  only with its own evidence, and opens a rendering finding's image itself.
  All are S3 unless they block a flow, filed only on a view the change or
  the area touches, at most one per kind per run. Focus lost is only a view change
  inside the page with focus on BODY or HTML. Rendering needs two images
  from fresh loads, and an ellipsis or the image's own edge is not a cut.
  Run: rendering - "search placeholder clipped mid-word" at 768-900px in
  a1-p65-track-a 001 and e1-subtle 001, 002 and 006, true-unseeded, from
  the runs' own screenshots; lite and the plain session never found it. Leaked internals (`undefined`, `NaN`) were left out: no mq
  run recorded one.
- `## Data states` in CONTEXT.md: an account kept empty. With Playwright,
  one read-only check beyond the 6/8 cap, with about 10 calls kept for it,
  signs out, signs in as that account (same Credentials mode) and quotes
  what a new user is told. Expected: the message makes no claim the screen
  disproves. Any failure to read or sign in as that account makes that
  check alone `[~]`.
  Run: "empty account told to clear filters it never set" in e0-clean-run
  002 and e1-subtle 001, 002, 003 and 009, true-unseeded; lite missed it in
  all 6 audits. An unset variable for it skips that check only.
- Breadth, from mq misses that lite and a plain session also had:
  - `feature:` takes the create/edit form of the area's records, at its
    input bounds, as a lead. Run: D12, missed by lite 3/3 and by the
    plain session 3/3; mq's hunt found it in e1-subtle 007-009.
  - Back/reload checks reach both states through the UI, make every read
    value differ, and use the browser's back. Run: D13 went from 0/3 to 6/6
    in mq after this rule. e3-lite-subtle 003 missed it.
  - A test edit that asserts less is a lead, not noise. Run: mq
    CHANGELOG.md:3959-3975 - a real project's test was loosened to hide a
    bug.
  - Long values are one past the limit or 500 characters, generated in
    code. Run: mq WALKTHROUGH.md:348 - a tester died typing 5,000
    characters.
- Plan header: `Input:`, `Browser:` and `Not covered:` lines.
  Run: mq qa-case-writer-rationale.md:140-148 - a PASS covered half a
  feature.
- `/qa task: re-check TC-02` re-runs one finding from the last run that
  finished, as the only check under its old id, with the original task
  text and diff carried over. It also finds findings the checker removed.
  Before, the rotation moved it away before it was read. Output rotates only
  when `qa-output/latest/findings.md` exists, so a run that stopped early
  no longer pushes the last real run out of `qa-output/previous/`.
- A failing pre-existing test from `Checks:` is filed as an INC with the
  test as its source, unless the task or a spec changes what it asserts (a
  stale test). An incidental crash the user sees (a blank page, an error
  screen, an action that does nothing), with an uncaught error or a 5xx from
  the app's origin as evidence, is its own source; evidence only from the
  user's Chrome profile is not enough.
- `/qa` runs both agents in the foreground and waits for each line.
- `Checks:` failures that every test shares are the environment, and do
  not become a finding. Run: mq qa-scout-select.md:295-329 (a Node/jsdom
  break).
- Browser choice. On its first run `/qa-init` asks for `playwright`
  (default) or `chrome` (Claude in Chrome) and writes `Browser:` under
  `## App` in CONTEXT.md.
  Run: none - requested by the user.

### Fixed

- The planner covers every area the input names: one check per area
  first, then the criteria in order, then leads. Before, `feature: task
  list search, filter, pagination and reports` filled all 12 slots with
  search criteria and left reports `not covered`, missing the overdue
  defect (14). The checker's duplicate rule now says what the same defect
  is: the same wrong behaviour by another route, input or account. Run:
  e3-lite-subtle 006 (14 missed); after: e3-lite-subtle 007-014, 8 runs,
  40/40, reports checked in every plan; e3-lite-heldout-bulk 011-015
  25/25; e0-lite-heldout-bulk 008-012, no false alarm (two real unplanted
  bugs filed). Mean $0.98 a run.
- The planner wrote the account passwords a spec listed into the plan
  header and a check (e3-lite-subtle 007, from mq's demo/SPEC.md). It had
  no credential rule; it now names the account and never copies a
  password or code. Run: e3-lite-subtle 012-014 after the fix, no value
  in any output. The 007 copy in mq is redacted.
- An Expected the user edits in the plan now reaches the verdict. Only
  the checker knew `Source: user`, and only in a parenthesis it did not
  apply: the runner marked a user-added expectation `[~]` (it is not in
  the criteria) and the checker removed it as unsourced. The runner now
  treats `Source: user` as final, and the checker takes it from the
  check's own `Source:` line in the plan - not from the finding, where the
  runner had stamped it on AC-3 checks - and then checks only evidence and
  quirks. An edit that contradicts the criterion it covers can still end
  `[~]`. To fit the size limits, the runner drops one `Facts:` example and
  a repeat of "never change Expected, Source or Covers"; the checker
  shortens two explanations. Run: demo `/qa task:` runs, 2026-10-06 - a
  user-added "input keeps focus after Add" went from removed to kept, and
  a fake finding claiming `Source: user` against a plan `Source: AC-1` was
  removed.
- The checker left the criteria table's `Result` column empty on macOS:
  it filled it with GNU `sed -i`, which BSD sed rejects, and handed back
  its verdict without reading the error (a `Suspected cause:` it meant to
  delete stayed too). The checker and planner now edit with Edit or Write,
  never sed. The planner's table template also gains its `|---|` row: a
  plan written without it is not a table, and the checker now looks for
  the `## Acceptance criteria` heading instead. Run: two of four demo
  `/qa task:` checker passes on 2026-10-06 lost their edits this way; the
  fixed checker filled the same table, and a full run after it filled all
  three rows.
- `explore:` runs read like planned ones. The planner writes `Budget: 40
  browser calls` (the runner's explore budget, which it had kept as its own
  rule while the plan said 25) and replies `QA: PLANNED - explore - ...`
  instead of `0 checks for 0 criteria`, which made the main session warn
  that the plan was empty. The runner heads each try `### [ ] TC-nn`, the
  plan's form; it had written `## TC-01 [x] ...`. Run: three
  `/qa explore:` runs on a one-page todo app, 2026-10-06.
- `explore:` plans write `Mode: explore - <charter>`. Before, the planner
  wrote the charter as the Mode line and the runner, which reads the mode
  from that line's first word, could take the charter's first word as the
  mode. Found in a read of the three-stage flow on 2026-10-06.
- `/qa <text>` with no mode word now runs as `task:` whenever the text
  describes a change or a ticket, committed or not. Before, the rule only
  chose `task:` for uncommitted changes, so `/qa PROJ-123 ...` after a
  commit had no stated mode. The README leads with plain `/qa` and has a
  section on running it after a Jira ticket, small or big.
- `install.sh` and `/qa-init` add a newline before appending to a
  `.gitignore` that lacks one. Before, `node_modules` became
  `node_modulesqa-output/`, un-ignoring both. `/qa-init` also ignores
  `.playwright-mcp/`.
- The BLOCKED line for an app that is down names `qa-output/latest/app.log`.
- Text that still said every action goes through Playwright.
- README "Measured": the columns are labelled with the versions they
  measured. False alarms are restated as 1/15 vs 1/11 over all clean runs.
  The latest pipeline's audit (15/15) and the plain-session result are
  shown. "2-11 repeats" is corrected to 1-11.
- CHANGELOG [0.1.0] no longer says `/qa` works "with no subagents".

## [pre-plugin] - 2026-10-04

### Added

- `/qa` with three modes:
  - `task:` plans from the change;
  - `feature:` plans from the spec;
  - `explore:` runs from a charter.

  It works through the Playwright MCP server, and writes
  `qa-output/latest/test-plan.md` and a paste-ready `findings.md`.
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
