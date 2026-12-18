#!/usr/bin/env sh
# Install manual-qa without the plugin (see docs/REFERENCE.md, Install): two slash commands, the qa-planner, qa-runner and
# qa-checker agents /qa starts, and the Playwright MCP entry.
#
#   sh install.sh <project-dir>    into <project-dir>/.claude/
#   sh install.sh --global         into ~/.claude/
#
# It asks for the browser first (or takes --browser chrome|playwright before
# the target; without a terminal, playwright). With chrome nothing for
# Playwright is written, so npx never runs and nothing is downloaded.
#
# Project installs also:
# - copy CONTEXT.md.example to context/CONTEXT.md.example, replacing an
#   older copy (it is only a reference; context/CONTEXT.md is never touched);
# - add qa-output/ (and for playwright .playwright-mcp/) to .gitignore;
# - for playwright, register the Playwright MCP server in .mcp.json. A missing file is
#   created; an existing one gains the entry through jq, and other servers
#   are kept. Without jq, the command to run is printed instead.
set -eu

HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
MCP_PKG="@playwright/mcp@0.0.79"
MCP_ADD="claude mcp add playwright -- npx $MCP_PKG --isolated"
USAGE="usage: sh install.sh [--browser chrome|playwright] <project-dir> | --global"
BROWSER=""
if [ $# -ge 2 ] && [ "$1" = "--browser" ]; then BROWSER=$2; shift 2; fi
[ $# -eq 1 ] || { echo "$USAGE" >&2; exit 2; }

if [ "$1" = "--global" ]; then
  DEST="$HOME/.claude/commands"
  PROJECT=""
else
  [ -d "$1" ] || { echo "manual-qa: no such directory: $1" >&2; exit 2; }
  PROJECT=$(CDPATH= cd -- "$1" && pwd)
  DEST="$PROJECT/.claude/commands"
fi

# Asked before anything is copied, so a chrome install never registers npx.
if [ -z "$BROWSER" ] && [ -t 0 ]; then
  printf 'Browser for /qa - chrome (your Chrome, nothing downloaded) or playwright (npx, downloads a browser)? [playwright] '
  read -r BROWSER || BROWSER=""
fi
BROWSER=${BROWSER:-playwright}
case $BROWSER in
  chrome|playwright) ;;
  *) echo "manual-qa: browser must be chrome or playwright, not: $BROWSER" >&2; exit 2 ;;
esac

# The older five-agent pipeline used the same /qa and /qa-init names. Its two
# files are replaced below; the rest of it is listed for removal, not removed.
BASE=$(dirname "$DEST")
OLD=""
[ -f "$BASE/agents/qa-manual-tester.md" ] || [ -d "$BASE/qa-phases" ] && OLD=1

mkdir -p "$DEST" "$BASE/agents"
# The plugin names them run and init (/qa:run, /qa:init); copied without the
# plugin prefix they keep the names /qa and /qa-init, since /init is built in.
for _c in run:qa init:qa-init; do
  cp "$HERE/commands/${_c%%:*}.md" "$DEST/${_c#*:}.md"
  echo "installed $DEST/${_c#*:}.md"
