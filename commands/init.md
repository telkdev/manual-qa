---
description: Draft or check context/CONTEXT.md for /qa from the repo
argument-hint: (no arguments)
model: sonnet
---

# qa-init

You write only `context/CONTEXT.md`, and `qa-output/` and `.playwright-mcp/` to `.gitignore`. No credential value goes anywhere, only variable names. Do not start the app, install anything or edit code.

## Ask once
One AskUserQuestion for what is unset. Cannot ask: first options, and say so.
- No `Browser:` line, written under `## App`: `playwright` (default) - its own window, fresh profile; `chrome` - the user's real Chrome, via Claude in Chrome.
- A sign-in and no `Method:` (drafting: after step 2): `manual` (default) - the user signs in in /qa's window; `env` (Playwright) - /qa signs in from env vars; `sso` if step 2 finds it. `env`: add `## Test accounts` with `- Credentials: env` and `- Regular user: login from $QA_USER, password from $QA_PASS`; tell the user to set both under `env` in `.claude/settings.local.json`, then restart Claude Code. Never ask for a value.

## If context/CONTEXT.md exists
Write only what you asked. Check it has a real `Base URL`, a start command or a note the app always runs, and `## Auth` with a Method (`env`: `## Test accounts`); any other TODO line: say to fill or delete it. `## Data states` is no longer read: say so once. Reply with what is missing, one line each.

## Otherwise, draft it
Ground every value in a file; name it. Only the Base URL may be `TODO:`. An optional line you cannot ground is `- none` or left out, never a TODO.
1. Base URL and start command: `package.json` scripts, the framework's port config, `.env.example`, `README`.
2. Auth. Grep (`-l`, file names only; never `.env*` but `.env.example`) code and config for SSO: `oauth`, `oidc`, `saml`, `sso`, `auth0`, `okta`, `keycloak`, `cognito`, `msal`, `next-auth` or `passport` with a provider. Found: `Method: sso`, its Login route if it has its own page, `Identity provider:` the issuer origin (`grep -o` the URL only, never Read the file), `SSO button:` its label, if any. Else a login form: the Method asked above, and its route (`login|signin|sign-in`) if grounded. No auth anywhere: `Method: none`. Either way `Signed in when:` a text signed-in pages show without opening a menu (e.g. the user's name), if grounded.
3. Specs: docs that state behaviour as a contract (`docs/`, `SPEC`, ADRs, feature files); none: `- none`.
4. Checks: the fast verify command from `package.json` or CI (lint, typecheck, unit tests), not e2e; none: leave the line out.
5. Data reset: a seed or reset script if one exists; name it in the reply for the user to confirm; none: `- none`.
6. Out of scope: any production URL in config; else `- none`. Known quirks: `- none`.
7. Remote writes: `none`. Base URL not localhost: say `/qa` will not delete, pay, email or publish there until this line allows it.

Order: `## App` (Base URL, Browser, Start command, Checks, Remote writes), `## Specs`, `## Auth` (Method, Login route, SSO button, Identity provider, Signed in when), `## Test accounts` for env, `## Data reset`, `## Out of scope`, `## Known quirks`.

## Then, in both cases
- Add `qa-output/` and `.playwright-mcp/` to `.gitignore` if missing, each on a new line.
- `playwright`: if neither `.mcp.json` nor `claude mcp list` shows a `playwright` server, tell the user to run
  `claude mcp add playwright -- npx @playwright/mcp@0.0.79 --isolated`
  and to restart Claude Code. `--headless` in its args with `manual` or `sso`: say to remove it and restart.
- `chrome`: no `mcp__claude-in-chrome__*` tools: say to connect Claude in Chrome. Either way, say: use a testing profile, sign in to the app there, allow the extension on `<Base URL origin>` only, and stay at the screen while `/qa` runs.

Reply in at most 8 lines: what was written or checked, any TODO left, then - for `manual` or `sso` - `when /qa runs, sign in in the browser window it opens`, and last `next: /qa:run <what you changed>` (TODOs left: `next: fill the TODOs, then /qa:run ...`).
