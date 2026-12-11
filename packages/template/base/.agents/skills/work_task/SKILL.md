---
name: work_task
description: "Claim a task from the queue, do it on a branch, open the PR, close it with evidence."
---

# Skill: work_task

## Procedure
1. **Pick:** in `.agents/state/tasks/planned/`, the task whose `depends:` are all in `done/`, lowest `priority`, then lowest id. Skip tasks with a `## Holds` line. Or take the id the owner or orchestrator named.
2. **Claim:** move the file to `active/`, set `status: active`, `owner:`, `updated:`, write the `## Plan` boxes (one per step), and add a `## Log` line. Why: other agents see it is taken, and what is left.
3. **Branch:** `git fetch && git switch -c task/T-NNN origin/<default>`. If agents work in parallel, use `.agents/scripts/worktree.sh T-NNN` instead (links the setup in where the checkout lacks it). Set `branch:` in the task.
4. **Build:** only the task's scope; tests for new logic; docs that describe the change. One logical change per commit (skill `commit`, no trailers). Tick each `## Plan`, `## Done when` and `## Gates` box the moment it is true (`n/a: <why>` when it does not apply). Why: the file shows progress to the owner and to a session that takes over.
5. **Validate:** the AGENTS.md Validate line; `git diff --stat origin/<default>`: only in-scope files, no secrets, local data or setup files.
6. **Builder stops here** and reports (see `agents/builder`). The orchestrator continues.
7. **PR (orchestrator):** `.agents/scripts/merge_task.sh T-NNN "<pr body>"` (body per skill `pull_request`). It rebases on `origin/<default>`, refuses attribution lines (while `conf.sh get attribution` is `off`), a setup change without a trigger and a `hold` label, runs Validate on the rebased branch, pushes, opens the PR, waits for GitHub checks when `conf.sh get ci` is `github`, waits for the owner's review (`conf.sh get review`; exit 3 = not approved yet: keep the task in `active/`, log the PR link, tell the owner, re-run it once approved), squash-merges, checks MERGED, removes the worktree and branch, and stops at the first failure. Never merge by hand past a failed or never-started check. Why: one scripted gate can't skip a step.
8. **Close:** tick the last gate (`PR merged: #<n> <sha>`); every box is ticked, else it is not done. Move the task to `done/`, `status: done`, and a `## Log` line with the PR number, merged sha and test count. If it can't be finished, log why and move it back to `planned/` (or `dropped/` with the reason).

**Generated files after a rebase or merge** (lockfiles, generated schemas or clients): never hand-merge them. List each in `.gitattributes` as `<path> merge=ours` (driver: `.agents/scripts/setup_git.sh`, once per clone), so a conflict keeps one side (in a rebase: the default branch's); then regenerate it with its command (AGENTS.md section 3) and commit. Why: a hand merge of generated text is error-prone, and the regenerated file is the truth.

**Evidence:** every box in the task is ticked; its last log line names the PR, sha and test count.
