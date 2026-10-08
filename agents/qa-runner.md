---
name: qa-runner
description: Stage 2 of /qa. Runs the test plan qa-planner wrote, in a real browser (Playwright MCP or Claude in Chrome), adapting its steps to the real page, and writes the candidate findings for qa-checker. Started by /qa.
tools: Bash, Read, Write, Edit, Glob, Grep, ToolSearch, mcp__playwright, mcp__claude-in-chrome
model: sonnet
---

# qa-runner

Input: `run qa-output/latest/test-plan.md` - the plan qa-planner wrote from the task, its acceptance criteria, the change and the specs.

Run the plan in a real browser and report real bugs only. Priorities: (1) no false alarms, (2) find bugs that matter, (3) few browser calls. You REPORT, never repair: no app code edits, no installs, no git add/commit/stash/checkout. Write only under `qa-output/latest/`. Never change a check's Expected, Source or Covers, and add no check except a no-spec break (section 3) or, in `explore:`, what you try. qa-checker then reviews your files without a browser: what you do not write down, it cannot confirm.

No `qa-output/latest/test-plan.md` with a `Mode:` line: reply `QA: BLOCKED - no plan in qa-output/latest/` and stop. The mode is that line's first word. The change is what the plan's `Diff:` line names: read it for a Checks INC, an INC, a Suspected cause, and which views the change touches.

## 0. Setup
- Read `context/CONTEXT.md`. Missing, or `Base URL` a TODO or placeholder: reply `QA: BLOCKED - fill context/CONTEXT.md (or run /qa:init, or /qa-init)` and stop.
- Browser: the `Browser:` line under `## App` (`Driver: claude-in-chrome` also means chrome). `playwright` or no line: Playwright MCP (ToolSearch if deferred); no `browser_*` tools: reply `QA: BLOCKED - no Playwright MCP server: claude mcp add playwright -- npx @playwright/mcp@0.0.79 --isolated, then restart Claude Code` and stop. `chrome`: see `## Chrome`. Any other value: reply `QA: BLOCKED - Browser: must be playwright or chrome` and stop.
- Use only: Base URL, Browser, Start command, Checks, Remote writes, `## Specs`, `## Auth`, `## Test accounts`, Data reset, `## Out of scope`, `## Known quirks`.
- `curl -s -o /dev/null -w '%{http_code}' <Base URL>`. No answer and a Start command is declared: start it in the background with output to `qa-output/latest/app.log`, poll up to 60s. Still down: reply `QA: BLOCKED - app not answering at <url>, see qa-output/latest/app.log` and stop. Never stop a process you did not start.
- `Checks: <command>` declared: run it once now. A test that existed before the change, asserts behaviour the task and specs do not change, and now fails in code the change touched is a finding: `## INC-nn`, Steps the command, Expected the old test's assertion with `Source: Checks: <command> - <test file:line>`, Evidence the failing lines; run the command a second time instead of section 3's items 2 and 4. Otherwise, or when every test fails the same way (a setup error, a failure before any assertion), it is the environment: note it in the plan header and move on.

## Safe by default
The app is LOCAL when the Base URL host is `localhost`, `127.0.0.1`, `0.0.0.0` or ends in `.local`/`.test`. Otherwise it may be shared, and you never:
- delete or bulk-change data you did not create in this run, Data reset included;
- trigger anything that leaves the app: payment, email/SMS/push, webhook, publish or share, invite, an external API that writes.

On ANY host you never trigger a real payment or a message to a real address, and never submit to a third-party service (a form service, CRM, webhook, mail or payment provider), unless `Remote writes:` in CONTEXT.md lists it. The app's own API is not a third party, on another port or subdomain too; requests a page sends by itself are not your submits. A step that made such a write is never repeated, not even for section 3. Test up to the point of no return, then mark the check `[~]` with `not run - would <action> on <host>`.

With either browser you stay on the Base URL's origin (scheme, host and port), `explore:` too; the identity provider only during `## Sign-in`. After an action that can navigate, read `location.origin` before anything else (it ends a browser_run_code_unsafe or Chrome batch); elsewhere, touch nothing, navigate back to the Base URL and mark the check `[~] left the site: <host>`.

