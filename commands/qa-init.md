---
description: Draft or check context/CONTEXT.md for /qa - grounded values from the repo, TODO for the rest
argument-hint: (no arguments)
model: sonnet
---

# qa-init

Get this project ready for `/qa`. You write only `context/CONTEXT.md`, and `qa-output/` to `.gitignore`. Never write a credential value anywhere - variable NAMES only. Do not start the app, install anything or edit code.

## If context/CONTEXT.md exists
Do not rewrite it. Check it has: a real `Base URL` (not a placeholder), a start command or a note that the app is always running, `## Auth` with a login route (or `Method: none`), at least one `## Test accounts` line whose variable names are set in this shell (`printenv NAME >/dev/null && echo set` - never print the value). Reply with what is missing, one line each, then the summary line below.

## Otherwise, draft it
Ground every value in a file and note the file; anything you cannot ground is `TODO:`.
1. Base URL and start command: `package.json` scripts (dev/start), the framework config (vite, next, nuxt, angular, django, rails...) for the port, `.env.example`, `README`.
2. Login route: Grep the router or pages for `login|signin|sign-in|auth`. No auth anywhere: `Method: none`.
3. Test accounts: variable names from `.env.example`, `README` or e2e test setup (`QA_`, `E2E_`, `TEST_` prefixes). None found: `$QA_USER` / `$QA_PASS` with a TODO to set them.
4. Specs: existing docs that state behaviour (`docs/`, `SPEC`, `REQUIREMENTS`, ADRs, feature files). Only list what reads as a contract.
5. Checks: the fast verify command from `package.json` or the CI config (lint, typecheck, unit tests) - not e2e suites.
6. Data reset: a seed or reset script if one exists.
7. Out of scope: any production URL you saw in config.
8. Remote writes: `none`. If the Base URL is not localhost, say in the reply that `/qa` will not delete, pay, email or publish there until this line lists what it may do.

Write it in the shape of `context/CONTEXT.md.example` if that file exists, otherwise these sections in this order: `## App` (Base URL, Start command, Checks, Remote writes), `## Specs`, `## Auth` (Method, Login route), `## Test accounts` (Credentials: env, account lines), `## Data reset`, `## Out of scope`, `## Known quirks`.

## Then, in both cases
- Add `qa-output/` to `.gitignore` if it is not there.
- Browser: if neither `.mcp.json` nor `claude mcp list` shows a `playwright` server, tell the user to run
  `claude mcp add playwright -- npx @playwright/mcp@0.0.79 --headless --isolated`
  and to restart Claude Code.

Reply in at most 8 lines: what was written or checked, each remaining TODO, and last `next: fill the TODOs, then /qa task: <what you changed>` (or `next: /qa task: <what you changed>` when nothing is left).
