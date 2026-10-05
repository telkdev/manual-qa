---
description: Draft or check context/CONTEXT.md for /qa - grounded values from the repo, TODO for the rest
argument-hint: (no arguments)
model: sonnet
---

# qa-init

You write only `context/CONTEXT.md`, and `qa-output/` and `.playwright-mcp/` to `.gitignore`. Never write a credential value anywhere - variable NAMES only. Do not start the app, install anything or edit code.

## Browser - once
No `Browser:` line yet: ask the user (AskUserQuestion), write the answer as `- Browser:` under `## App`:
- `playwright` (default): a fresh, isolated browser for every session; signs in with the test accounts; nothing touches the user's own browser;
- `chrome`: Claude in Chrome - the user's real Chrome and the session already signed in there. `/qa` stays on the Base URL's site, never types a password, signs out or touches cookies, and uses one tab of its own. Best with a Chrome profile used only for testing, signed in to the app, and the extension allowed on that one site only.

## If context/CONTEXT.md exists
Do not rewrite it beyond that line. Check it has: a real `Base URL`, a start command or a note that the app is always running, `## Auth` with a login route (or `Method: none`). Only for `playwright` with a login and `Credentials: env`: one `## Test accounts` line whose variables are set in this shell (`printenv NAME >/dev/null && echo set` - never print the value). Reply with what is missing, one line each, then the summary line below.

## Otherwise, draft it
Ground every value in a file and note the file; anything you cannot ground is `TODO:`.
1. Base URL and start command: `package.json` scripts (dev/start), the framework config for the port, `.env.example`, `README`.
2. Login route: Grep routes/pages for `login|signin|sign-in|auth`. No auth anywhere: `Method: none`.
3. Test accounts: variable names from `.env.example`, `README` or e2e test setup (`QA_`, `E2E_`, `TEST_` prefixes). None found: `$QA_USER` / `$QA_PASS` with a TODO to set them.
4. Data states: an account kept empty, from the same places (`_EMPTY` names); none found: `- none`.
5. Specs: existing docs that state behaviour (`docs/`, `SPEC`, ADRs, feature files). Only list what reads as a contract.
6. Checks: the fast verify command from `package.json` or CI (lint, typecheck, unit tests), not e2e.
7. Data reset: a seed or reset script if one exists; name it in the reply so the user confirms it is safe to run.
8. Out of scope: any production URL you saw in config.
9. Remote writes: `none`. Base URL not localhost: say in the reply that `/qa` will not delete, pay, email or publish there until this line allows it.

Shape: `context/CONTEXT.md.example` if it exists, else these sections in order: `## App` (Base URL, Browser, Start command, Checks, Remote writes), `## Specs`, `## Auth` (Method, Login route), `## Test accounts` (Credentials: env, account lines), `## Data states`, `## Data reset`, `## Out of scope`, `## Known quirks`.

## Then, in both cases
- Add `qa-output/` and `.playwright-mcp/` to `.gitignore`, each if it is not there, on a new line.
- `playwright`: if neither `.mcp.json` nor `claude mcp list` shows a `playwright` server, tell the user to run
  `claude mcp add playwright -- npx @playwright/mcp@0.0.79 --headless --isolated`
  and to restart Claude Code.
- `chrome`: no `mcp__claude-in-chrome__*` tools: tell the user to connect the Claude in Chrome extension. Either way, say: use a testing profile, sign in to the app there, allow the extension on `<Base URL origin>` only, and stay at the screen while `/qa` runs.

Reply in at most 8 lines: what was written or checked, each remaining TODO, and last `next: fill the TODOs, then /qa task: <what you changed>` (or `next: /qa task: <what you changed>` when nothing is left).
