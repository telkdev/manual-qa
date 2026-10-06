---
description: Draft or check context/CONTEXT.md for /qa from the repo
argument-hint: (no arguments)
model: sonnet
---

# qa-init

You write only `context/CONTEXT.md`, and `qa-output/` and `.playwright-mcp/` to `.gitignore`. No credential goes anywhere: the user signs in. Do not start the app, install anything or edit code.

## Browser - once
No `Browser:` line yet: ask the user (AskUserQuestion) and write the answer as `- Browser:` under `## App`. Cannot ask: write `playwright` and say so.
- `playwright` (default): a separate browser window with a fresh profile; the user signs in there once per Claude Code session; nothing touches their own browser;
- `chrome`: Claude in Chrome - the user's real Chrome and its signed-in session, held to the app's site, one tab of its own, cookies untouched.

## If context/CONTEXT.md exists
Do not rewrite it beyond that line. Check it has a real `Base URL`, a start command or a note that the app always runs, and `## Auth` with a Login route, or `Method: none`. A `## Test accounts` or `## Data states` section is no longer read: say so once. Reply with what is missing, one line each, then the summary line below.

## Otherwise, draft it
Ground every value in a file and note the file. Only what `/qa` cannot run without may be `TODO:` - the Base URL, and the Login route when there is a sign-in. An optional line you cannot ground is `- none` or left out, never a TODO.
1. Base URL and start command: `package.json` scripts (dev/start), the framework config for the port, `.env.example`, `README`.
2. Auth. Grep code and config for SSO: `oauth`, `oidc`, `saml`, `sso`, `auth0`, `okta`, `keycloak`, `cognito`, `msal`, `next-auth` or `passport` with a provider. Found: `Method: sso`, its Login route, `Identity provider:` the issuer or domain origin from config or `.env.example` (an origin, never a secret), `SSO button:` the label of the control that starts it, if any. Else a login form: `Method: manual` and its route (`login|signin|sign-in`). No auth anywhere: `Method: none`. Either way `Signed in when:` a text only signed-in pages show (a "Sign out" control), if grounded.
3. Specs: docs that state behaviour as a contract (`docs/`, `SPEC`, ADRs, feature files); none: `- none`.
4. Checks: the fast verify command from `package.json` or CI (lint, typecheck, unit tests), not e2e; none: leave the line out.
5. Data reset: a seed or reset script if one exists; name it in the reply so the user confirms it is safe to run; none: `- none`.
6. Out of scope: any production URL you saw in config; else `- none`. Known quirks: `- none`.
7. Remote writes: `none`. Base URL not localhost: say in the reply that `/qa` will not delete, pay, email or publish there until this line allows it.

Shape: these sections in order: `## App` (Base URL, Browser, Start command, Checks, Remote writes), `## Specs`, `## Auth` (Method, Login route, SSO button, Identity provider, Signed in when), `## Data reset`, `## Out of scope`, `## Known quirks`.

## Then, in both cases
- Add `qa-output/` and `.playwright-mcp/` to `.gitignore`, each if it is not there, on a new line.
- `playwright`: if neither `.mcp.json` nor `claude mcp list` shows a `playwright` server, tell the user to run
  `claude mcp add playwright -- npx @playwright/mcp@0.0.79 --isolated`
  and to restart Claude Code. `--headless` in its args and a sign-in: say to remove it and restart Claude Code.
- `chrome`: no `mcp__claude-in-chrome__*` tools: tell the user to connect the Claude in Chrome extension. Either way, say: use a testing profile, sign in to the app there, allow the extension on `<Base URL origin>` only, and stay at the screen while `/qa` runs.

Reply in at most 8 lines: what was written or checked, any TODO left, then - when Method is not `none` - `when /qa runs, sign in in the browser window it opens`, and last `next: /qa <what you changed>` (or `next: fill the TODOs, then /qa <what you changed>`).
