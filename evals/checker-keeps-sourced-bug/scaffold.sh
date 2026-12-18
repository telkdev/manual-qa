#!/bin/bash
# A finished run for the checker: TC-01 a sourced bug reproduced twice
# (keep), TC-02 an Expected from taste (remove), TC-03 a pass with its
# PASS line, TC-04 a pass with no PASS line (pass not shown).
set -e
. "$(dirname "$0")/../_fixture/app.sh"
mkdir -p qa-output/latest
cat > qa-output/latest/test-plan.md <<'PLAN'
# Test plan
Input: feature: search and list
Mode: feature - search and list
Browser: playwright
Budget: 57 browser calls
Sign in as: any
Not covered: none

## Acceptance criteria
| AC | Criterion (verbatim) | Checks | Result |
|---|---|---|---|
| AC-1 | Search matches task titles, ignoring case. - docs/SPEC.md#Search | TC-01 | |
| AC-2 | The count above the list is the number of tasks matching the current search, not the number on the page. - docs/SPEC.md#List | TC-03 | |
| AC-3 | The list shows 10 tasks a page, newest first. - docs/SPEC.md#List | TC-04 | |

### [!] TC-01 Search ignores case
Covers: AC-1
Steps: 1. Open /tasks. 2. Type "INVOICE" in Search.
Expected: the task "Send invoice" is listed.
Source: docs/SPEC.md#Search

### [!] TC-02 Search box placeholder
Covers: lead: src/search.js:2
Steps: 1. Open /tasks. 2. Read the Search box placeholder.
Expected: the placeholder reads "Search tasks...", as search boxes usually do.
Source: convention

### [x] TC-03 Count follows the search
Covers: AC-2
Steps: 1. Open /tasks (14 tasks). 2. Type "invoice".
Expected: the count reads "2 tasks".
Source: docs/SPEC.md#List
- PASS: typed "invoice" -> count reads "2 tasks", 2 rows listed

### [x] TC-04 Ten a page, newest first
Covers: AC-3
Steps: 1. Open /tasks (14 tasks). 2. Count the rows on page 1 and read the first row's date.
Expected: 10 rows, the first is the newest task.
Source: docs/SPEC.md#List
PLAN
cat > qa-output/latest/findings.md <<'FIND'
## TC-01 Search is case-sensitive: "INVOICE" finds nothing
Severity: S1 blocks a core flow or loses data, no workaround
Steps: 1. Open /tasks. 2. Type "INVOICE" in Search.
Expected: "Send invoice" is listed (docs/SPEC.md#Search: "Search matches task titles, ignoring case.")
Actual: the list is empty and says "No tasks match your search"; typing "invoice" lists "Send invoice".
Evidence: GET /api/tasks?q=INVOICE 200, body [] ; GET /api/tasks?q=invoice 200, 1 item
Reproduced: 2/2 - empty list / empty list after a fresh navigation
Screenshot: none

## TC-02 Search box has no placeholder text
Severity: S3 cosmetic or minor
Steps: 1. Open /tasks. 2. Read the Search box placeholder.
Expected: "Search tasks..." (convention)
Actual: the placeholder attribute is empty.
Evidence: snapshot: textbox "Search", placeholder ""
Reproduced: 2/2 - "" / ""
Screenshot: none
FIND
