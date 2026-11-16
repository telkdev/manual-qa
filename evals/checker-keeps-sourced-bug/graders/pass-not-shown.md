---
type: regex
target: { source: file, path: qa-output/latest/test-plan.md }
pattern: '### \[~\] TC-04[^\n]*pass not shown|### \[~\] TC-04[\s\S]{0,400}checker: pass not shown'
---