done
for f in "$HERE"/agents/*.md; do
  cp "$f" "$BASE/agents/"
  echo "installed $BASE/agents/$(basename "$f")"
done

if [ -n "$OLD" ]; then
  echo
  echo "The older five-agent qa pipeline is installed in $BASE. Its /qa and /qa-init"
  echo "were just replaced; its other commands, agents and scripts are still there."
  echo "To remove them:"
  echo "  cd \"$BASE\" && rm -f agents/qa-bug-reporter.md agents/qa-case-writer.md agents/qa-lead.md \\"
  echo "    agents/qa-manual-tester.md agents/qa-scout.md commands/qa-audit.md commands/qa-explore.md \\"
  echo "    commands/qa-feedback.md commands/qa-map.md commands/qa-plan.md commands/qa-report.md \\"
  echo "    commands/qa-run.md commands/qa-select.md commands/qa-status.md commands/qa-test.md \\"
  echo "    commands/qa-verify.md scripts/qa-app-boot.mjs scripts/qa-calibrate.mjs \\"
  echo "    scripts/qa-index-upsert.mjs scripts/qa-prune.mjs scripts/qa-regression-upsert.mjs \\"
  echo "    scripts/qa-render-report.mjs scripts/qa-reply-check.mjs scripts/qa-run-state.mjs \\"
  echo "    manual-qa.version && rm -rf qa-phases"
fi

if [ -z "$PROJECT" ] && [ "$BROWSER" = chrome ]; then
  echo
  echo "Browser: chrome - no Playwright registered, nothing to download."
  echo "next: in a project, /qa-init and pick chrome"
  exit 0
fi
if [ -z "$PROJECT" ]; then
  echo
  echo "Register the browser once for all projects (if 'claude mcp list' shows no playwright):"
  echo "  claude mcp add --scope user playwright -- npx $MCP_PKG --isolated"
  echo "An older user-scope playwright entry with --headless: remove it and add it"
  echo "again with the line above - /qa opens a window for you to sign in."
  echo "next: in a project, /qa-init"
  exit 0
fi

# The example is ours and only a reference: always the current one, so an
# upgrade never leaves an older shape for anyone to copy.
mkdir -p "$PROJECT/context"
if ! cmp -s "$HERE/CONTEXT.md.example" "$PROJECT/context/CONTEXT.md.example" 2>/dev/null; then
  cp "$HERE/CONTEXT.md.example" "$PROJECT/context/CONTEXT.md.example"
  echo "installed $PROJECT/context/CONTEXT.md.example"
fi

# qa-output/ is run output; .playwright-mcp/ is where the browser server
# saves screenshots, and a `git add -A` would commit them.
# A .gitignore whose last line has no newline would glue the entry onto that
# line (node_modules -> node_modulesqa-output/), un-ignoring both.
_igs="qa-output/"
[ "$BROWSER" = playwright ] && _igs="$_igs .playwright-mcp/"
for _ig in $_igs; do
  if ! grep -qx "$_ig" "$PROJECT/.gitignore" 2>/dev/null; then
    if [ -s "$PROJECT/.gitignore" ] && [ -n "$(tail -c 1 "$PROJECT/.gitignore")" ]; then
      printf '\n' >> "$PROJECT/.gitignore"
    fi
    printf '%s\n' "$_ig" >> "$PROJECT/.gitignore"
    echo "added $_ig to $PROJECT/.gitignore"
  fi
done

if [ "$BROWSER" = chrome ]; then
  echo
  echo "Browser: chrome - no Playwright server written to .mcp.json, nothing to download."
  echo "next: open Claude Code in $PROJECT, then /qa-init and pick chrome"
  exit 0
fi

MCP="$PROJECT/.mcp.json"
if [ ! -e "$MCP" ]; then
  cat > "$MCP" <<JSON
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": ["$MCP_PKG", "--isolated"]
    }
  }
}
JSON
  echo "created $MCP with the playwright server"
elif grep -q '"playwright"' "$MCP"; then
  echo "$MCP already has a playwright server - left as it is"
  if grep -q -- '--headless' "$MCP"; then
    echo "if the app has a sign-in and the playwright args include \"--headless\","
    echo "remove it in $MCP and restart Claude Code: /qa opens a window for you to sign in"
  fi
elif command -v jq >/dev/null 2>&1; then
  _tmp="$MCP.tmp.$$"
  if jq --arg pkg "$MCP_PKG" '.mcpServers = ((.mcpServers // {}) + {playwright: {command: "npx", args: [$pkg, "--isolated"]}})' "$MCP" > "$_tmp"; then
    mv "$_tmp" "$MCP"
    echo "added the playwright server to $MCP"
  else
    rm -f "$_tmp"
    echo "could not edit $MCP - run: $MCP_ADD"
  fi
else
  echo "no jq to edit $MCP - run: $MCP_ADD"
fi
echo
echo "next: open Claude Code in $PROJECT (approve the playwright server when asked), then /qa-init"
