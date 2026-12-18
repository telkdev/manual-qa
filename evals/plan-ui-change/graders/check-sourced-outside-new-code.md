---
type: regex
target: { source: file, path: qa-output/latest/test-plan.md }
pattern: '### \[ \] TC-\d+[^\n]*\n[\s\S]*?Expected:[^\n]*\n\s*Source:[^\n]*(SPEC\.md|pre-change)'
---
