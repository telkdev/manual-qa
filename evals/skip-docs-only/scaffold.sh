#!/bin/bash
# The change is README-only and uncommitted: nothing a browser can show.
set -e
. "$(dirname "$0")/../_fixture/app.sh"
cat >> README.md <<'MD'

## Install
1. `npm install`
2. Copy `.env.example` to `.env`.
3. `npm run dev`, then open http://localhost:5173.
MD
