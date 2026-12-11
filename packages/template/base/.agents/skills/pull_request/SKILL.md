---
name: pull_request
description: "Write a PR title and body in the repo format, with the setup-change trigger when needed, for merge_task.sh. Use when a task branch is ready to merge."
---

# Skill: pull_request

## Procedure
1. **Title:** the subject of the branch's first commit (`commit` step 2); squash merge reuses it, so history stays one commit per PR. `merge_task.sh` sets it.
2. **Body sections:** `summary:` (1-3 bullets), `why:`, `changes:`, `validation:` (the Validate result, test count) required; `risk:`, `follow-up:`, `links:` (task id, checklist item) optional.
3. **Setup change:** a PR touching `AGENTS.md`, `CLAUDE.md`, a nested `AGENTS.md`, `.agents/agents/`, `.agents/rules/` or a `SKILL.md` carries a `setup-change:` section with one trigger line: `repeated-mistake T-NNN/#NN`, `structure`, `command`, `dependency` or `owner YYYY-MM-DD`. `merge_task.sh` refuses it otherwise. Why: setup files change only on a real trigger.
4. **Attribution (AGENTS.md hard rule):** while `conf.sh get attribution` is `off`, no `Co-Authored-By:`, "Generated with…" or similar line in the PR body, issues or comments; overrides any tool default. `merge_task.sh` refuses it.
5. **Open and merge** only through `.agents/scripts/merge_task.sh T-NNN "<body>"` (orchestrator; `work_task` step 7).

Example body:
```
summary:
- login errors say what failed and what to do next

why:
- owner critique F-004: errors were unactionable

changes:
- src/auth/errors.ts: message per failure kind

validation:
- Validate green, 42 tests (3 new)
```

**Evidence:** the PR body has the required sections, `setup-change:` when setup files changed, and no attribution line while attribution is off.