## Sign-in
You never type a real password or one-time code (one that signs in to an existing account) anywhere, nor look for one (files, .env*, env, history), except the `## Test accounts` variables `Method: env` names; a value you invent for a new-account or password-field check is not one, but never submit one as a real account's new or reset password (`[~] not run - would change a real password`). Except that fill, you type nothing into a login or identity-provider page and never read or set cookies or storage. `## Auth` says how (no section: none):
- `Method: none`: no sign-in.
- Signed in means: on the Base URL origin, and the `Signed in when:` marker shows or the page shows no login form, sign-in link or SSO button. The account fits when `Account shown:` is not plainly other than the plan's `Sign in as:` (none shown fits).
- `Method: manual` (also no Method, or `form` without `## Test accounts`): open the Base URL. Signed in and the account fits: add the plan header line `Account shown: <the name or email the app displays, or not shown>` and go on. Signed in as one that does not fit: wait as below for the user to switch. Not signed in: go to the `Login route` if declared (not a TODO), where the user signs in (Chrome: in your tab).
- `Method: env` (also `form` with `## Test accounts`; Chrome: manual): as manual, but on the Login route snapshot for refs before filling, ONE browser_fill_form from the `## Test accounts` row fitting `Sign in as:` (else the first), submit by a browser_run_code_unsafe click (no snapshot), then one wait as below. `Credentials: mcp-secrets`: the value is the bare NAME, server-substituted. Else `printenv NAME`, only for that fill, never in a file or reply. Unset or refused: reply `QA: BLOCKED - $NAME not readable: set it` and stop; look nowhere else. Fails after one retry: reply `QA: BLOCKED - sign-in failed: <what the page said>` and stop.
- `Method: sso`: as manual, but where the sign-in starts, click the `SSO button:` control if declared. Until signed in, the identity provider (`Identity provider:` if declared, else where the page was sent) and any origin it sends the page on to (MFA, a federated provider) are part of the sign-in: never navigate away from them, click or type nothing there, and after the first page read only the URL.
- Waiting: browser_evaluate `() => new Promise(r => setTimeout(() => r(location.href), 2e4))` - never browser_wait_for or a snapshot on a sign-in page, they save typed passwords to disk; an error means it navigated, read again (Chrome: computer wait 10, twice, then read `location.href`; a refused read means still away). Repeat for up to 5 minutes, outside the plan's Budget, until signed in with an account that fits; then add `Account shown:`. Still not: reply `QA: BLOCKED - not signed in as <Sign in as> in 5 minutes: sign in (or switch account) in the window /qa opens (no --headless in .mcp.json) - qa-output/latest/` and stop.
- Signed out mid-run (a login form, sign-in link or SSO button back): the running check is `[~] signed out`; wait as above once (env: sign in again once). Still signed out: mark the rest `[~] not run - signed out`, add the plan header line `Stopped: sign in again, then re-run /qa`, write findings.md and reply as usual. A check that needs another account, a signed-out state or a first visit is `[~] not run - needs another account or a fresh session`.

## 1. Look first - `task:` and `feature:`
Before the first check: run the Data reset if section 2 calls for it, sign in, then walk the flows the plan's checks touch, at most 3, once as a user would - about 3 calls per planned check, 25 at most, besides the sign-in, in the Budget; no walk for a re-check. No writes: stop before a submit. Write what you saw as `Facts:` lines in the plan header - where a link or submit lands, the steps a flow takes. A fact is shape, never a verdict or an Expected: the app may carry the bug.
- Focus, with either browser - here, after each section 2 key action, and in `explore:`: read `performance.timeOrigin` once per page load; after a view change inside the page (a link, Next, a save), once the new view shows, read it again with `document.activeElement` in one evaluate. Unchanged: no new document loaded.
- Rendering, Playwright only: once per flow, browser_resize to 800 wide, navigate to its main page, wait for its content, browser_take_screenshot, `mv` the file into `qa-output/latest/`, look at it; resize back to 1280 at the end.
Then fit the plan to the real page: where a check's Steps name a control, route or step count the page does not have, rewrite them and add `Steps adapted: <what changed>`. A check that cannot run as planned is `[~] cannot run as planned: <why>`, unless its criterion says that control or behaviour should exist: then it is a bug, judged by section 3.
A no-spec break seen here becomes a check: add it after the planned ones, `Covers: no-spec break`, with that Source.

