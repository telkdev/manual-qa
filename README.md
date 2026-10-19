# manual-qa

Manual QA for web apps, done by Claude Code in a real browser: the
[Playwright MCP server](https://github.com/microsoft/playwright-mcp) by
default, or [Claude in Chrome](https://claude.com/chrome). It comes as two
slash commands and three subagents, about 35KB of prompt in all, with no
scripts or dependencies.

New here? Start with the step-by-step [user guide](docs/GUIDE.md). This
README is the full reference.

```
/qa:run <what you just changed>           after a coding task - the main use
/qa:run feature: <area>                   no diff: test an area against its spec
/qa:run explore: <charter>                exploratory session, no upfront plan
/qa:run PROJ-123                          read the ticket (gh, Jira or Linear) and test it
/qa:run task: re-check TC-02              re-run one finding from the last run
/qa:run task: re-check all                re-run the last plan, say what got fixed
/qa:init                              draft or check context/CONTEXT.md
```

One command does all of it. The first word picks the mode, and you can
leave it out: text that describes a change runs as `task:`, a bare area
name runs as `feature:`, and `/qa:run` with nothing after it asks what to
test: your uncommitted changes, the main flows, or what you type. Write `task:`, `feature:` or `explore:` only when you
want to be sure.

A run has three stages, each in its own context:

1. **`qa-planner`** (Opus, no browser) is the test designer. It reads the
   ticket or task, its acceptance criteria, the change (`git diff`) and the
   specs, and writes the plan: every acceptance criterion gets its own
   checks - one for what it states, and one for its edge when something
   fixes the edge's result - and the free slots go to risky changes no
   criterion covers. Every check has an
   exact expected result and a source: the criterion, a spec, or the code
   before the change. For `task:` and `feature:`, `/qa:run` then stops and asks
   Run / Stop, so you can read or edit `qa-output/latest/test-plan.md`
   first; an expected result you change takes `Source: user`. `explore:`,
   and a session that cannot ask (`claude -p`), run straight on.
2. **`qa-runner`** (Sonnet, browser) is the tester. It walks the affected
   flows once without writing anything, fits each check's steps to the real
   page, and runs the plan. It never changes what a check expects. It files
   a bug only when it reproduced it twice, recording the value both times,
   and ruled out the environment.
3. **`qa-checker`** (Sonnet, no browser) is a second reader. It opens every
   source a finding cites and moves the finding to `removed.md`, with the
   reason, if the source's words do not support it or allow a reading under
   which the app is right. It demotes every pass that does not show the
   value it read, marks each acceptance criterion passed, failed, undecided
   or not covered, and gives the verdict. It never says PASS when nothing
   was verified.

A plain Claude session plans, tests and judges in one head, and tests what
it noticed rather than what the ticket asked. Here the test design gets a
stronger model and a clean context, every criterion is covered on purpose,
and every result is checked by someone who did not make it.

**Breaks that need no spec.** Most expectations must cite the task, a spec
or the old code. Five kinds of break anyone can point at are filed without
one, each as S3 unless it blocks a flow. In the lab, the older pipeline
found the last three in bugs nobody planted (in 7, 4 and 5 runs); the first
manual-qa version and a plain Claude session found none of them:
- a crash: a blank page, an error screen or a dead control, with the error
  or 5xx behind it;
- focus lost: after a view change inside the page (no new page load),
  focus is left on the page body, so a keyboard or screen-reader user is
  dropped at the top;
- rendering: text or a control cut off mid-word, overlapped or unreadable
  in a screenshot at 800px wide, seen in two fresh loads (Playwright only;
  an ellipsis is not a cut);
- a message the screen itself proves false, such as an empty list told
  to "clear the filters" nobody set;
- a double submit: one double-click on a create form's submit makes two
  records. Tried once per run on a form the change or area touches, only
  on a local host or a form `Remote writes:` lists.

These are filed only on views the change or the area touches, at most one
of each kind per run. A long-standing one you accept goes under
`## Known quirks`, and it is not reported again.

The output is two files:

- `qa-output/latest/test-plan.md` - the acceptance criteria table with each
  criterion's result, then the checks, marked `[x]` passed (with the value
  read), `[!]` bug or `[~]` undecided (with the reason), and a
  `Not covered:` line;
- `qa-output/latest/findings.md` - one paste-ready bug report per finding:
  severity, steps, expected with its source, actual, evidence, a screenshot
  (`qa-output/latest/<id>.png`), and in `task:` mode the suspected line.

In `feature:` mode the plan's table also gets a row per route (page) of the
area, from the router. A route no check opens is `not covered`, so a
PASS never hides a page nobody visited.

The reply is one line: `QA: PASS`, `QA: FAIL` or `QA: BLOCKED`, with the
number of undecided checks and of criteria not covered when there are any,
and what to do when a Chrome run had to stop part-way. The previous run is kept in `qa-output/previous/`.
When checks of this run match the last run's by id and expected result
(always after `task: re-check all`), a second line says
`Since last run: fixed ...; still failing ...; new ...`. A `task:` whose
change and criteria hold nothing a browser can show (only docs, CI config
or tests) ends in `QA: SKIPPED` before any browser opens. It runs in CI
too: the [guide](docs/GUIDE.md#on-every-pull-request-github-actions) has a
GitHub Actions workflow that tests every pull request against its
description.
Findings the checker took out are in `qa-output/latest/removed.md`.

**`/qa:run` runs in its own contexts.** The command only starts the three
agents and prints the last one's line. The diff, the snapshots and up to
120-180 browser calls stay in the agents' contexts, so you can run `/qa:run` at the end
of a long coding conversation:
- it costs the same as in a fresh one, because nothing re-reads your
  conversation on every browser call;
- your conversation stays as it was;
- your model is not switched mid-conversation; the planner runs on Opus,
  the runner and the checker on Sonnet.

**Safe by default.** On a Base URL that is not
`localhost`/`127.0.0.1`/`*.local`/`*.test`, `/qa:run` never:
- deletes or bulk-changes data it did not create, a data reset included;
- pays, emails, publishes, invites or calls an external API that writes.

On any host, it never pays, messages a real address or submits to a
third-party service (a form service, webhook, CRM, mail or payment
provider), and never repeats a write that happened. The app's own API is
not a third party, even on another port or subdomain. It tests up to the
point of no return and marks the check `[~]` instead. `Remote writes:` in
CONTEXT.md lists what it may do.

With either browser it stays on the app's own site. After anything that
can navigate, it checks where it landed; if it left, it goes straight back
and that check is undecided. Your identity provider, while you sign in, is
the one exception.

## After a Jira ticket

`/qa:run PROJ-123` or `/qa:run <issue URL>`, with no criteria after it,
reads the ticket first: GitHub issues through `gh`, Jira and Linear through
a connector you have connected. It is read-only and adds the title,
description and acceptance criteria to your prompt. Without such a tool,
paste the ticket after `/qa:run`: its key, summary and acceptance criteria.

```
/qa:run PROJ-123 Export the task list as CSV.
Acceptance criteria:
- The Export button downloads tasks.csv with the columns Title, Status, Due.
- Filters on the list apply to the export.
- An empty list exports only the header row.
```

**Each acceptance criterion is tested in the browser, black-box.** The
planner numbers them AC-1, AC-2... and gives each one check for exactly
what it says. It adds a second for the criterion's edge (a boundary, the
empty or error case, the other route, after a reload) when the criterion's
words, a spec or the old code say what the edge should do - an edge nothing
pins down would only end as "ambiguous". Ask for more with
`checks per criterion: 3` anywhere in the input; it plans as many as have a
source and notes any shortfall in the criterion's row. A criterion a browser
cannot see (a log line, a backend job) is marked `not testable`, and is not
counted as uncovered.

The diff is used to aim those checks at the code that implements each
criterion, and the free slots, at least 3 when the diff has them, go to
risky changes no criterion mentions. A criterion the diff does not implement is still tested: a
missing feature is the bug a diff cannot show.

The plan starts with a table, which the checker fills in at the end:

```
| AC   | Criterion (verbatim)                               | Checks       | Result         |
| AC-1 | The Export button downloads tasks.csv with ...     | TC-01, TC-02 | passed         |
| AC-2 | Filters on the list apply to the export.           | TC-03, TC-04 | failed (TC-04) |
| AC-3 | An empty list exports only the header row.         | TC-05        | passed         |
```

**The ticket's words are what bugs are measured against.** The checker
holds each finding to them. Concrete criteria ("downloads tasks.csv with
three columns") give sharp checks. A vague ticket ("improve export") gives
few `[!]` and more `[~] ambiguous`. That is on purpose: it will not invent
what the ticket did not say.

**Which code it tests:**
- Uncommitted changes, if there are any.
- Everything committed, on a branch: the whole branch since it left the
  default branch (`main`), however many commits.
- Everything committed, on `main`: the recent commits whose messages match
  the ticket, looking back 8 commits; with no match, the last commit. Put
  the Jira key in your commit messages.

**Small and big tickets.** One run plans at most 12 checks, with a browser
budget of 25 calls plus 8 per check. That covers about 4-9 criteria,
depending on how many have an edge, with 3 slots kept for the diff. With
more, the later criteria get 1 check each; beyond that their rows say
`not covered` and the reply counts them, so run `/qa:run` again with just those
criteria. Over about 600 changed lines, the
planner reads in full only the files the criteria name or imply, and lists
the rest as `not read: N files`.

Each run replaces `qa-output/latest/` and keeps the one before in
`qa-output/previous/`. Copy a run's files elsewhere if you want to keep
more than two.

## Install

Two ways, the same five files either way. Pick by the machine:

| | Your own PC: the plugin | A locked-down PC: `install.sh` |
| --- | --- | --- |
| commands | `/qa:run`, `/qa:init` | `/qa`, `/qa-init` |
| installed | once, for every project | once, for every project (`--global`) |
| update | `git pull`, `claude plugin update`, restart | `git pull`, run the script again |
| needs | plugins and a local marketplace allowed | `sh` only |

Neither runs code of its own: the plugin and the copied files are markdown
prompts and JSON. What runs is the browser you pick: Playwright is
`npx @playwright/mcp@0.0.79` (Node, a package from npm, a browser download
on first use); `Browser: chrome` needs only the Claude in Chrome extension.
On a locked-down PC, ask IT about that, not about manual-qa.

### Your own PC: the plugin

manual-qa is a Claude Code plugin named `qa`, and this repository is its
own marketplace, so a local clone is all you need:

```
git clone https://github.com/telkdev/manual-qa ~/manual-qa
claude plugin marketplace add ~/manual-qa
claude plugin install qa@manual-qa
claude mcp add --scope user playwright -- npx @playwright/mcp@0.0.79 --isolated
```

Restart Claude Code. Every project now has `/qa:run`, `/qa:init` and the
`qa-planner`, `qa-runner` and `qa-checker` agents. The last line registers
the browser once for all projects; skip it for `Browser: chrome`, or if
`claude mcp list` already shows `playwright`. Nothing is copied into a
project: its first `/qa:init` writes `context/CONTEXT.md` and adds
`qa-output/` and `.playwright-mcp/` to its `.gitignore`.
`CONTEXT.md.example` in this repository has every option.

Claude Code installs a copy of the plugin, not the clone itself. To
update: `git pull` in the clone, then
`claude plugin marketplace update manual-qa` and
`claude plugin update qa@manual-qa`, and restart Claude Code. The update
only happens when `version` in `.claude-plugin/plugin.json` went up.
To have it in some projects only, install with `--scope local` (just you)
or `--scope project` (offered to the team through `.claude/settings.json`;
they need the marketplace too) from inside each project.

### A locked-down PC: `install.sh`

No plugin or marketplace settings, nothing fetched but the clone, and you
can read every file before it is copied:

```
git clone https://github.com/telkdev/manual-qa ~/manual-qa
sh ~/manual-qa/install.sh --global
```

It first asks which browser you will use (or pass
`--browser chrome|playwright` before `--global`; without a terminal it
takes playwright). Then it copies the commands as `/qa` and `/qa-init` into
`~/.claude/commands/` and the three agents into `~/.claude/agents/`, so
every project on the PC has them, and touches no project. Each project
still needs its own `context/CONTEXT.md`: run `/qa-init` there once. For
playwright it prints the `claude mcp add` line to run; for chrome it sets
up no server, so `npx` never runs and nothing is downloaded.

To update: `git pull`, then the same command again; your
`context/CONTEXT.md` is never touched. To pin a version IT reviewed,
`git checkout` a tag or commit before running it. To remove: delete
`~/.claude/commands/qa.md`, `qa-init.md` and `~/.claude/agents/qa-*.md`.

**Into one project only.** `sh ~/manual-qa/install.sh /path/to/project`
copies the same files into that project's `.claude/`, adds
`context/CONTEXT.md.example` and `qa-output/` to its `.gitignore`, and for
playwright adds `.playwright-mcp/` there and registers Playwright in its
`.mcp.json`. A project copy wins over the global one in that project.

### Leaving no traces

manual-qa itself sends nothing anywhere and keeps no logs: it is markdown
prompts, and `install.sh` only copies files. What can leave traces on a
machine is the rest of the stack. For a PC where nothing should stay
behind:

1. **Chrome, chosen up front.** `sh ~/manual-qa/install.sh --browser chrome --global`.
   No Playwright: no `npx`, no npm cache or logs (`~/.npm/`), no browser
   download, no `.playwright-mcp/` screenshots. Set up the testing Chrome
   profile as in "Claude in Chrome" below.
2. **Nothing in the project.** `--global`, the default above, leaves the
   project as it is. Or copy them yourself: `commands/run.md` as `qa.md`,
   `commands/init.md` as `qa-init.md`, and `agents/*.md`. Or load the
   plugin for one session only, without installing it:
   `claude --plugin-dir ~/manual-qa` (commands `/qa:run`, `/qa:init`).
3. **No `.gitignore` change.** `/qa-init` adds its lines to `.gitignore`.
   Instead, write `context/CONTEXT.md` by hand from `CONTEXT.md.example`,
   and keep it and the run output out of git locally:
   `printf 'context/\nqa-output/\n' >> .git/info/exclude`.
4. **No Claude Code telemetry.** In `~/.claude/settings.json`:
   ```json
   { "env": { "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC": "1" },
     "cleanupPeriodDays": 1 }
   ```
   The variable turns off telemetry, error reports and other non-essential
   traffic; `cleanupPeriodDays` shortens how long session transcripts stay
   in `~/.claude/projects/`. A policy your IT manages may override both.
5. **After the run.** Delete `qa-output/` (the plan, findings and
   screenshots) and the project's folder under `~/.claude/projects/`
   (the transcripts). To remove manual-qa: the five files from step 2 and
   `~/manual-qa`.

What stays: the pages, screenshots and diff the agents read are sent to
the Anthropic API, as in any Claude Code session, under the terms of the
account you use (an Enterprise or organization account follows your
company's agreement with Anthropic).

If the project still has the older five-agent qa pipeline, which used the
same `/qa` and `/qa-init` names, the installer replaces those two files and
prints the command that removes the rest; it deletes nothing itself.

## Choosing the browser

The first `/qa:init` asks which browser to use and writes it as `Browser:`
in CONTEXT.md. To switch later, edit that line.

| | `playwright` (default) | `chrome` |
| --- | --- | --- |
| browser | a fresh, isolated profile every session | your real Chrome, through the extension |
| sign-in | you sign in in its window, once per Claude Code session, or a test account from env | uses the session already signed in, or you sign in in its tab |
| your cookies | never seen | used, never read, cleared or changed |
| measured in the lab | yes | no - the lab cannot drive Chrome; one working run reported by hand |

### Playwright MCP

Pinned to `@playwright/mcp@0.0.79`, the version these commands were
measured with. The `claude mcp add` line above writes this entry (`install.sh` writes the same into `.mcp.json`):

```json
"playwright": { "command": "npx", "args": ["@playwright/mcp@0.0.79", "--isolated"] }
```

`--isolated` keeps the browser profile in memory for one Claude Code
session: `/qa:run` runs in that session share its sign-in and cookies, and a
new session starts clean. The window is visible, because you sign in there
yourself (see "Signing in" below). If something is wrong, `/qa:run` says so in its one
line before it does anything else, for example when the server is missing.

| situation | change |
| --- | --- |
| the app has no sign-in (`Method: none`) and you do not want the window | add `"--headless"` |
| the server reports a missing browser | run what its message says (e.g. `npx @playwright/mcp@0.0.79 install-browser chrome-for-testing`), or add `"--browser", "chromium"` (what the lab used) |
| a container with a browser you cannot download | add `"--executable-path", "/path/to/chrome"` |
| a URL the browser must never request (production) | add `"--blocked-origins", "https://prod.example.com"` - a guard against mistakes, not a security boundary |

### Claude in Chrome

`/qa:run` drives your real Chrome, so it is held tighter than Playwright:
- **One site**, as with Playwright: it navigates only to the Base URL's
  origin (scheme, host and port), `explore:` included. After any click, Enter or back that can
  navigate, it checks where it landed before doing anything else. If a
  link or redirect took it elsewhere, it goes straight back and that check
  is undecided. The one exception is your identity provider while signing
  in with SSO. The extension's site permission (step 2 below) stops it
  acting on any other site, but pages still load: do not add your identity
  provider there; you answer anything it asks.
- **Your session and cookies are left alone.** It never types a password,
  signs out, switches account, clears cookies or storage, or changes
  account settings. Its page reads never touch `document.cookie` or
  storage. A check that needs a signed-out, first-visit or second-account
  state is skipped with `needs a fresh profile`.
- **One tab, one profile.** It opens its own tab, uses only that one, and
  closes it on every exit. A tab the app opens during a check is closed
  again. It will not start unless the extension is connected in exactly one
  Chrome browser. It uses a short list of the extension's
  tools: no keyboard shortcuts, window resizing, recording or uploads.
- **Clean evidence.** It clears the console and network logs before each
  check's key action, so nothing carries over from the previous check.
  Evidence that may come from one of your extensions is marked as seen in
  your profile.

Set it up once:
1. Make a Chrome profile used only for testing, install the extension
   there, and sign in to your app in it.
2. In the extension's site permissions, allow only your app's site. This is
   the hard limit; the rule in the agent is the second one.
3. Keep the extension connected in that profile only.
4. Stay at the screen while `/qa:run` runs. If a native `alert`/`confirm`
   dialog opens, the run keeps what it found so far and the reply tells you
   to dismiss the dialog.

## Signing in

The first `/qa:init` asks how you sign in, as a choice: by hand, through
SSO, or with a test account from env variables. `/qa:run` never types a real
password or one-time code other than the test account you named, and
CONTEXT.md holds variable names, never values. When you sign in yourself,
`/qa:run` tells you which account before the browser opens, from the ticket
("sign in as an admin when the browser opens"). `## Auth` in CONTEXT.md
says how:

- **`Method: manual`** (the default). `/qa:run` opens the app. If you are not
  signed in, it goes to the login page and waits up to 5 minutes while you
  sign in in its browser window (Chrome: its tab). While it waits it reads
  only the page address: it takes no page snapshot that could hold what you
  type. A Playwright session lasts until you close Claude Code, so you sign
  in once, not every run.
- **`Method: sso`**. The same, but `/qa:run` clicks the SSO button for you. Your
  identity provider, and any page it sends you on to (an MFA prompt, a
  federated provider), is part of the sign-in: `/qa:run` clicks and types nothing there,
  never navigates away from it, and after the first page reads only the
  address. If your provider session is still live, it comes straight back;
  if not, you sign in at the provider. For example:

  ```
  ## Auth
  - Method: sso
  - Login route: /login
  - SSO button: Sign in with Okta
  - Identity provider: https://company.okta.com
  - Signed in when: Jane Doe
  ```

  Every line but `Method` is optional. `Login route` is where the sign-in
  starts; leave it out if it starts on the app's first page. `SSO button` is
  the label of the control that starts it; leave it out if the app
  redirects by itself. `Identity provider` is the origin your login goes
  through. `Signed in when` is a text signed-in pages show without
  opening a menu, like your name in the header (a "Sign out" inside a
  closed user menu is not on the page). Without it, `/qa:run` counts you as
  signed in when the page shows no login form, sign-in link or SSO
  button. With Chrome and a provider session in
  your testing profile, SSO often needs nothing from you.
- **`Method: env`** (Playwright only; with Chrome it works as manual).
  `/qa:run` signs in by itself: it fills the login form once with the test
  account under `## Test accounts` that fits the ticket's role (else the
  first), and needs no window, so `--headless` is fine. For example:

  ```
  ## Auth
  - Method: env
  - Login route: /login

  ## Test accounts
  - Credentials: env
  - Regular user: login from $QA_USER, password from $QA_PASS
  - Admin: login from $QA_ADMIN, password from $QA_ADMIN_PASS
  ```

  Set the values under `"env"` in `.claude/settings.local.json` (not
  committed), then restart Claude Code. With `Credentials: env`, `/qa:run`
  reads each with `printenv`, so the value passes through the model;
  with `Credentials: mcp-secrets`, start the Playwright server with
  `--secrets <file>` holding the same names, and the values never reach
  the model. An unset variable stops the run with `QA: BLOCKED`; `/qa:run`
  never looks for a value anywhere else. Use test accounts only. A
  `Method: form` with a `## Test accounts` section, as older files and
  mq's demo have, is read as `env`.
- **`Method: none`**. No sign-in.

Not signed in after 5 minutes, the run stops with `QA: BLOCKED` and says
why. If you are signed in as an account that plainly does not fit the
ticket's role, `/qa:run` waits for you to switch. If you get signed out mid-run,
it waits once more; still signed out, it stops, keeps what it found, and
tells you to sign in again. Checks that need a second account are left
undecided: run `/qa:run` again with a ticket that names that account, and
switch to it when asked. Checks that need a signed-out state or a first
visit stay undecided.

## context/CONTEXT.md

`/qa:init` drafts it from your repo. On a first run it leaves a `TODO:` only
for the base URL, which `/qa:run` cannot run without, and writes `none` for
every optional section. It
holds:
- base URL, browser and start command;
- an optional `Checks:` command (lint, types, unit tests), run once before
  the browser;
- the spec documents;
- how you sign in: `manual`, `sso` (with the SSO button and the identity
  provider, which it finds in your code), `env` (variable names under
  `## Test accounts`, never values) or `none`;
- a data-reset command, out-of-scope areas and known quirks.

`/qa:run` reads those sections and ignores everything else, so a richer
CONTEXT.md from another tool works as is. A `Driver: claude-in-chrome`
line from mq is read as `Browser: chrome`.

## What it will not do

- **Fix anything.** It reports, it never repairs: no code edits, installs
  or commits. A defect whose fix is obvious is reported with the suspected
  line; fixing it is your call.
- **Report a mismatch against an expectation it made up.** Every expected
  result cites the task text, a spec, or the code before the change, and a
  second reader checks the citation.
- **Report what it could not reproduce, or what is the environment.** Those
  are marked `[~]` with the reason. A false alarm costs more trust than a
  miss.
- **Say PASS when nothing was tested.** A sign-in that did not happen, or
  a run where no check passed or failed, ends in `QA: BLOCKED`.

## Measured

The single-stage version was measured in a private lab repository against
the fuller five-agent pipeline it replaces. The lab had a fixture app with
seeded defects, and every finding was adjudicated by hand. Found counts are
totals over all runs of a cell.

| scenario | five-agent pipeline, all versions | manual-qa, first (lite) version |
| --- | --- | --- |
| a task written blind, 5 planted defects | 9/10 found, $4.13, 15 min a run | 15/15 found, $0.42, 1.5 min a run |
| 5 subtle defects inside a refactor diff | 49/55, $3.66, 11.5 min | 15/15, $0.68, 2.2 min |
| feature audit, no diff | 31/40, $12.76, 48 min (latest version: 15/15, $6.45-8.05) | 11/15, $0.57, 1.9 min |
| false alarms over all clean runs | 1 in 15 | 1 in 11 (lite and agent) |

The false-alarm rates cannot be told apart. The single-agent version that
followed ran on the blind task only: 10/10 in 2 runs at $0.18-0.25, and
0 false alarms at $0.14-0.19 in the 2 clean runs after the ambiguity rule.
On the feature audit, a plain Claude session with no special prompt also
found 11/15, for less.

The three-stage version (planner, runner, checker), three runs a cell:

| scenario | 2026-10-06 | 0.8.0, 2026-10-19 | plain Claude session |
| --- | --- | --- | --- |
| a task written blind, 5 planted defects | 15/15, no false alarm, about $0.95 a run | 15/15, no false alarm, $0.87-1.05 | - |
| clean run, nothing planted | 0 findings in 2 runs | 1 real unplanted focus issue in 2 runs | - |
| feature audit, subtle set | 14/15, no false alarm, $1.00-1.16 | 15/15, no false alarm, $0.95-1.15 | 12/15, $0.83-1.40 |

Three runs a cell is too few to call a two- or three-bug gap settled. In
the 0.8.0 runs the double-submit check was never tried and 7 of 36
findings came with a screenshot. Chrome is not measured in the lab; it has
one working run reported by hand. There is no adjudicated
real-repository data yet.

The pipeline is broader in a feature audit: it also reported minor focus,
narrow-viewport and empty-state issues. `feature:` stays inside the area
you name plus the form that creates its records, so name it wide or use
`explore:`.

## Developing

Keep it small. A check, rule or mode is added when a run shows it missing,
not because it might help. See `CLAUDE.md`.
