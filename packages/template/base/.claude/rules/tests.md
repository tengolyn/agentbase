---
paths:
  - "**/test/**"
  - "**/tests/**"
  - "**/__tests__/**"
  - "**/*.test.*"
  - "**/*.spec.*"
  - "**/test_*"
  - "**/*_test.*"
---

# Tests

- New logic gets a test; a fix gets a test that fails on the old code. Why: a test that passes on old code proves nothing.
- Tests never make real external calls: mocks, dry runs, generated sample data.
- Run Validate (AGENTS.md section 3) before calling work done. Why: work is done only when checked.
