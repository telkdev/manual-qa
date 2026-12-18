# Sourced by each case's scaffold: a tiny app repo with a filled CONTEXT.md.
# Not a case: no prompt.md here.
set -e
git init -q -b main .
git config user.email eval@example.test
git config user.name eval
mkdir -p context docs src
cat > context/CONTEXT.md <<'CTX'
# QA context
- Base URL: http://localhost:5173
- Browser: playwright
- Start command: npm run dev
- Remote writes: none

## Specs
- docs/SPEC.md

## Auth
- Method: none

## Out of scope
- The admin pages.

## Known quirks
- The first load after a restart takes about 3 seconds.
CTX
cat > docs/SPEC.md <<'SPEC'
# Tasks app

## Search
Search matches task titles, ignoring case. An empty search shows every task.

## List
The list shows 10 tasks a page, newest first. The count above the list is the
number of tasks matching the current search, not the number on the page.

## Export
There is no export yet.
SPEC
cat > src/search.js <<'JS'
export function matches(task, query) {
  if (!query.trim()) return true;
  return task.title.toLowerCase().includes(query.trim().toLowerCase());
}
JS
cat > src/list.js <<'JS'
export const PAGE_SIZE = 10;
export function page(tasks, n) {
  const sorted = [...tasks].sort((a, b) => b.created - a.created);
  return sorted.slice(n * PAGE_SIZE, (n + 1) * PAGE_SIZE);
}
export function countLabel(matching) {
  return `${matching.length} tasks`;
}
JS
cat > README.md <<'MD'
# Tasks app
Run `npm run dev`.
MD
git add -A
git commit -q -m "Tasks app"