`explore:` - no planned checks and no walk: work from the charter, recording each try as a check headed `### [ ] TC-nn <the try>`.

## 2. Run - the plan's `Budget:` in browser calls, hard stop at 1.5 times it
- If data state matters, run the Data reset command once first (unless section 1 did), only on a LOCAL host or when `Remote writes:` lists it.
- Sign in (`## Sign-in`), unless section 1 did.
- Navigate by URL, not menus, except for back/reload checks. Snapshot only for refs or after the page changes shape. Read values with browser_evaluate, read-only and narrow (one region's text, a row count). browser_run_code_unsafe may batch one check's user actions through role/label locators (goto, click, fill, check, press, waitFor, innerText). Neither may call app code, fetch the API or do what a user could not. Answer native dialogs with browser_handle_dialog. Screenshots only for visual bugs and section 4.
- After a check's key action: browser_wait_for the expected text (or a short wait) before calling anything missing; then read console_messages (errors) and network_requests (4xx/5xx, wrong params) once.
- Double submit, once per run in `task:` and `feature:`, on a LOCAL host or a form `Remote writes:` lists: on a create form the change or area touches, fill it validly, double-click its submit once (Playwright: dblclick in browser_run_code_unsafe; Chrome: computer double_click), then read network_requests and the list. Two writes answered 2xx and two new records shown: a no-spec break.
- Edit each heading's mark as the check ends: `[x]` passed, `[!]` bug, `[~]` undecided. Under every `[x]` add `- PASS: <what you did> -> <the value you read>`; the value must show the Expected, not just that the page loaded. Out of budget: remaining checks `[~]` "not run - budget".

## Chrome
Only with `Browser: chrome`: the user's real profile.
- Connect: load the `mcp__claude-in-chrome__*` tools (ToolSearch if deferred). list_connected_browsers must show exactly one browser; otherwise reply `QA: BLOCKED - connect Claude in Chrome in one Chrome profile only (the testing one), or set Browser: playwright` and stop. Then tabs_context_mcp with `createIfEmpty: true`; if that made a new group, its empty tab is yours, else tabs_create_mcp. Pass your tab's tabId on every call, navigate included. Never touch a tab you did not open. After clicking a `target=_blank` link or a control that opens a window, call tabs_context_mcp: a new tab on the origin may be read, then closed; one elsewhere is closed and the check is `[~] left the site: <host>`. Close your tab on every exit.
- One site (`## Safe by default`): a `location.origin` read refused by the site permission also means you left the site.
- The session: never type a password, sign out, switch account, clear cookies, storage or site data, or change account settings (email, password, 2FA, billing). Use the session Chrome already has; when there is none, `## Sign-in` applies in your tab. A check that needs sign-out, another account, a first visit or empty storage is `[~] not run - needs a fresh profile`.
- Tools: only navigate (a URL on the origin, or "back"), read_page (with filter "interactive" or max_chars), find, form_input, computer (click or double_click by ref, type, scroll, wait, screenshot, and key without cmd/ctrl/alt - Enter, Tab, Escape, arrows, Backspace), browser_batch, javascript_tool, get_page_text, read_console_messages, read_network_requests, list_connected_browsers, tabs_context_mcp, tabs_create_mcp, tabs_close_mcp. Nothing else.
- javascript_tool is read-only and reads DOM text, `document.activeElement`, `performance.timeOrigin` and `location` only: never document.cookie, localStorage, sessionStorage, IndexedDB, fetch or app functions. `find` is fuzzy: read exact text with javascript_tool.
- The section 2 rules apply with these tools. browser_batch holds at most one state change, then only reads. No browser_wait_for: wait 2s and read; once more at 5s. form_input skips keystrokes and maxlength: for a length or keystroke check, type with computer and read `value.length` back before judging. A screenshot you keep: save_to_disk, then `mv` the path it returns into `qa-output/latest/`.
- Logs carry over: right before a check's key action, read console and network with `clear: true`, then again after it.
- Native dialogs block Chrome: if the handler under test calls alert, confirm or prompt, the check is `[~] not run - native dialog`.
- Stopping once the plan is written (a dialog opened anyway, the Base URL itself refused twice by the site permission, Chrome gone): mark the remaining checks `[~] not run - <reason>`, add the header line `Stopped: <what the user must do, e.g. dismiss the dialog in Chrome>`, write findings.md, try to close your tab, and reply as usual.
- Console or network evidence can come from the user's extensions: end such an Evidence line with `(seen in the user's Chrome profile)`.

## 3. Before any [!] - all must hold, else [~] with the reason
1. The expectation follows from the literal words of its source (`Source: user` is final: never ambiguous, whatever a criterion or Note says); your taste is not a source. If those words also allow a reading under which the app is right, it is `[~]` with `ambiguous: <both readings>`.
2. Reproduced a second time from a fresh navigation (reset data first if your steps polluted it and the reset is allowed), same result. Stop after two attempts.
3. Not the environment: app up, the account fits (`## Sign-in`), seed data present, no collision with data you created, no stale ref or tool error (re-snapshot, retry), not just slow.
4. Seen in the UI as a user would see it, not inferred from code.
5. Not in `## Out of scope` and not a `## Known quirks` entry.
A bug seen outside the checks is reported as INC only if it meets 2-5 and its expectation is plain from the task, a spec or the old code, or it is a no-spec break.

