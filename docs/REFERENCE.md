# manual-qa reference

How manual-qa works and every setting it reads. The [README](../README.md)
is the overview; the [user guide](GUIDE.md) goes step by step.

- [How a run works](#how-a-run-works)
- [Modes and tickets](#modes-and-tickets)
- [Output and verdicts](#output-and-verdicts)
- [Install](#install)
- [Browsers](#browsers)
- [Signing in](#signing-in)
- [Safety](#safety)
- [context/CONTEXT.md](#contextcontextmd)
- [Measured](#measured)

## How a run works

`/qa:run` starts three agents in turn, each in its own context, and passes
work between them only through files in `qa-output/latest/`. Your
conversation sees one line per stage; the diff, the page snapshots and up to
120-180 browser calls stay inside the agents. So a run costs the same at the
end of a long conversation as in a fresh one, and your model is not switched.

```mermaid
flowchart TD
    U["/qa:run + your input<br/>(empty: it asks; a ticket key alone: it reads the ticket)"] --> P["qa-planner<br/>Opus, no browser"]
    P -- "QA: SKIPPED or QA: BLOCKED" --> E["reply with that line, stop"]
    P -- "QA: PLANNED" --> Q{"Run or Stop?<br/>(not asked in explore: or claude -p)"}
    Q -- "Stop" --> S["stop"]
    Q -- "Run" --> R["qa-runner<br/>Sonnet, real browser"]
    R -- "QA: BLOCKED" --> E
    R -- "QA: RAN" --> C["qa-checker<br/>Sonnet, no browser"]
    C --> V["QA: PASS / FAIL / BLOCKED<br/>+ Since last run + the checks"]
```

A plain Claude session plans, tests and judges in one head and tests what it
noticed. Here the test design gets a stronger model and a clean context,
every acceptance criterion is covered on purpose, and every result is
checked by an agent that did not make it.

### qa-planner

```mermaid
flowchart LR
    I["ticket or task,<br/>acceptance criteria"] --> AC["AC-1, AC-2...<br/>copied verbatim"]
    D["git diff"] --> L["risky hunks<br/>no criterion covers"]
    SP["specs, old code"] --> X
    AC --> X["at most 12 checks,<br/>each with Expected + Source"]
    L --> X
    X -- "0 checks: only docs,<br/>CI or tests changed" --> SK["QA: SKIPPED"]
    X --> PL["test-plan.md"]
```

- **Criteria first.** Each criterion gets one check for what it states, and
  a second for its edge (a boundary, the empty or error case, the other
  route, after a reload) when its words, a spec or the old code fix the
  edge's result. A criterion a browser cannot see is `not testable`.
- **Every Expected has a Source:** a criterion, the task text, a spec file
  and section, or the code before the change. The new code is never the
  source. No source, no check.
- **The diff aims the checks** at the code each criterion touches; at least
  3 free slots go to risky hunks (conditions, limits, defaults, sort and
  filter, state reset, validation, error and empty states). A test that now
  asserts less makes the code it guarded a lead. A criterion nothing in the
  diff implements is still tested.
- **Which change:** uncommitted changes if any; else, on a branch, the whole
  branch since it left `main`; else, on `main`, the last 8 commits matching
  the ticket key, or the last commit. Over about 600 changed lines it reads
  in full only the files the criteria imply.
- **Budget:** 12 checks and 25 browser calls plus 8 per check, enough for
  about 4-9 criteria. Criteria beyond that are `not covered`, and the reply
  counts them.

For `task:` and `feature:`, `/qa:run` opens the plan and asks Run / Stop;
an Expected you edit takes `Source: user`, which is final.

### qa-runner

```mermaid
flowchart TD
    S["app up? (else its Start command)<br/>Checks command, sign in"] --> W["walk up to 3 flows once, no writes;<br/>fit each check's Steps to the real page"]
    W --> RUN["run each check"]
    RUN --> M{"result"}
    M -- "Expected seen" --> PX["[x] + the value read"]
    M -- "cannot tell" --> UN["[~] + the reason"]
    M -- "mismatch" --> G{"sourced, reproduced twice,<br/>not the environment, seen in the UI,<br/>not a known quirk?"}
    G -- "all yes" --> B["[!] + bug report + screenshot"]
    G -- "any no" --> UN
```

It never changes an Expected or a Source. A mismatch whose source's words
also allow a reading under which the app is right is `[~] ambiguous`.

**Breaks that need no spec.** Five kinds of break are filed without a
source, as S3 unless they block a flow, only on views the change or area
touches, at most one of each per run:
- a crash: blank page, error screen or dead control, with the error or 5xx;
- focus lost: focus on the page body after a view change inside the page;
- rendering: text or a control cut off or overlapped at 800px wide, in two
  fresh loads (Playwright only);
- a message the screen itself proves false;
- a double submit: one double-click on a create form makes two records
  (local host, or a form `Remote writes:` lists).

In the lab the older pipeline found real focus, rendering and message bugs
nobody planted; the first manual-qa version and a plain Claude session
found none of them. A quirk you
accept goes under `## Known quirks` and is not reported again.

### qa-checker

```mermaid
flowchart TD
    F["each bug"] --> F1{"source supports it, Actual seen,<br/>reproduced 2/2, not a quirk<br/>or a duplicate?"}
    F1 -- "no" --> RM["removed.md + reason;<br/>the check becomes [~]"]
    F1 -- "yes" --> K["kept"]
    P["each [x]"] --> P1{"shows the value<br/>Expected names?"}
    P1 -- "no" --> DM["[~] pass not shown"]
    RM --> V
    K --> V
    DM --> V
    P1 -- "yes" --> V{"verdict"}
    V -- "bugs left" --> FA["QA: FAIL"]
    V -- "no bugs, no [x]" --> BL["QA: BLOCKED - nothing verified"]
    V -- "no bugs, some [x]" --> PA["QA: PASS"]
```

It never adds a bug or turns `[~]` into `[!]`. It also fills each
criterion's result (passed, failed, undecided, not testable, not covered)
and compares this run with `qa-output/previous/`: a check `[!]` then and
`[x]` now is fixed, `[!]` in both is still failing, any other `[!]` is new.

## Modes and tickets

```
/qa:run <what you just changed>     task:  (the default for a change)
/qa:run PROJ-123                    task:  reads the ticket first
/qa:run feature: <area>             the spec's rules for the area are the criteria
/qa:run explore: <charter>          no plan, 40 browser calls
/qa:run task: re-check TC-02        re-run one check, unchanged
/qa:run task: re-check all          re-run the last plan, say what got fixed
```

Without a mode word, a change or ticket runs as `task:` and a bare area name
as `feature:`. Empty input with uncommitted changes is `task:`; on a clean
tree `/qa:run` asks what to test.

**Tickets.** `/qa:run PROJ-123` or an issue URL with nothing else reads the
ticket read-only, through `gh` for GitHub or a connected Jira or Linear
tool. Without one, paste the key, summary and criteria after `/qa:run`.
The ticket's words are what bugs are measured against: concrete criteria
give sharp checks, a vague ticket gives more `[~] ambiguous`. Add
`checks per criterion: 3` to ask for more checks per criterion. Put the
ticket key in your commit messages so a run on `main` finds them.

**`feature:`** also adds a row per route of the area from the router; a
route no check opens is `not covered`, so a PASS never hides an unvisited
page. It stays inside the area plus the form that creates its records, so
name the area wide or use `explore:`.

**Pull requests.** `claude -p` skips Run / Stop, so `/qa:run` works as a PR
check: the PR's title and description are the ticket, its branch is the
change. The [guide](GUIDE.md#on-every-pull-request-github-actions) has the
GitHub Actions workflow; a docs-only PR ends in `QA: SKIPPED` at the cost
of a planner run.

## Output and verdicts

In `qa-output/latest/` (the run before is in `qa-output/previous/`):
- `test-plan.md` - the criteria table with results, then each check `[x]`,
  `[!]` or `[~]` with the value read or the reason;
- `findings.md` - one paste-ready report per bug: severity, steps, expected
  with its source, actual, evidence, both reproductions, a screenshot, and
  in `task:` mode the suspected line;
- `removed.md` - what the checker took out, with reasons;
- `summary.md` - the list `/qa:run` prints at the end: bugs, undecided,
  passed.

| reply | meaning |
| --- | --- |
| `QA: PASS - n checks, 0 bugs` | every check that decided passed |
| `QA: FAIL - n checks, k bugs` | open `findings.md` |
| `QA: BLOCKED - ...` | it could not test: no CONTEXT.md, app down, no browser, not signed in, or nothing verified |
| `QA: SKIPPED - ...` | the change has nothing a browser can show; no browser opened |
| `Since last run: ...` | second line: fixed, still failing, new |

The line also counts undecided checks and uncovered criteria. It never says
PASS when nothing was verified.

## Install

Plain markdown and JSON either way; what runs is the browser you pick.

**The plugin** (your own PC):

```
git clone https://github.com/telkdev/manual-qa ~/manual-qa
claude plugin marketplace add ~/manual-qa
claude plugin install qa@manual-qa
claude mcp add --scope user playwright -- npx @playwright/mcp@0.0.79 --isolated
```

Restart Claude Code; every project has `/qa:run` and `/qa:init`. Skip the
last line for Chrome. To update: `git pull`, `claude plugin marketplace
update manual-qa`, `claude plugin update qa@manual-qa`, restart (it only
updates when `version` in `.claude-plugin/plugin.json` went up). For some
projects only, install with `--scope local` or `--scope project`.

**`install.sh`** (a PC that does not allow plugins):
`sh ~/manual-qa/install.sh --global` asks for the browser (or pass
`--browser chrome|playwright` first), copies the commands as `/qa` and
`/qa-init` into `~/.claude/commands/` and the agents into
`~/.claude/agents/`, and prints the `claude mcp add` line for Playwright.
`sh ~/manual-qa/install.sh /path/to/project` copies them into one project
instead, with its `.mcp.json` and `.gitignore`. To update, `git pull` and run
it again; to remove, delete `~/.claude/commands/qa.md`, `qa-init.md` and
`~/.claude/agents/qa-*.md`. If the project has the older five-agent `/qa`,
it replaces those two files and prints how to remove the rest.

**Leaving no traces.** manual-qa sends nothing and keeps no logs; the rest
of the stack can. For a PC where nothing should stay behind:
1. Use Chrome: `install.sh --browser chrome --global`. No `npx`, npm cache,
   browser download or `.playwright-mcp/` screenshots.
2. Keep the project clean: `--global`, or `claude --plugin-dir ~/manual-qa`
   for one session.
3. Skip the `.gitignore` edit: write `context/CONTEXT.md` by hand and run
   `printf 'context/\nqa-output/\n' >> .git/info/exclude`.
4. In `~/.claude/settings.json`:
   `{ "env": { "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1" }, "cleanupPeriodDays": 1 }`
   (your IT policy may override it).
5. After the run, delete `qa-output/` and the project's folder under
   `~/.claude/projects/`.

The pages, screenshots and diff the agents read go to the Anthropic API, as
in any Claude Code session, under your account's terms.

## Browsers

`/qa:init` asks once and writes `Browser:` in CONTEXT.md.

| | `playwright` (default) | `chrome` |
| --- | --- | --- |
| browser | fresh isolated profile per Claude Code session | your real Chrome, through Claude in Chrome |
| sign-in | in its window once per session, or a test account from env | the session already there, or in its tab |
| your cookies | never seen | used, never read or changed |
| measured in the lab | yes | no; one working run reported by hand |

**Playwright** is pinned to `@playwright/mcp@0.0.79`, the measured version.
`--isolated` keeps the profile in memory for one Claude Code session. Extra
arguments for the server entry:
- `--headless` when nobody signs in by hand (`Method: none` or `env`);
- `--browser chromium`, or the `install-browser` command its error prints,
  when the browser is missing; `--executable-path /path/to/chrome` in a
  container;
- `--blocked-origins https://prod.example.com` as a guard against mistakes,
  not a security boundary.

**Chrome** drives your real profile, so it is held tighter:
- it stays on the Base URL's origin and checks where it landed after
  anything that can navigate;
- it never types a password, signs out, switches account, or reads or
  clears cookies and storage; a check needing a fresh profile is skipped;
- it works in one tab it opens and closes, needs the extension connected
  in exactly one Chrome, and uses a short list of the extension's tools;
- it clears console and network logs before each check, and marks evidence
  that may come from your extensions.

Set it up once: a Chrome profile used only for testing, with the extension
and your app signed in; in the extension's site permissions allow only your
app (the hard limit); stay at the screen, because a native `alert` or
`confirm` stops the run until you dismiss it.

## Signing in

`/qa:init` asks how you sign in and writes `## Auth` in CONTEXT.md, which
holds variable names, never values. Before the browser opens, `/qa:run`
says which account the ticket needs.

- **`Method: manual`** (default): you sign in in its window (Chrome: its
  tab). It waits up to 5 minutes, reading only the page address.
- **`Method: sso`**: the same, but it clicks the SSO button; it types and
  clicks nothing at your identity provider.

  ```
  ## Auth
  - Method: sso
  - Login route: /login
  - SSO button: Sign in with Okta
  - Identity provider: https://company.okta.com
  - Signed in when: Jane Doe
  ```

  All lines but `Method` are optional. `Signed in when` is a text signed-in
  pages show without opening a menu.
- **`Method: env`** (Playwright only): it fills the login form once with a
  test account from env variables.

  ```
  ## Auth
  - Method: env
  - Login route: /login

  ## Test accounts
  - Credentials: mcp-secrets
  - Regular user: login from $QA_USER, password from $QA_PASS
  ```

  Put `QA_USER=...` and `QA_PASS=...` in `.claude/qa-secrets.env` and start
  the Playwright server with `--secrets .claude/qa-secrets.env`: the values
  never reach the model. `Credentials: env` reads them with `printenv`
  instead (CI), so they pass through the model once. An unset variable ends in `QA: BLOCKED`.
  Test accounts only. `Method: form` with `## Test accounts` reads as `env`.
- **`Method: none`**: no sign-in.

Not signed in after 5 minutes: `QA: BLOCKED`. Signed out mid-run: it waits
once more, then stops and keeps what it found. Checks that need a second
account or a signed-out state stay undecided.

## Safety

- **It reports, never repairs:** no code edits, installs or commits; it
  writes only under `qa-output/`.
- **On a non-local Base URL** (not `localhost`, `127.0.0.1`, `*.local`,
  `*.test`) it never deletes or bulk-changes data it did not create, and
  never pays, emails, publishes, invites or calls an external API that
  writes.
- **On any host** it never pays, messages a real address or submits to a
  third-party service, and never repeats a write. It tests up to the point
  of no return and marks the check `[~]`. `Remote writes:` in CONTEXT.md
  lists what it may do.
- **One site:** it stays on the app's origin; if a link takes it elsewhere,
  it goes back and the check is undecided. Your identity provider during
  sign-in is the one exception.
- **No made-up bugs:** every Expected cites a source the checker re-reads,
  and what it could not reproduce or what is the environment is `[~]`.

## context/CONTEXT.md

`/qa:init` drafts it from your repo, leaving a `TODO:` only for the Base
URL. `CONTEXT.md.example` has every option:
- `## App`: Base URL, Browser, Start command, an optional `Checks:` command
  (lint, types, unit tests) run once before the browser, Remote writes;
- `## Specs`: the documents that state behaviour;
- `## Auth` and `## Test accounts`, as above;
- `## Data reset`, `## Out of scope`, `## Known quirks`.

Other sections are ignored, so a richer CONTEXT.md from another tool works.

## Measured

In a private lab: a fixture app with seeded defects, every finding
adjudicated by hand, counts summed over a cell's runs.

The first single-stage version against the five-agent pipeline it replaced:

| scenario | five-agent pipeline | manual-qa, first version |
| --- | --- | --- |
| blind task, 5 planted defects | 9/10, $4.13, 15 min a run | 15/15, $0.42, 1.5 min |
| 5 subtle defects in a refactor | 49/55, $3.66, 11.5 min | 15/15, $0.68, 2.2 min |
| feature audit, no diff | 31/40, $12.76, 48 min (latest: 15/15, $6.45-8.05) | 11/15, $0.57, 1.9 min |
| false alarms, clean runs | 1 in 15 | 1 in 11 |

A plain Claude session also found 11/15 on that audit. The three-stage
version, three runs a cell:

| scenario | 2026-10-06 | 0.8.0, 2026-10-19 | plain Claude session | Claude Code `/verify`, 2026-11-16 |
| --- | --- | --- | --- | --- |
| blind task, 5 planted defects | 15/15, no false alarm, ~$0.95 | 15/15, no false alarm, $0.87-1.05 | - | 15/15, no false alarm, $1.57-1.93 |
| clean run, nothing planted | 0 findings in 2 runs | 1 real unplanted focus issue in 2 | - | a documented non-defect flagged in 2 of 2, $1.16-1.82 |
| feature audit, subtle set | 14/15, no false alarm, $1.00-1.16 | 15/15, no false alarm, $0.95-1.15 | 12/15, $0.83-1.40 | 12/15, no false alarm, $1.05-1.58 |

`/verify` is the bundled skill (Claude Code 2.1.325) run as `/verify <the
same task>`, on the session's default model (Fable 5.2), so it is the
default each user gets, not a same-model comparison. On a change with
stated behaviour it finds what manual-qa finds, at about the same price:
0.9.1 the same day cost $1.42-1.62 a blind-task run (14/15, no false
alarm), as `/qa:run`'s own thread now also runs on Fable 5.2. manual-qa's
edge there is the gate: no PASS with warnings attached. On the feature audit it never tried the create form's
500-character boundary, which the planner plans for any area that has
one.

Three runs a cell cannot settle a two- or three-bug gap. In the 0.8.0 runs
the double-submit check never fired and 7 of 36 findings had a screenshot.
Chrome is not measured in the lab. There is no adjudicated real-repository
data yet.

## Developing

Keep it small: a check, rule or mode is added when a run shows it missing.
See `CLAUDE.md`. `.github/workflows/checks.yml` enforces the prompt size
limits, the version bump and the CHANGELOG line on every pull request.
