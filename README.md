# manual-qa

Manual QA for web apps, done by Claude Code in a real browser. You say what
you changed, or paste a ticket; it plans the checks a careful tester would
run, clicks through your app, has every result re-read by a second agent,
and answers with one line: `QA: PASS`, `QA: FAIL`, `QA: BLOCKED` or
`QA: SKIPPED`, with paste-ready bug reports behind it.

The browser is the [Playwright MCP server](https://github.com/microsoft/playwright-mcp)
by default, or your own Chrome through [Claude in Chrome](https://claude.com/chrome).
manual-qa itself is two slash commands and three subagents, about 39KB of
markdown prompts, with no scripts or dependencies.

New here? Start with the step-by-step [user guide](docs/GUIDE.md). This
README explains how it works and is the full reference.

- [Commands](#commands)
- [How a run works](#how-a-run-works)
  - [1. qa-planner: the test design](#1-qa-planner-the-test-design)
  - [2. qa-runner: the browser](#2-qa-runner-the-browser)
  - [3. qa-checker: the second reader](#3-qa-checker-the-second-reader)
  - [How a run ends](#how-a-run-ends)
- [What you get](#what-you-get)
- [After a Jira ticket](#after-a-jira-ticket)
- [On every pull request](#on-every-pull-request)
- [Install](#install)
- [Choosing the browser](#choosing-the-browser)
- [Signing in](#signing-in)
- [context/CONTEXT.md](#contextcontextmd)
- [What it will not do](#what-it-will-not-do)
- [Measured](#measured)

## Commands

```
/qa:run <what you just changed>           after a coding task - the main use
/qa:run feature: <area>                   no diff: test an area against its spec
/qa:run explore: <charter>                exploratory session, no upfront plan
/qa:run PROJ-123                          read the ticket (gh, Jira or Linear) and test it
/qa:run task: re-check TC-02              re-run one finding from the last run
/qa:run task: re-check all                re-run the last plan, say what got fixed
/qa:init                                  draft or check context/CONTEXT.md
```

With the `install.sh` copy instead of the plugin, the commands are `/qa`
and `/qa-init`.

The first word picks the mode, and you can leave it out: text that
describes a change runs as `task:`, a bare area name runs as `feature:`,
and `/qa:run` with nothing after it asks what to test: your uncommitted
changes, the main flows, or what you type. Write `task:`, `feature:` or
`explore:` only when you want to be sure.

```mermaid
flowchart TD
    I["your input"] --> W{"starts with a mode word?"}
    W -- "task: / feature: / explore:" --> MW["that mode"]
    W -- "no" --> G{"what is it?"}
    G -- "describes a change or a ticket" --> T["task:"]
    G -- "empty, uncommitted changes" --> T
    G -- "just an area name" --> F["feature:"]
    G -- "empty, clean tree" --> B["QA: BLOCKED - say what to test"]
```

## How a run works

`/qa:run` runs three agents one after another, each in its own context. The
command itself only starts them and prints the last line; the agents hand
work to each other through files in `qa-output/latest/`.

```mermaid
flowchart TD
    U["/qa:run + your input"] --> PR["prepare the prompt:<br/>empty - asks what to test;<br/>only a ticket key or URL - reads the ticket"]
    PR --> P["Stage 1: qa-planner<br/>Opus, no browser"]
    P -- "QA: PLANNED" --> M{"explore:, or a session<br/>that cannot ask?"}
    P -- "QA: SKIPPED / QA: BLOCKED" --> END1["reply with that line, stop"]
    M -- "no" --> Q{"you read the plan:<br/>Run or Stop?"}
    Q -- "Stop" --> END2["stop"]
    Q -- "Run" --> R
    M -- "yes" --> R["Stage 2: qa-runner<br/>Sonnet, real browser"]
    R -- "QA: RAN" --> C["Stage 3: qa-checker<br/>Sonnet, no browser"]
    R -- "QA: BLOCKED" --> END1
    C --> V["reply: the QA line, Since last run,<br/>Bugs / Undecided / Passed"]
```

```mermaid
sequenceDiagram
    participant You as Your conversation
    participant P as qa-planner
    participant R as qa-runner
    participant C as qa-checker
    participant F as qa-output/latest/
    You->>P: your input
    P->>F: test-plan.md (checks, Expected, Source)
    P-->>You: QA: PLANNED - n checks for a criteria
    You->>R: run the plan
    R->>F: marks [x] [!] [~], findings.md, screenshots
    R-->>You: QA: RAN - n checks, k findings
    You->>C: check the run
    C->>F: removed.md, criteria results, verdict
    C-->>You: QA: PASS / FAIL / BLOCKED
```

Your conversation only ever sees those one-line replies. The diff, the page
snapshots and up to 120-180 browser calls stay inside the agents, so you
can run `/qa:run` at the end of a long coding conversation:
- it costs the same as in a fresh one, because nothing re-reads your
  conversation on every browser call;
- your conversation stays as it was;
- your model is not switched mid-conversation; the planner runs on Opus,
  the runner and the checker on Sonnet.

A plain Claude session plans, tests and judges in one head, and tests what
it noticed rather than what the ticket asked. Here the test design gets a
stronger model and a clean context, every criterion is covered on purpose,
and every result is checked by someone who did not make it.

### 1. qa-planner: the test design

Opus, no browser. It reads the task or ticket, its acceptance criteria, the
change and the specs, and writes `qa-output/latest/test-plan.md`. It never
opens the app.

```mermaid
flowchart TD
    S["read context/CONTEXT.md<br/>(no Base URL: QA: BLOCKED)"] --> MV["move the last run to qa-output/previous/"]
    MV --> RC{"re-check?"}
    RC -- "TC-02 or re-check all" --> OLD["copy those checks unchanged:<br/>same ids, Steps, Expected, Source"]
    RC -- "no" --> AC["acceptance criteria AC-1, AC-2...<br/>copied verbatim"]
    AC --> CH["the change: git diff<br/>(task: mode)"]
    CH --> PL["at most 12 checks:<br/>1-2 per criterion, then risky hunks<br/>no criterion covers"]
    PL --> Z{"task: with 0 checks?<br/>(only docs, CI, tests)"}
    Z -- "yes" --> SK["QA: SKIPPED - nothing a browser can show"]
    Z -- "no" --> OUT["test-plan.md<br/>QA: PLANNED"]
    OLD --> OUT
```

- **Every criterion is covered on purpose.** Each acceptance criterion gets
  one check for exactly what it says, and a second for its edge (a
  boundary, the empty or error case, the other route, after a reload) when
  the criterion's words, a spec or the old code say what the edge should
  do. A criterion a browser cannot see (a log line, a backend job) is
  marked `not testable`.
- **Every expectation has a source.** Each check has an exact `Expected`
  and a `Source`: a criterion (`AC-n`), the task text, a spec file and
  section, or the code before the change. No source, no check. The new
  code is what is under test, so it is never the source.
- **The diff aims the checks.** It points each criterion's checks at the
  code that implements it, and the free slots, at least 3 when the diff
  has them, go to risky hunks no criterion mentions: conditions, limits,
  defaults, sort and filter, state reset, validation, error and empty
  states. A test that now asserts less (a removed expectation, `.skip`)
  makes the code it guarded a lead. A criterion no hunk implements is
  still tested: a missing feature is the bug a diff cannot show.
- **Which code it tests.**

  ```mermaid
  flowchart LR
      G{"git status"} -- "uncommitted changes" --> WT["the working tree"]
      G -- "clean" --> B{"on the default branch?"}
      B -- "no" --> BR["the whole branch since it left main"]
      B -- "yes" --> L["the last 8 commits matching the ticket key,<br/>else the last commit"]
  ```

  Over about 600 changed lines, it reads in full only the files the
  criteria name or imply, and lists the rest as `not read: N files`.
- **`feature:`** takes the spec's rules for the area as its criteria, and
  adds a row per route (page) of the area from the router. A route no
  check opens is `not covered`, so a PASS never hides a page nobody
  visited. **`explore:`** writes no checks, only a charter and a budget of
  40 browser calls.
- **`QA: SKIPPED`.** A `task:` whose change and criteria hold nothing a
  browser can show (only docs, CI config, or tests that assert no less)
  gets 0 checks and ends here, before any browser opens.

For `task:` and `feature:`, `/qa:run` then opens the plan and asks Run /
Stop, so you can read or edit it first; an expected result you change
takes `Source: user`, which the later stages treat as final. `explore:`,
and a session that cannot ask (`claude -p`, CI), go straight on.

### 2. qa-runner: the browser

Sonnet, with the browser. It runs the plan and files the bugs it can prove.
It never changes a check's `Expected` or `Source`.

```mermaid
flowchart TD
    S["setup: Browser from CONTEXT.md,<br/>app answering? else Start command"] --> CK["Checks: command, once<br/>(lint, types, unit tests)"]
    CK --> SI["sign in<br/>(manual, sso, env or none)"]
    SI --> LK["look first: walk up to 3 flows once,<br/>no writes; Facts, focus, 800px render"]
    LK --> AD["fit each check's Steps to the real page"]
    AD --> RUN["run each check within the budget:<br/>25 calls + 8 per check"]
    RUN --> MK{"result"}
    MK -- "Expected seen" --> PX["[x] + PASS: action -> value read"]
    MK -- "mismatch" --> GATE{"the bug gate"}
    MK -- "cannot tell" --> UN["[~] + the reason"]
    GATE -- "all 5 hold" --> BUG["[!] + a block in findings.md<br/>+ a screenshot"]
    GATE -- "any fails" --> UN
```

**The bug gate.** A mismatch becomes `[!]` only when all five hold;
otherwise it is `[~]` with the reason:
1. The expectation follows from the literal words of its source. If those
   words also allow a reading under which the app is right, it is
   `[~] ambiguous`.
2. Reproduced a second time from a fresh navigation, with the value
   recorded both times.
3. Not the environment: the app is up, the account fits, the seed data is
   there, no stale ref or tool error, not just slow.
4. Seen in the UI as a user would see it, not inferred from code.
5. Not in `## Out of scope` or `## Known quirks`.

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

**Safe by default.** On a Base URL that is not
`localhost`/`127.0.0.1`/`*.local`/`*.test`, the runner never:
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

### 3. qa-checker: the second reader

Sonnet, no browser. It did not see the run, so it trusts only what the
files and the sources show. It can remove a finding or demote a pass; it
never adds a finding or turns `[~]` into `[!]`.

```mermaid
flowchart TD
    F["each finding in findings.md"] --> F1{"its source's words support it,<br/>no reading where the app is right?"}
    F1 -- "no" --> RM["move to removed.md with the reason;<br/>its check becomes [~]"]
    F1 -- "yes" --> F2{"Actual is what was seen,<br/>Reproduced 2/2?"}
    F2 -- "no" --> RM
    F2 -- "yes" --> F3{"not a known quirk,<br/>not out of scope,<br/>not a duplicate?"}
    F3 -- "no" --> RM
    F3 -- "yes" --> KEEP["kept: severity and form fixed"]
    P["each [x] in the plan"] --> P1{"its PASS line shows<br/>the Expected value?"}
    P1 -- "no" --> DM["[~] pass not shown"]
    P1 -- "yes" --> PK["stays [x]"]
    KEEP --> AC["fill the criteria table:<br/>passed, failed, undecided,<br/>not testable, not covered"]
    RM --> AC
    DM --> AC
    PK --> AC
    AC --> SL["Since last run:<br/>fixed, still failing, new"]
    SL --> VD["the verdict"]
```

**Since last run.** When a check of this run matches one in
`qa-output/previous/` by id and by its re-check line or expected result
(always the case after `task: re-check all`), the checker compares them:

| last run | this run | reported as |
| --- | --- | --- |
| `[!]` | `[x]` | fixed |
| `[!]` | `[!]` | still failing |
| anything else | `[!]` | new |

`/qa:run` prints that as a second line under the verdict:
`Since last run: fixed TC-02; still failing none; new TC-05`. Nothing
paired, no line.

### How a run ends

```mermaid
flowchart TD
    P["qa-planner"] -- "nothing a browser can show" --> SK["QA: SKIPPED"]
    P -- "no CONTEXT.md, no Base URL,<br/>nothing to test" --> BL["QA: BLOCKED"]
    R["qa-runner"] -- "no browser, app down,<br/>not signed in in 5 minutes" --> BL
    C["qa-checker"] --> K{"bugs left in findings.md?"}
    K -- "yes" --> FA["QA: FAIL - n checks, k bugs"]
    K -- "no" --> X{"any check [x]?"}
    X -- "no" --> BN["QA: BLOCKED - nothing verified"]
    X -- "yes" --> PA["QA: PASS - n checks, 0 bugs"]
```

It never says PASS when nothing was verified. The line also counts the
undecided checks and the criteria not covered when there are any, and,
when a Chrome run had to stop part-way, what to do.

## What you get

Everything is in `qa-output/latest/`; the run before is kept in
`qa-output/previous/`. Copy a run's files elsewhere if you want to keep
more than two.

- `test-plan.md` - the acceptance criteria table with each criterion's
  result, then the checks, marked `[x]` passed (with the value read),
  `[!]` bug or `[~]` undecided (with the reason), and a `Not covered:`
  line;
- `findings.md` - one paste-ready bug report per finding: severity, steps,
  expected with its source, actual, evidence, the two reproductions, a
  screenshot (`qa-output/latest/<id>.png`), and in `task:` mode the
  suspected line;
- `removed.md` - the findings the checker took out, each with its reason.

In your conversation, `/qa:run` replies with the `QA:` line, the
`Since last run:` line if there is one, and the checks grouped under
**Bugs**, **Undecided** and **Passed**, then opens `findings.md` on a FAIL
or the plan otherwise.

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

**Each acceptance criterion is tested in the browser, black-box,** as
[qa-planner](#1-qa-planner-the-test-design) describes: one check for what
it says, a second for its edge when something fixes the edge's result. Ask
for more with `checks per criterion: 3` anywhere in the input; it plans as
many as have a source and notes any shortfall in the criterion's row.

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

**Put the ticket key in your commit messages.** On `main` with nothing
uncommitted, the planner tests the recent commits whose messages match it.

**Small and big tickets.** One run plans at most 12 checks, with a browser
budget of 25 calls plus 8 per check. That covers about 4-9 criteria,
depending on how many have an edge, with 3 slots kept for the diff. With
more, the later criteria get 1 check each; beyond that their rows say
`not covered` and the reply counts them, so run `/qa:run` again with just those
criteria.

## On every pull request

In `claude -p`, `/qa:run` skips the Run / Stop question and goes straight
on, so it works as a PR check. The [guide](docs/GUIDE.md#on-every-pull-request-github-actions)
has a GitHub Actions workflow to copy into your app's repository as
`.github/workflows/qa.yml`. It is not part of the plugin: you add it, and
you choose when it runs.

```mermaid
flowchart TD
    E["PR opened, pushed to,<br/>or marked ready"] --> D{"a draft, or from a fork?"}
    D -- "yes" --> N["no run"]
    D -- "no" --> CO["check out the PR branch with its history,<br/>and manual-qa into .qa-plugin"]
    CO --> IN["install your app's dependencies,<br/>Claude Code and headless Playwright"]
    IN --> RUN["claude -p '/qa:run task: PR title + description'<br/>the app runs on localhost from its Start command"]
    RUN --> CM["the reply is posted as a PR comment;<br/>qa-output/latest/ is uploaded as an artifact"]
    CM --> V{"QA line"}
    V -- "PASS or SKIPPED" --> G["check green"]
    V -- "FAIL or BLOCKED" --> RD["check red"]
```

- **The PR description is the ticket.** Its acceptance criteria become the
  checks, and the branch's diff against `main` is the change. A PR with
  concrete criteria gets sharp checks; one titled "fix stuff" gets few.
- **Docs-only PRs are cheap.** A PR that changes only docs, CI config or
  tests that assert no less ends in `QA: SKIPPED` after the planner, with
  no browser opened.
- **What it needs:** `context/CONTEXT.md` committed with a `Start command`
  and a local Base URL; `Method: env` with test-account secrets if the app
  has sign-in; the `ANTHROPIC_API_KEY` secret. CI always uses Playwright,
  never Chrome.

The guide covers the secrets, the cost (about $1 a run on the lab's
fixture app) and how to let `BLOCKED` pass.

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
not because it might help. See `CLAUDE.md`. The repository's own
`.github/workflows/checks.yml` enforces the prompt size limits, the plugin
version bump and the CHANGELOG line on every pull request.
