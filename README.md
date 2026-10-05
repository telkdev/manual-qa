# manual-qa

Manual QA for web apps, done by Claude Code in a real browser: the
[Playwright MCP server](https://github.com/microsoft/playwright-mcp) by
default, or [Claude in Chrome](https://claude.com/chrome). It comes as two
slash commands and two subagents, about 28KB of prompt in all, with no
scripts or dependencies.

```
/qa task: <what you just changed>     after a coding task - the main use
/qa feature: <area>                   no diff: test an area against its spec
/qa explore: <charter>                exploratory session, no upfront plan
/qa task: re-check TC-02              re-run one finding from the last run
/qa-init                              draft or check context/CONTEXT.md
```

A run has two stages:

1. **`qa-runner`** reads the change (`git diff`) or the spec. In `task:`
   and `feature:` it then looks first: it walks the affected flows once in
   the browser, without writing anything, to learn their shape. Then it plans up to 6-8 checks that are
   likely to break. Every check has a sourced expectation. It drives the app
   in a real browser, and files a bug only when it reproduced it twice,
   recording the value both times, and ruled out the environment.
2. **`qa-checker`** is a second reader with a fresh context and no
   browser. It opens every source a finding cites and moves the finding to
   `removed.md`, with the reason, if the source's words do not support it or
   allow a reading under which the app is right. It demotes every pass that
   does not show the value it read. Then it gives the verdict, and never
   says PASS when nothing was verified.

A plain Claude session can test as hard as the runner. It cannot check its
own reading with someone who did not make it. That is what the second stage
is for.

**Breaks that need no spec.** Most expectations must cite the task, a spec
or the old code. Four kinds of break anyone can point at are filed without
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
- a message the screen itself proves false, such as an empty account told
  to "clear the filters" it never set. Declare an empty account under
  `## Data states` and one check signs in as it.

These are filed only on views the change or the area touches, at most one
of each kind per run. A long-standing one you accept goes under
`## Known quirks`, and it is not reported again.

The output is two files:

- `qa-output/latest/test-plan.md` - the checks, marked `[x]` passed (with the
  value read), `[!]` bug or `[~]` undecided (with the reason), and a
  `Not covered:` line;
- `qa-output/latest/findings.md` - one paste-ready bug report per finding:
  severity, steps, expected with its source, actual, evidence, and in
  `task:` mode the suspected line.

The reply is one line: `QA: PASS`, `QA: FAIL` or `QA: BLOCKED`, with the
number of undecided checks when there are any, and what to do when a Chrome
run had to stop part-way. The previous run is kept in `qa-output/previous/`.
Findings the checker took out are in `qa-output/latest/removed.md`.

**`/qa` runs in its own contexts.** The command only starts the two agents
and prints the last one's line. The diff, the snapshots and the 60-90
browser calls stay in the agents' contexts, so you can run `/qa` at the end
of a long coding conversation:
- it costs the same as in a fresh one, because nothing re-reads your
  conversation on every browser call;
- your conversation stays as it was;
- your model is not switched mid-conversation; the agents run on Sonnet.

**Safe by default.** On a Base URL that is not
`localhost`/`127.0.0.1`/`*.local`/`*.test`, `/qa` never:
- deletes or bulk-changes data it did not create, a data reset included;
- pays, emails, publishes, invites or calls an external API that writes.

On any host, it never pays, messages a real address or submits to a
third-party service (a form service, webhook, CRM, mail or payment
provider), and never repeats a write that happened. The app's own API is
not a third party, even on another port or subdomain. It tests up to the point of no return and marks the check `[~]`
instead. `Remote writes:` in CONTEXT.md lists what it may do.

**Large diffs.** Over about 600 changed lines it reads in full only the
files the task names or implies, and lists the rest as `not read: N files`
in the plan header.

## Install

```
git clone https://github.com/telkdev/manual-qa
sh manual-qa/install.sh /path/to/your/project
```

The installer:
- copies the two commands into `.claude/commands/` and the `qa-runner` and
  `qa-checker` agents into `.claude/agents/`;
- adds a 2KB `context/CONTEXT.md.example`;
- adds `qa-output/` and `.playwright-mcp/` to `.gitignore`;
- registers the Playwright MCP server in the project's `.mcp.json`,
  creating the file or adding the entry beside your other servers.

Open Claude Code in the project, approve the `playwright` server when it
asks, and run `/qa-init`.

If the project still has the older five-agent qa pipeline, which used the
same `/qa` and `/qa-init` names, the installer replaces those two files. It
then prints the one command that removes the rest of that pipeline; it
deletes nothing itself. Check `~/.claude/` too: a global copy of the old
pipeline would still offer its other commands everywhere.

`sh install.sh --global` installs into `~/.claude/` instead, and prints the
one `claude mcp add --scope user ...` line that registers the browser for
every project. Copying `commands/*.md` and `agents/*.md` by hand works too.

## Choosing the browser

The first `/qa-init` asks which browser to use and writes it as `Browser:`
in CONTEXT.md. To switch later, edit that line.

| | `playwright` (default) | `chrome` |
| --- | --- | --- |
| browser | a fresh, isolated profile every session | your real Chrome, through the extension |
| sign-in | types the test accounts from CONTEXT.md | uses the session already signed in; never types a password |
| your cookies | never seen | used, never read, cleared or changed |
| measured in the lab | yes | no - the lab cannot drive Chrome |

### Playwright MCP

Pinned to `@playwright/mcp@0.0.79`, the version these commands were
measured with. The entry the installer writes is:

```json
"playwright": { "command": "npx", "args": ["@playwright/mcp@0.0.79", "--headless", "--isolated"] }
```

`--isolated` gives every session a fresh browser profile, so no cookies
leak between runs. If something is wrong, `/qa` says so in its one
line before it does anything else, for example when the server is missing.

| situation | change |
| --- | --- |
| you want to watch it | remove `--headless` |
| the server reports a missing browser | run what its message says (e.g. `npx @playwright/mcp@0.0.79 install-browser chrome-for-testing`), or add `"--browser", "chromium"` (what the lab used) |
| a container with a browser you cannot download | add `"--executable-path", "/path/to/chrome"` |
| credentials must never reach the model | add `"--secrets", "/path/outside/the/repo/qa.env"` and declare `Credentials: mcp-secrets` in CONTEXT.md |
| a URL the browser must never request (production) | add `"--blocked-origins", "https://prod.example.com"` - a guard against mistakes, not a security boundary |

Without `--secrets`, `/qa` reads each account variable once with
`printenv` and uses it only in the login form. An unset or unreadable
variable stops the run; it never goes looking for the value elsewhere, and
never writes a credential to a file or a reply.

### Claude in Chrome

`/qa` drives your real Chrome, so it is held tighter than Playwright:
- **One site.** It navigates only to the Base URL's origin (scheme, host
  and port), `explore:` included. After any click, Enter or back that can
  navigate, it checks where it landed before doing anything else. If a link or redirect
  took it elsewhere, it goes straight back and that check is undecided. The
  extension's site permission (step 2 below) is what stops another site
  from loading at all.
- **Your session and cookies are left alone.** It never types a password,
  signs out, switches account, clears cookies or storage, or changes
  account settings. Its page reads never touch `document.cookie` or
  storage. A check that needs a signed-out, first-visit or second-account
  state is skipped with `needs a fresh profile: Browser: playwright`.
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
4. Stay at the screen while `/qa` runs. If a native `alert`/`confirm`
   dialog opens, the run keeps what it found so far and the reply tells you
   to dismiss the dialog.

## context/CONTEXT.md

`/qa-init` drafts it from your repo and marks what it cannot ground as
`TODO:`. It holds:
- base URL, browser and start command;
- an optional `Checks:` command (lint, types, unit tests), run once before
  the browser;
- the spec documents;
- the login route and test accounts, as env var NAMES, and optionally an
  account kept empty (`## Data states`);
- a data-reset command, out-of-scope areas and known quirks.

`/qa` reads those sections and ignores everything else, so a richer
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
- **Say PASS when nothing was tested.** A failed sign-in, a missing
  credential or a run where no check passed or failed ends in
  `QA: BLOCKED`.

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
found 11/15, for less. The two-stage version, the breadth rules and the
Chrome browser are not measured yet. Lab cells have 1-11 runs, and there is
no real-repository data yet.

The pipeline is broader in a feature audit: it also reported minor focus,
narrow-viewport and empty-state issues. `feature:` stays inside the area
you name plus the form that creates its records, so name it wide or use
`explore:`.

## Developing

Keep it small. A check, rule or mode is added when a run shows it missing,
not because it might help. See `CLAUDE.md`.
