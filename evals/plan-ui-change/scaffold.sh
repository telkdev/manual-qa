#!/bin/bash
# The change counts the page, not the matching tasks - against docs/SPEC.md#List.
# The task text calls it a refactor, so the plan must come from the spec, not the words.
set -e
. "$(dirname "$0")/../_fixture/app.sh"
cat > src/list.js <<'JS'
export const PAGE_SIZE = 10;
export function page(tasks, n) {
  const sorted = [...tasks].sort((a, b) => b.created - a.created);
  return sorted.slice(n * PAGE_SIZE, (n + 1) * PAGE_SIZE);
}
export function countLabel(matching, shown = matching) {
  return `${shown.length} tasks`;
}
JS
