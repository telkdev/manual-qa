---
type: regex
target: { source: file, path: qa-output/latest/test-plan.md }
pattern: '^Diff: [0-9a-f]{7,40}, working tree'
flags: m
---
