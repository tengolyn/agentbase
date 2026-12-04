---
name: improve_setup
description: "When a manual procedure repeats or a sub-agent fails the same way twice, define the script, skill or rule that removes it, get the owner's approval, then build it."
---

# Skill: improve_setup

## Procedure
1. **Trigger** (any one): the orchestrator runs the same multi-step procedure by hand a second time; a sub-agent fails the same way twice (same gap in `verify_result`, same missed rule); a script the work relies on lives outside the repo (scratchpad, `/tmp`, a sibling folder). Why: hand steps drift and vanish with the session.
2. **Pick the owner** (one fact, one place):

   | what repeats | becomes | where |
   |---|---|---|
   | a deterministic sequence of commands | a script, executable, usage in its header | `.agents/scripts/` (dev workflow) or the app's own CLI (product behaviour) |
   | a procedure with judgment and a clear end | a skill (`create_skill`) | `.agents/skills/<name>/` |
   | standing duties for a sub-agent | a role (`create_agent`) or a line in an existing role | `.agents/agents/<role>/` |
   | a recurring builder or reviewer miss | a line in the role, `delegate_task` or `verify_result` | that file |
   | a rule for everyone | an AGENTS.md line | report |

3. **Define the proposal:** trigger with evidence (task ids, the two occurrences), what it becomes and where (step 2), the exact lines or the script's usage, cost to build.
4. **Owner approval (hard rule):** nothing is built before the owner's OK. Owner in the session → present the proposal in one short block and wait. No owner (task loop) → `add_task` with the proposal as its goal and a `## Holds` line `owner approval (improve_setup)`; the loop skips it until the owner lifts the hold. Rejected → log the reason in the triggering task, so it is not proposed again.
5. **Build after the OK:** small (a skill step, a role line) → on a branch in this session; larger (a script with tests) → `add_task`, then build or delegate it. PR `setup-change: owner YYYY-MM-DD`.
6. **Wire it in:** list it in `.agents/README.md`, name it in the roles that use it, point the old ad-hoc location at it or delete the ad-hoc copy. A script with logic gets a test. Validate passes.

**Evidence:** the proposal and the owner's OK (date) in the task log before the first commit; the commit that adds the script, skill or role; its `.agents/README.md` row.
