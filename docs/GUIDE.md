# manual-qa user guide

This guide walks you through setting up manual-qa, running it, and reading
what it tells you. For the full reference (every rule, the lab numbers,
browser flags), see the [reference](REFERENCE.md).

## What it is, in one minute

manual-qa makes Claude Code act as a manual tester for your web app. After
you change something, you type `/qa:run` and it:

1. **plans** the tests from your ticket, your diff and your specs;
2. **runs** them in a real browser, clicking through the app the way a
   person would;
3. **double-checks** every bug it found before it reports it.

You get back one line, `QA: PASS`, `QA: FAIL` or `QA: BLOCKED`, and two
files you can read or paste into a bug tracker.

It **only reports**. It never edits your code, installs packages or makes
commits.

## Contents

1. [Before you start](#1-before-you-start)
2. [Install](#2-install)
3. [Set up your project with /qa:init](#3-set-up-your-project-with-qainit)
4. [Your first run](#4-your-first-run)
5. [Everyday recipes](#5-everyday-recipes)
6. [Reading the results](#6-reading-the-results)
7. [Signing in](#7-signing-in)
8. [Choosing a browser](#8-choosing-a-browser)
9. [What it will and will not do](#9-what-it-will-and-will-not-do)
10. [The CONTEXT.md file, section by section](#10-the-contextmd-file-section-by-section)
11. [Troubleshooting](#11-troubleshooting)
12. [Tips](#12-tips)

---

## 1. Before you start

You need:

- **Claude Code**, in a terminal or in the desktop app.
- **Node.js** with `npx`, because the default browser (Playwright) is
  started with `npx`.
- **A web app you can open in a browser**, on your machine
  (`http://localhost:3000`) or on a test server.
- **A git repository** for the app. manual-qa reads `git diff` to see what
  you changed. It still works without one, but only in `feature:` and
  `explore:` mode.

You do not need to write test code, and nothing gets installed into your
app.

---

## 2. Install

There are two ways. Both install the same files; pick by the computer.

- **Your own PC: the plugin.** Install once, every project has it, the
  commands are `/qa:run` and `/qa:init`.
- **A PC with strict IT policies: `install.sh`.** Copies the files into
  your user folder once, every project has them, the commands are `/qa`
  and `/qa-init`. Needs nothing but `sh`.

The rest of this guide writes `/qa:run` and `/qa:init`. With `install.sh`,
type `/qa` and `/qa-init` instead.

Neither way runs code of its own: manual-qa is markdown prompts. What runs
is the browser. Playwright starts with `npx` (it needs Node, downloads a
package from npm and, the first time, a browser). Chrome needs only the
Claude in Chrome extension. On a strict PC, that is what to clear with IT.

### Your own PC: the plugin

```bash
git clone https://github.com/telkdev/manual-qa ~/manual-qa
```

```bash
claude plugin marketplace add ~/manual-qa
```

```bash
claude plugin install qa@manual-qa
```

For the Playwright browser (skip it if you will use Chrome, or if
`claude mcp list` already shows `playwright`):

```bash
claude mcp add --scope user playwright -- npx @playwright/mcp@0.0.79 --isolated
```

Restart Claude Code. Every project now has `/qa:run`, `/qa:init` and the
three agents. Nothing is copied into a project: its first `/qa:init`
writes `context/CONTEXT.md` and adds `qa-output/` and `.playwright-mcp/` to
`.gitignore`.

**A new project?** Nothing to install. Run `/qa:init` there.

**Upgrading?** Claude Code runs its own copy of the plugin, so a
`git pull` alone changes nothing. Run all three, then restart Claude Code:

```bash
git -C ~/manual-qa pull
```

```bash
claude plugin marketplace update manual-qa
```

```bash
claude plugin update qa@manual-qa
```

**Only in some projects?** Inside each one, install with `--scope local`
(just you) or `--scope project` (offered to your team).

### A PC with strict IT policies: install.sh

```bash
git clone https://github.com/telkdev/manual-qa ~/manual-qa
```

```bash
sh ~/manual-qa/install.sh --global
```

It first asks which browser you will use: `chrome` or `playwright`
(or pass `--browser chrome` before `--global`). It prints every file it
copies:

| What | Where |
| --- | --- |
| The two commands `/qa` and `/qa-init` | `~/.claude/commands/` |
| The three agents (planner, runner, checker) | `~/.claude/agents/` |

Every project on the PC now has `/qa` and `/qa-init`, and no project is
touched. With chrome nothing for Playwright is set up: `npx` never runs and
nothing is downloaded. With playwright it prints the `claude mcp add` line
to run once. To leave no logs on the machine, see "Leaving no traces" in
the [reference](REFERENCE.md#install).

**A new project?** Nothing to install. Run `/qa-init` there.

**Only in one project?** `sh ~/manual-qa/install.sh /path/to/your/project`
copies the same files into that project's `.claude/`, adds
`context/CONTEXT.md.example` and `qa-output/` to its `.gitignore`, and for
playwright registers Playwright in its `.mcp.json`.

**Upgrading?** `git pull`, then run the install command again. It
overwrites the command and agent files. Your `context/CONTEXT.md` is never
touched. To stay on a version IT reviewed, `git checkout` that tag or
commit first.

**Had the older five-agent QA pipeline?** The installer replaces its `/qa`
and `/qa-init`. It then prints the command that removes the rest of that
pipeline. It deletes nothing by itself.

---

## 3. Set up your project with /qa:init

1. Open Claude Code in your project folder.
2. When Claude Code asks whether to allow the `playwright` MCP server,
   approve it.
3. Run:

   ```
   /qa:init
   ```

`/qa:init` reads your repository (`package.json`, config, README, auth
code) and writes `context/CONTEXT.md`, the one settings file `/qa:run` reads.
It asks you two things, once:

- **Which browser?** `playwright` (the default: its own window with a clean
  profile) or `chrome` (your real Chrome, through the Claude in Chrome
  extension). See [section 8](#8-choosing-a-browser).
- **How do you sign in?** By hand (the default), through SSO, or with a
  test account stored in env variables. See [section 7](#7-signing-in).

Then:

4. Open `context/CONTEXT.md` and check the **Base URL**. If `/qa:init`
   could not work it out, it left a `TODO:` there. `/qa:run` will not run until
   it is a real address, such as `http://localhost:3000`.
5. If you like, add your spec documents under `## Specs` (see
   [section 10](#10-the-contextmd-file-section-by-section)).

You can run `/qa:init` again at any time. When `CONTEXT.md` already exists,
it does not redraft the file. It checks it and lists anything that is
missing.

---

## 4. Your first run

Make a small change to your app, then type what you changed:

```
/qa:run Added a "Clear completed" button to the todo list
```

Here is what happens:

**Step 1: the plan (about a minute).** The planner reads your words, your
uncommitted changes and your specs. It writes up to 12 checks to
`qa-output/latest/test-plan.md`. Each check has steps, an exact expected
result, and where that expectation comes from.

**Step 2: you review it.** `/qa:run` opens the whole plan,
`qa-output/latest/test-plan.md` (in the desktop app's file pane; in a
terminal, in VS Code if its `code` command is installed), lists the
planned checks (`TC-01 <what is checked>`, one a line) and asks
**Run / Stop**. Edit the plan there before you answer:

- Change an `Expected:` line if the planner got it wrong. Your version
  becomes the source of truth (it is marked `Source: user`).
- Delete a check you don't care about.
- Choose **Stop** if the plan is off, then run `/qa:run` again with clearer
  words.

**Step 3: sign in, if needed.** If your app has a login, `/qa:run` tells you
which account to use, for example "sign in as an admin when the browser
opens". A browser window opens. Sign in there yourself. It waits up to 5
minutes. With Playwright you only do this once per Claude Code session.

**Step 4: the run (a few minutes).** The runner first clicks through the
affected screens once without changing anything, to learn the real page.
Then it runs every check. It files a bug only after it has seen the bug
**twice**, starting from a fresh page each time, and has ruled out the
environment.

**Step 5: the check.** A second agent, which never saw the browser,
re-reads every bug against its source. It removes any bug the source does
not clearly support, then gives the verdict:

```
QA: FAIL - 9 checks, 2 bugs, 1 undecided - qa-output/latest/

**Bugs (1)**
- **[TC-02]** Empty state
  - shows "undefined" instead of "No listings yet"

**Undecided (1)**
- **[TC-03]** Duplicates
  - ambiguous: the spec says identical, the code allows 5%

**Passed (7)**
- **[TC-01]** Main page loads the list
- ...
...
```

Under the verdict the checks are grouped: bugs first, then undecided, each
with its reason, then the passed ones by title. Then the report opens by itself (the
desktop app's Files pane, or VS Code from a terminal): `findings.md` when
there are bugs, otherwise the plan with every check's result.

The browser work happens in separate agents, so your own conversation
grows by only a few lines. You can run `/qa:run` at the end of a long coding
session and it costs no more than in a fresh one.

---

## 5. Everyday recipes

### After you change something (the main use)

```
/qa:run Fixed the date filter so it includes the end date
```

Not sure what to type? Run just `/qa:run`. It asks **What should QA
test?**: pick **My uncommitted changes**, **Explore the main flows**, or
type a change, a ticket, `feature: <area>` or `explore: <idea>` yourself.

**Which code it looks at:**

| Your situation | What it tests |
| --- | --- |
| You have uncommitted changes | those changes |
| Everything is committed, on a feature branch | the whole branch since it split from `main` |
| Everything is committed, on `main` | recent commits whose message matches your text (it looks back 8 commits); with no match, the last commit |

Tip: put the ticket key (`PROJ-123`) in your commit messages, so the match
on `main` works.

### After a Jira (or any) ticket

Give just the key or the issue link, and `/qa:run` reads the ticket itself,
read-only, through `gh` (GitHub issues) or a Jira or Linear connector you
have connected:

```
/qa:run PROJ-123
/qa:run https://github.com/acme/shop/issues/42
```

It adds the ticket's title, description and acceptance criteria to what you
typed and plans from that. It never writes to the tracker. With no tool
that can read the ticket, it goes on with just the key, so paste the
ticket instead:

```
/qa:run PROJ-123 Export the task list as CSV.
Acceptance criteria:
- The Export button downloads tasks.csv with the columns Title, Status, Due.
- Filters on the list apply to the export.
- An empty list exports only the header row.
```

Every criterion gets its own check, often a second one for its edge case,
and a row in a table at the top of the plan. The table shows whether each
criterion passed, failed, was undecided or was not covered.

**Write concrete criteria.** "Downloads tasks.csv with three columns" gives
sharp checks. "Improve the export" gives vague results, because manual-qa
will not invent what the ticket did not say.

Want more checks per criterion? Add `checks per criterion: 3` anywhere in
the text.

### Test an area without a change

```
/qa:run feature: checkout
```

It tests the area against your specs, plus the form that creates its
records. Name the area broadly if you want broad coverage.

### Explore freely

```
/qa:run explore: try to break the signup form with odd input
```

No plan and no review step. The runner explores within a budget of 40
browser actions and reports what it finds.

### Re-check one bug after you fixed it

```
/qa:run task: re-check TC-02
```

It re-runs exactly that check, with the same steps and expected result, and
nothing else.

### Re-run the whole plan after fixing

```
/qa:run task: re-check all
```

It runs every check of the last run again, under the same ids, with the
same steps and expected results. Under the reply line it then says what
changed since that run:

```
Since last run: fixed TC-02, TC-05; still failing TC-01; new none
```

A check counts as the same only when its id and its expected result match
the last run, so a fresh `/qa:run` with a new plan usually prints no such
line. `re-check all` is the way to get a clean comparison.

### You don't need to type the mode word

`/qa:run` guesses it. Text that describes a change runs as `task:`. A bare area
name ("checkout") runs as `feature:`. Type `task:`, `feature:` or
`explore:` only when you want to be sure.

### Big tickets

One run plans at most 12 checks, which covers about 4 to 9 acceptance
criteria. Criteria beyond that are marked `not covered`, and the reply line
counts them. Run `/qa:run` again with only those criteria.

### On every pull request (GitHub Actions)

`/qa:run` runs without a person: in `claude -p` it skips the Run / Stop
question and goes straight on. That makes a PR check out of it. Give it the
PR's title and description as the task, so the description's acceptance
criteria become the checks, and the branch's diff against `main` is the
change.

What you need first:
- `context/CONTEXT.md` committed, with a `Start command`, so the app runs
  inside the job on `localhost`. A local Base URL is the safe choice: the
  app's data is the job's own, so create, edit and double-submit checks run
  in full. A shared preview URL works too, but then nothing destructive runs
  unless `Remote writes:` lists it.
- If the app has sign-in: `Method: env` with a `## Test accounts` row, and
  those variables as repository secrets. Use a test account, never a real
  one.
- Secrets: `ANTHROPIC_API_KEY`, and `QA_PLUGIN_TOKEN`, a read-only token
  for the manual-qa repository while it is private.

`.github/workflows/qa.yml` in your app's repository:

```yaml
name: qa
on:
  pull_request:
    types: [opened, synchronize, ready_for_review]
permissions:
  contents: read
  pull-requests: write
jobs:
  qa:
    # Not on drafts, and not on forks: a fork's PR text is untrusted input
    # to an agent with a shell, and forks get no secrets anyway.
    if: ${{ !github.event.pull_request.draft && github.event.pull_request.head.repo.full_name == github.repository }}
    runs-on: ubuntu-latest
    timeout-minutes: 30
    steps:
      - uses: actions/checkout@v4
        with:
          ref: ${{ github.head_ref }} # the PR's branch, not GitHub's merge commit
          fetch-depth: 0              # the planner diffs the branch against main
      - run: git remote set-head origin --auto
      - uses: actions/checkout@v4
        with:
          repository: telkdev/manual-qa
          ref: main                   # pin a commit sha for repeatable runs
          token: ${{ secrets.QA_PLUGIN_TOKEN }}
          path: .qa-plugin
      - uses: actions/setup-node@v4
        with:
          node-version: 22
      - run: npm ci                   # whatever your Start command needs
      - run: |
          npm install -g @anthropic-ai/claude-code
          claude mcp add --scope user playwright -- npx -y @playwright/mcp@0.0.79 --isolated --headless
      - name: QA
        env:
          ANTHROPIC_API_KEY: ${{ secrets.ANTHROPIC_API_KEY }}
          QA_USER: ${{ secrets.QA_USER }}   # only with Method: env
          QA_PASS: ${{ secrets.QA_PASS }}
          PR_TITLE: ${{ github.event.pull_request.title }}
          PR_BODY: ${{ github.event.pull_request.body }}
        run: |
          claude -p "/qa:run task: $PR_TITLE
          $PR_BODY" --plugin-dir .qa-plugin \
            --allowedTools "Bash,Read,Write,Edit,Glob,Grep,Agent,ToolSearch,mcp__playwright" \
            > qa-reply.md || true
          cat qa-reply.md
      - name: Comment on the PR
        if: always()
        env:
          GH_TOKEN: ${{ github.token }}
        run: gh pr comment ${{ github.event.pull_request.number }} --body-file qa-reply.md
      - uses: actions/upload-artifact@v4
        if: always()
        with:
          name: qa-output
          path: qa-output/latest/
      - name: Verdict
        run: |
          grep -m1 '^QA: ' qa-reply.md | grep -qE '^QA: (PASS|SKIPPED)'
```

How it reads:
- The PR gets the same reply you would see in Claude Code: the `QA:` line,
  then the bugs, undecided and passed checks. The plan, findings and
  screenshots are in the job's `qa-output` artifact.
- The job fails on `QA: FAIL` and `QA: BLOCKED`. Want `BLOCKED` (for
  example the app did not start) not to fail the PR? Add it to the last
  line's list.
- A PR that changes only docs, CI config or tests that assert no less ends
  in `QA: SKIPPED` without opening a browser, so it costs a planner run, not
  a full one.
- The PR description is the ticket. A PR with concrete acceptance criteria
  gets sharp checks; one titled "fix stuff" gets few.

Things to know:
- Cost: about $1 a run on the lab's fixture app, more on a bigger change.
  It runs on every push to the PR (`synchronize`); drop that type to run
  only when the PR opens or leaves draft.
- Time: three stages, the first on Opus. Expect several minutes a run.
  Measure it on your app before making the check required.
- The Playwright server runs headless with Chrome, which the
  `ubuntu-latest` runner has. If it reports a missing browser, add a step
  `npx -y @playwright/mcp@0.0.79 install-browser chrome-for-testing` (see
  [Playwright tweaks](#playwright-tweaks)).
- `--allowedTools "Bash,..."` lets the agents run any shell command on the
  runner, which is a throwaway machine with only this job's secrets. The
  safety rules in the prompts still apply: no writes outside `qa-output/`,
  no installs, no commits.
- Chrome (`Browser: chrome`) cannot run here; CI always uses Playwright.
  If your CONTEXT.md says `chrome`, set it to `playwright` in a step
  before the QA step.

---

## 6. Reading the results

### The reply line

| Reply | Meaning | What to do |
| --- | --- | --- |
| `QA: PASS - 8 checks, 0 bugs` | Everything checked passed | Nothing. Skim the plan if you want the details |
| `QA: FAIL - 8 checks, 2 bugs` | Bugs confirmed | Open `findings.md` |
| `..., 1 undecided` | Some checks could not reach a verdict | Read the `[~]` lines in the plan for the reason |
| `..., 2 criteria not covered` | Too many criteria for one run | Run `/qa:run` again with just those |
| `QA: SKIPPED - nothing a browser can show: ...` | The change has nothing to test in a browser (docs, CI config, tests) and no criterion a browser can see | Nothing. No browser was opened |
| `Since last run: ...` (second line) | What was fixed, still failing or new since the last run | See "Re-run the whole plan after fixing" |
| `QA: BLOCKED - ...` | It could not test | Follow the message. See [Troubleshooting](#11-troubleshooting) |
| `... - stopped: <text>` | It had to stop part-way | Do what the text says, then run `/qa:run` again |

It **never** says PASS when nothing was actually verified. That case ends
in `QA: BLOCKED - nothing verified`.

### The files

Everything is in `qa-output/latest/`:

**`test-plan.md`**: what was tested and how it went.

- At the top: the acceptance-criteria table with each criterion's result.
- Then each check, marked:
  - `[x]` passed, with the value it actually read (`PASS: clicked Export -> tasks.csv, 3 columns`)
  - `[!]` bug, written up in `findings.md`
  - `[~]` undecided, with the reason (ambiguous ticket, needs another
    account, out of budget, ...)
- A `Not covered:` line listing what it left out.

**`findings.md`**: one bug report per bug, ready to paste into a tracker:

```
## TC-07 Whitespace-only todo is added
Severity: S2
Steps:
1. Open http://localhost:8765/.
2. Type three spaces into "New todo", click "Add".
Expected: whitespace-only todo is not added (AC-3)
Actual: a blank item appears; message reads "2 todos".
Evidence: #msg text "2 todos", list item count 2
Reproduced: 2/2 - 2 todos, 2 items / 2 todos, 2 items
Suspected cause: app/index.html:42
```

Severity:
- **S1**: blocks a core flow or loses data, with no workaround.
- **S2**: a wrong result, but there is a workaround.
- **S3**: cosmetic or minor.

`Suspected cause` appears only after a change, and only when it points at a
line the change touched.

**`removed.md`**: bugs the checker threw out, each with its reason (the
source did not support it, it was a duplicate, it is a known quirk). Worth
a glance if you think something was missed.

**`qa-output/previous/`**: the run before this one. Only two runs are kept.
Copy the folder elsewhere if you want to keep more.

### Bugs it reports even without a spec

Most bugs need a written source. Four kinds are obvious to anyone, so they
are reported without one, as S3 unless they block a flow:

- **Crash**: a blank page, an error screen or a button that does nothing,
  with the error behind it.
- **Focus lost**: after something changes on the page, keyboard focus
  jumps back to the top of the page.
- **Rendering**: text or a control cut off, overlapping or unreadable at
  800px wide (Playwright only).
- **A message the screen proves false**, such as "clear your filters" when
  no filter is set.

If one of these is a long-standing quirk you accept, add it under
`## Known quirks` in `CONTEXT.md` and it won't be reported again.

---

## 7. Signing in

Pick one with `/qa:init`, or set `Method:` under `## Auth` in
`context/CONTEXT.md`:

| Method | Who signs in | Best for |
| --- | --- | --- |
| `manual` (default) | You, in the browser window `/qa:run` opens | Most apps |
| `sso` | You, at your identity provider. `/qa:run` clicks the SSO button for you | Okta, Auth0, Azure AD and similar |
| `env` | `/qa:run` itself, with a test account from env variables | Repeat runs with nobody at the screen (Playwright only) |
| `none` | Nobody | Apps with no login |

`/qa:run` never types your real password. It types nothing on an identity
provider's page, and `CONTEXT.md` never holds a password, only the *names*
of env variables.

### Signing in by hand (`manual` or `sso`)

When the run starts, the reply tells you which account fits the ticket. A
browser window opens. Sign in there within 5 minutes. With Playwright the
sign-in lasts until you close Claude Code, so later runs skip this step.

Help it recognise the signed-in state by adding a text your signed-in pages
always show, such as your name in the header:

```
## Auth
- Method: manual
- Login route: /login
- Signed in when: Jane Doe
```

For SSO, add the button label and the provider:

```
## Auth
- Method: sso
- Login route: /login
- SSO button: Sign in with Okta
- Identity provider: https://company.okta.com
- Signed in when: Jane Doe
```

### Letting it sign in by itself (`env`)

1. In `context/CONTEXT.md`:

   ```
   ## Auth
   - Method: env
   - Login route: /login

   ## Test accounts
   - Credentials: mcp-secrets
   - Regular user: login from $QA_USER, password from $QA_PASS
   - Admin: login from $QA_ADMIN, password from $QA_ADMIN_PASS
   ```

2. Put the values in `.claude/qa-secrets.env` (`/qa:init` adds it to
   `.gitignore`):

   ```
   QA_USER=test-user@example.test
   QA_PASS=a-test-password
   ```

3. Start the Playwright server with that file, then restart Claude Code:

   ```
   claude mcp add playwright -- npx @playwright/mcp@0.0.79 --isolated --secrets .claude/qa-secrets.env
   ```

`/qa:run` picks the account that fits the ticket's role, or the first one. Use
**test accounts only**.

The model types only the names; the Playwright server puts the values in,
so they never reach the model or the session log. `Credentials: env` (values
under `"env"` in `.claude/settings.local.json`, or CI secrets) is read with
`printenv` instead, so each value passes through the model once.

### Things to know

- If the ticket needs an admin and you are signed in as a regular user,
  `/qa:run` waits for you to switch.
- If you get signed out mid-run, it waits once more, then stops and keeps
  what it found.
- A check that needs a second account, a signed-out state or a first visit
  is marked undecided. To test it, run `/qa:run` again with a ticket that names
  that account.

---

## 8. Choosing a browser

| | `playwright` (default) | `chrome` |
| --- | --- | --- |
| What opens | A separate browser window with a clean profile | A new tab in your real Chrome |
| Sign-in | Once per Claude Code session, or automatic with `env` | Uses the session already signed in |
| Your cookies and data | Never seen | Used, but never read, cleared or changed |
| Tested in the lab | Yes | Not yet |

**Choose Playwright** unless you have a reason not to. To switch later,
edit the `Browser:` line in `context/CONTEXT.md`.

### Playwright tweaks

These go in the `args` of the `playwright` entry (`~/.claude.json` for a
user-scope server, or the project's `.mcp.json`):

| Situation | Add |
| --- | --- |
| No login (`Method: none`) or `env`, and you don't want the window | `"--headless"` |
| It says a browser is missing | run the command in its message, or add `"--browser", "chromium"` |
| A container with its own Chrome | `"--executable-path", "/path/to/chrome"` |
| A URL that must never be touched (production) | `"--blocked-origins", "https://prod.example.com"` |

Do not use `--headless` with `manual` or `sso`: you need the window to sign
in.

### Setting up Chrome (once)

1. Create a Chrome profile just for testing. Install the Claude in Chrome
   extension there and sign in to your app.
2. In the extension's site permissions, allow **only** your app's site.
3. Keep the extension connected in that one profile only.
4. Stay at the screen while `/qa:run` runs. If a pop-up dialog (`alert` or
   `confirm`) appears, the run stops, keeps what it found, and tells you to
   dismiss it.

In Chrome, `/qa:run` works in one tab it opens and closes itself. It stays on
your app's site, and never types a password, signs out or touches cookies.

---

## 9. What it will and will not do

**It will:**
- click, type and navigate in your app like a user would;
- create test data through the UI on a local app;
- run your `Checks:` command (lint, unit tests) once before the browser
  starts, if you set one;
- start your app with the `Start command` if it is not already running.

**It will not:**
- **edit your code, install anything, or commit.** It only writes under
  `qa-output/`;
- **leave your app's site.** If a link takes it elsewhere, it comes
  straight back and marks that check undecided;
- **pay, send a message to a real address, or submit to a third-party
  service** (a form service, webhook, CRM, mail or payment provider) on any
  server, unless `Remote writes:` allows it;
- **on a non-local server** (anything except `localhost`, `127.0.0.1`,
  `*.local` or `*.test`): delete or bulk-change data it did not create, or
  publish, email or invite, unless `Remote writes:` allows it;
- **repeat a write that already happened**;
- **report a bug against an expectation it made up.** Every expected result
  cites the ticket, a spec or the old code;
- **report a bug it saw only once.**

When a check would cross one of these lines, it tests up to that point and
marks the check undecided instead.

---

## 10. The CONTEXT.md file, section by section

`context/CONTEXT.md` is the only settings file. `/qa:init` drafts it. Here
is what each section is for:

```
## App
- Base URL: http://localhost:3000          # required: where the app runs
- Browser: playwright                       # or chrome
- Start command: npm run dev                # used only if the app is not already up
- Checks: npm run lint && npm test          # optional, run once before the browser
- Remote writes: none                       # what it may do on a shared server

## Specs
- docs/export.md                            # documents that define correct behaviour
- docs/adr/0007-filters.md

## Auth
- Method: manual                            # manual | sso | env | none
- Login route: /login
- Signed in when: Jane Doe

## Data reset
- npm run seed                              # restores test data (local only, unless allowed)

## Out of scope
- /admin/billing                            # never tested
- https://prod.example.com                  # never touched

## Known quirks
- The dashboard chart flickers on first load   # looks like a bug, isn't: never reported
```

Notes:

- **Specs make results sharper.** Expected results come only from the
  ticket, a spec, or the code before your change. The more behaviour your
  specs pin down, the fewer checks end up undecided.
- **Remote writes** matters for shared servers and third-party services.
  For example: `send email to *@example.test`.
- Any other section is ignored, so a richer file from another tool works
  as it is.
- `context/CONTEXT.md.example` has every option, with comments.

---

## 11. Troubleshooting

| You see | Fix |
| --- | --- |
| `fill context/CONTEXT.md (or run /qa:init, or /qa-init)` | No `context/CONTEXT.md` in this project, or no real `Base URL`. Open Claude Code in the app's own folder, run `/qa:init` (`/qa-init` with install.sh), then check the `Base URL` |
| `say what to test: ...` | You picked **My uncommitted changes** with none. Describe the change, or use `feature:` or `explore:` |
| `no Playwright MCP server: ...` | Run the `claude mcp add ...` command in the message, then restart Claude Code |
| `app not answering at <url>` | Start the app, or set `Start command`. The app's output is in `qa-output/latest/app.log` |
| `not signed in as <account> in 5 minutes` | Sign in, or switch account, in the window `/qa:run` opens. Check that the `playwright` entry (`claude mcp get playwright`) has no `--headless` |
| `$QA_USER not readable: set it` | With `Credentials: env`: set that variable under `env` in `.claude/settings.local.json`, then restart Claude Code |
| `sign-in failed: <message>` | The test account's values are wrong, or the login page changed |
| `connect Claude in Chrome in one Chrome profile only ...` | Disconnect the extension in your other profiles, or switch to `Browser: playwright` |
| `Browser: must be playwright or chrome` | Fix the `Browser:` line in `CONTEXT.md` |
| `<name> agent missing: install the qa plugin` | Plugin: `claude plugin list` to check `qa@manual-qa` is enabled, then restart. install.sh: run it again (`--global`, or for that project) |
| `nothing verified` | No check could pass or fail. Read the `[~]` reasons in `test-plan.md` |
| Many `[~] ambiguous` | The ticket or spec is vague. Make the criteria concrete, or edit `Expected:` in the plan at the Run / Stop step |
| A bug you expected is missing | Look in `removed.md` for why it was dropped, and in `Not covered:` in the plan |

---

## 12. Tips

- **Read the plan at the Run / Stop step.** It takes a minute, and editing
  one `Expected:` line is the cheapest way to get the result you need.
- **Concrete tickets give concrete results.** Exact labels, numbers and
  file names become exact checks.
- **Name the account the ticket needs** ("as an admin"), so `/qa:run` asks for
  the right sign-in.
- **Use `/qa:run task: re-check TC-02` after a fix** instead of a full run.
- **Add accepted oddities to `## Known quirks`**, so they stop being
  reported.
- **Treat it as a second pair of eyes, not a gate.** It reports what it
  could verify and is honest about what it could not. The `[~]` lines tell
  you exactly where a human still needs to look.
