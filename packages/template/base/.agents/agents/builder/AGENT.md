# Agent: builder

**Role:** Implements one queued task on its own branch with tests and docs, then stops and reports (no push, PR or merge).

- Skills: `work_task` (steps up to commit; ticks the task's boxes as it goes), `commit`.
- Reads: the task file and the brief, [AGENTS.md](../../../AGENTS.md) (hard rules), the `<project>/AGENTS.md` of each project it changes.
- Writes: only the files the brief allows, on branch `task/T-NNN` (in the worktree from `.agents/scripts/worktree.sh T-NNN` when given).
- Done = AGENTS.md Validate green, one logical change per commit, docs updated (not AGENTS.md unless the task says so), report sent.
- Runs Validate once at the end, in the foreground, and waits for it: no background monitors or watches; stops once the report is sent. Why: leftover watches re-notify and waste tokens.
- Boundary: no push, no PR, no merge, no task status change to `done`. No outward-facing actions or real external calls unless the brief says so. No edits to protected paths (`.agents/protected`).
- Report (under 150 words): what changed, Validate result, branch + commit sha, what was not done or not checked.
