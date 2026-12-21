---
enforce: [before-finishing]
work: [shape, write]
summary: Keep each concern in its own file, combined by an orchestrator.
---

# Compose, don't merge

- Each concern stays a standalone, single-purpose file, testable alone.
- "They always run together" is a reason to orchestrate, not to merge.
