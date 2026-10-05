# manual-qa

Manual QA for web apps, done by Claude Code in a real browser through the
[Playwright MCP server](https://github.com/microsoft/playwright-mcp). It
comes as two slash commands and one subagent, about 12KB of prompt in
all, with no scripts or dependencies.

```
/qa task: <what you just changed>     after a coding task - the main use
/qa feature: <area>                   no diff: test an area against its spec
/qa explore: <charter>                exploratory session, no upfront plan
/qa-init                              draft or check context/CONTEXT.md
```

A run reads the change (`git diff`) or the spec and plans up to 6-8 checks
that are likely to break. Every check has a sourced expectation. It then
drives the app in a real browser and reports only what it reproduced. The
output is two files:

- `qa-output/latest/test-plan.md` - the checks, marked `[x]` passed, `[!]` bug
  or `[~]` undecided;
- `qa-output/latest/findings.md` - one paste-ready bug report per finding:
  severity, steps, expected with its source, actual, evidence, and in
  `task:` mode the suspected line.

The reply is one line. The previous run is kept in `qa-output/previous/`.

**`/qa` runs in its own context.** The command only starts the `qa-runner`
subagent and prints its one line. The diff, the snapshots and the 60-90
browser calls stay in the agent's context, so you can run `/qa` at the end
of a long coding conversation:
- it costs the same as in a fresh one, because nothing re-reads your
  conversation on every browser call;
- your conversation stays as it was;
- your model is not switched mid-conversation; the agent runs on Sonnet.

**Safe by default on a shared host.** On a Base URL that is not
`localhost`/`127.0.0.1`/`*.local`/`*.test`, `/qa` never:
- deletes data it did not create;
- pays, emails, publishes, invites or calls an external API that writes.

It tests up to the point of no return and marks the check `[~]` instead.
`Remote writes:` in CONTEXT.md lists what it may do there. Payments and
messages to real addresses must be listed even on localhost.

**Large diffs.** Over about 600 changed lines it reads in full only the
files the task names or implies, and lists the rest as `not read: N files`
in the plan header.

## Install

```
git clone https://github.com/telkdev/manual-qa
sh manual-qa/install.sh /path/to/your/project
```

The installer:
- copies the two commands into `.claude/commands/` and the `qa-runner`
  agent into `.claude/agents/`;
- adds a 1KB `context/CONTEXT.md.example`;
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

`sh install.sh --global` installs into `~/.claude/` instead, and prints the one `claude mcp add --scope user ...` line that
registers the browser for every project. Copying `commands/*.md` and
`agents/*.md` by hand works too.

## Playwright MCP

Every browser action goes through the Playwright MCP server, pinned to
`@playwright/mcp@0.0.79`, the version these commands were measured with.
The entry the installer writes is:

```json
"playwright": { "command": "npx", "args": ["@playwright/mcp@0.0.79", "--headless", "--isolated"] }
```

`--isolated` gives every session a fresh browser profile, so no cookies
leak between runs. If something is wrong, `/qa` says so in its one
line before it does anything else, for example when the server is missing.

| situation | change |
| --- | --- |
| you want to watch it | remove `--headless` |
| the server reports a missing browser | run what its message says (e.g. `npx @playwright/mcp@0.0.79 install-browser chrome-for-testing`), or add `"--browser", "chromium"` |
| a container with a browser you cannot download | add `"--executable-path", "/path/to/chrome"` |
| credentials must never reach the model | add `"--secrets", "/path/outside/the/repo/qa.env"` and declare `Credentials: mcp-secrets` in CONTEXT.md |

Without `--secrets`, `/qa` reads each account variable once with
`printenv` and uses it only in the login form. It never writes a credential
to a file or a reply.

## Claude in Chrome instead

The first `/qa-init` asks which browser to use and writes it as `Browser:`
in CONTEXT.md:
- `playwright` (default): the isolated headless browser above. It signs in
  with the test accounts. This is the one the figures below were measured
  with.
- `chrome`: [Claude in Chrome](https://claude.com/chrome), your real Chrome
  with the sessions already signed in there. `/qa` works in one new tab and
  closes it at the end. It never types a password, so sign in to the app in
  Chrome first. If it lands on a login page, it stops and asks you to.
  Cookies and data persist between runs, and a native `alert`/`confirm`
  dialog leaves that check undecided.

To switch later, edit the `Browser:` line.

## context/CONTEXT.md

`/qa-init` drafts it from your repo and marks what it cannot ground as
`TODO:`. It holds:
- base URL and start command;
- an optional `Checks:` command (lint, types, unit tests), run once before
  the browser;
- the spec documents;
- the login route and test accounts, as env var NAMES;
- a data-reset command, out-of-scope areas and known quirks.

`/qa` reads those sections and ignores everything else, so a richer
CONTEXT.md from another tool works as is.

## What it will not do

- **Fix anything.** It reports, it never repairs: no code edits, installs
  or commits. A defect whose fix is obvious is reported with the suspected
  line; fixing it is your call.
- **Report a mismatch against an expectation it made up.** Every expected
  result cites the task text, a spec, or the code before the change.
- **Report what it could not reproduce, or what is the environment.** Those
  are marked `[~]` with the reason. A false alarm costs more trust than a
  miss.

## Measured

These commands were measured in a private lab repository against a fuller
five-agent pipeline they replace. The lab had a fixture app with seeded
defects, and every finding was adjudicated by hand.

| scenario | five-agent pipeline, per run | manual-qa, per run |
| --- | --- | --- |
| a task written blind, 5 planted defects | 9/10 found, $4.13, 15 min | 15/15 found, $0.42, 1.5 min |
| 5 subtle defects inside a refactor diff | 49/55, $3.66, 11.5 min | 15/15, $0.68, 2.2 min |
| feature audit, no diff | 31/40, $12.76, 48 min | 11/15, $0.57, 1.9 min |
| false alarms over all clean runs | 1 in 9 | 0 in 8 |

The version shipped here runs the same method in the `qa-runner` agent,
plus the guards above. On the blind task it found 10/10 in 2 runs at
$0.18-0.25. One clean run filed a false alarm on an ambiguous sentence
of the task, and that is what the ambiguity rule exists for; the 2 clean
runs after the rule had 0 false alarms at $0.14-0.19.

The pipeline is broader in a feature audit: it also reported minor a11y,
narrow-viewport and empty-state issues. `feature:` stays strictly inside
the area you name, so name it wide or use `explore:`. Lab runs use 2-11
repeats per cell, and there is no real-repository data yet.

## Developing

Keep it small. A check, rule or mode is added when a run shows it missing,
not because it might help. See `CLAUDE.md`.