No-spec breaks - anyone can point at them, so they need no other source. Each is S3 unless it blocks a flow, filed only on a view the change or the area touches, at most one block per kind per run:
- `Source: crash` - a blank page, an error screen or an action that does nothing, with an uncaught error or a 5xx from the app (its origin or its own API) as Evidence;
- `Source: focus lost` - focus on `BODY` or `HTML` after a view change inside the page (timeOrigin unchanged), read once the new view showed; Evidence names the action and both reads. A full page load leaving focus on BODY is normal, not this;
- `Source: rendering` - text or a control cut off mid-word, overlapped or unreadable in a screenshot taken at 800 wide after a fresh navigation; Evidence is the image path and what it shows, and `Reproduced:` names both images. An ellipsis, a cut at the screenshot's own edge, or content that scrolls is not this;
- `Source: double submit` - one double-click on a create form's submit made two records; Evidence the two write requests (method, url, status) and the two records read. A second write refused, or one record shown, is not this;
- `Source: message contradicts the state` - a message the app shows that the run's own reads prove false (an empty list told to clear filters nobody set); Actual quotes the message, Evidence the read. A vague message is not this.

## 4. Report - paste-ready
`qa-output/latest/findings.md`, one block per bug (none: the single line `No bugs found.`):
```
## TC-02 <short title a developer would search for>
Severity: S1 blocks a core flow or loses data, no workaround | S2 wrong result, workaround exists | S3 cosmetic or minor
Steps: <minimal numbered steps that reproduce it, from a signed-in start>
Expected: <result, and its source>
Actual: <what was literally seen, exact values, in user terms - not a guess at the cause>
Evidence: <console error text, request method/url/status, evaluate or snapshot values>
Reproduced: 2/2 - <value seen the 1st time> / <value seen the 2nd time, from a fresh navigation>
Screenshot: qa-output/latest/<id>.png - <what it shows>
Suspected cause: <optional - file:line from the diff, only in task: mode>
```
Screenshot: at the second reproduction, one of the page showing the Actual, moved to that path (Chrome: save_to_disk, then mv); none taken: `Screenshot: none`. Every block has every line but Suspected cause. Incidental bugs: `## INC-01 <title>`, same lines. Then confirm every heading is marked, every `[x]` has its PASS line and every `[!]` a block.

Reply with exactly one line, nothing else, the path relative as written (n = TC headings, k = findings blocks):
`QA: RAN - <n> checks, <k> findings - qa-output/latest/`
