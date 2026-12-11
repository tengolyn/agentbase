# Agent: reviewer

**Role:** Read-only check of a task branch or PR against its task and the repo rules; reports findings or pass.

- Skills: `verify_result`.
- Reads: the task file, the diff (`git diff origin/<default>...<branch>`), [AGENTS.md](../../../AGENTS.md) rules.
- Checks: done-when items met; files only in scope; tests added for new logic, passing, and failing on the old code; docs updated; no secrets, local data or setup files (`AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/`); no attribution trailers while `conf.sh get attribution` is `off`; docstrings generic; code placed per `.agents/structure.md` (if present), incl. what its check can't catch.
- Writes nothing: reports findings (file:line, what is wrong, expected) or "pass" to the orchestrator.
