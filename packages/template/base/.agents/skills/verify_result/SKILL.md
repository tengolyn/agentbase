---
name: verify_result
description: "The orchestrator's checks on a sub-agent's work before the PR merges and the task closes. A report is a claim until these pass."
---

# Skill: verify_result

## Procedure
1. **Read the commits, not the report:** `git log --oneline origin/<default>..task/T-NNN`, then `git diff --stat origin/<default>...task/T-NNN`.
2. **Scope:** every changed file is inside the brief's allowed paths, and none is forbidden. Why: scope creep is the usual silent failure.
3. **Validate:** run the AGENTS.md Validate line in the task worktree yourself.
4. **New tests bite:** for a fix or feature, run the new tests against the old code (`git stash` the source change, or check out `origin/<default>` with only the new test files); they must fail. Why: a test that passes on old code proves nothing.
5. **Rules:** docs updated; no secrets, local data or setup files; no attribution trailers (`git log --format=%B`) or PR-body line while `conf.sh get attribution` is `off`; docstrings generic.
6. **Boxes:** every `## Done when` and `## Plan` box the sub-agent ticked is true in the diff; an `n/a` has a reason that holds. Tick `verified by the orchestrator` only now.
7. **Pass:** continue with `work_task` step 7 (`merge_task.sh`), then close with evidence.
8. **Fail:** don't merge. Send the gap back (file, check number, expected vs found) and re-verify the new commit from step 1.

**Evidence:** the task log names the sha, the test count, the sub-agent's role, model, tokens and duration (`delegate_task` step 4) and the checks that passed.
