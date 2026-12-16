---
name: delegate_task
description: "Pick the sub-agent, model and effort for a piece of work and write its brief (scout, builder or reviewer). Use before every delegation; pair with `verify_result`."
---

# Skill: delegate_task

## Procedure
1. **Check it is delegable:** bounded, verifiable, files disjoint from other running work, no owner-only action, no hold. Why: overlapping files make merge conflicts and lost work.
   - Not for an edit of a few lines or anything faster to do than to brief: do it yourself. Why: a sub-agent starts cold and re-reads the code; fan-outs measure 2.6-6x the tokens of doing the work in sequence and are rarely faster.
   - Delegate few, large, bounded pieces; never split tightly coupled work across sub-agents. One builder per independent task; at most the AGENTS.md costly-steps cap running at once.
   - **Reading is delegated:** a question that needs more than a few file reads or a broad search goes to `scout`, not the orchestrator's own context. Why: every file the orchestrator reads is re-read on each later turn, on the most expensive model. <!-- part:scout -->
2. **Brief.** A builder or reviewer starts cold, so fill every part:
   - **Task:** id, goal, done-when (paste them from the task file), and the task file's path (`.agents/state/tasks/active/T-NNN.md`; `worktree.sh` links the state folder in, so the path is the same there): the sub-agent ticks its `## Plan` and `## Done when` boxes in it as it goes.
   - **Files:** allowed paths; forbidden paths (always the AGENTS.md protected paths, and other agents' files).
   - **Where:** `.agents/scripts/worktree.sh T-NNN` (prints the path); work only there.
   - **Limits:** no push, PR, merge or task close; no outward-facing actions or real external calls unless stated; any active hold, copied word for word.
   - **Stop rule:** when blocked, or after two failed attempts at the same thing, stop and report. Never force.
   - **Report:** results written to files; the reply gives their paths plus under 150 words: what changed, Validate result, branch and sha, what was not done or not checked.
   - **Scout brief:** only the question, where to look and the answer shape (paths + excerpts). <!-- part:scout -->
3. **Pick role, model, effort.** Defaults per role in `.claude/link_params.json` (Claude Code; other tools: their own setting); pass a model on the spawn only to change it. Pick by **what a wrong answer costs**, not by how hard the work looks: an error `verify_result` or Validate catches can go to a lower tier; a decision that is hard to undo stays with the orchestrator. Never a lower bar to save tokens.

   | work | role | model, effort |
   |---|---|---|
   | find, read, summarise, log triage, status | `scout` | `haiku`, low | <!-- part:scout -->
   | mechanical edit: rename, link fix, regenerate a generated file | `builder` + model `haiku` | `haiku`, low |
   | bounded code with a clear done-when (feature, fix, tests, one-module refactor) | `builder` | `sonnet`, medium |
   | review a branch against its task | `reviewer` | `sonnet`, high | <!-- part:reviewer -->
   | intent, plan, design, cross-module or contract change, security, final verification | orchestrator itself | its own (strongest) |

   - Never the built-in `Explore` or `general-purpose` agents: they run on the main session's model (Explore on Opus on subscription plans). Use the roles above; `CLAUDE_CODE_SUBAGENT_MODEL` (`.claude/settings.json`) catches any other spawn.
   - **Escalate:** a sub-agent that hits the stop rule is re-spawned one tier up (model, else effort) with its report in the brief, not retried on the same tier.
   - **Measure:** `python3 .agents/scripts/usage_report.py` shows the model mix and the orchestrator's share; a share that stays high is a `capture_feedback` data point. <!-- part:usage-report -->
4. **Spawn** with the matching role (`.claude/agents/<role>.md`). Log a line in the task with role and model; when it finishes, add its usage (role, model, tokens, duration) from the spawn result. Work on something else meanwhile; when it reports, verify on your own (`verify_result`).

**Evidence:** a builder or reviewer brief has all six parts; the task log names the sub-agent, its model and effort, and after it finishes its tokens and duration.
