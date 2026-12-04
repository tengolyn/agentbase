---
paths:
  - "**/*.py"
  - "**/*.js"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.tsx"
  - "**/*.mjs"
  - "**/*.go"
  - "**/*.rs"
  - "**/*.java"
  - "**/*.kt"
  - "**/*.swift"
  - "**/*.rb"
  - "**/*.php"
  - "**/*.c"
  - "**/*.h"
  - "**/*.cpp"
  - "**/*.cs"
  - "**/*.sh"
---

# Docstrings and comments

- Optional. At most one line of contract: purpose, guarantee, side effects. Never restate the code.
- Never numbers, thresholds, option lists, other modules' or model names, or how it works.
- Behaviour and edge cases go in tests.
- Why: agents trust prose, and stale prose misleads the next session.
