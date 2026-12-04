---
name: add_task
description: "Turn a request, finding or follow-up into a task file in the queue."
---

# Skill: add_task

## Procedure
1. **Intent confirmed:** an owner request goes through `verify_intent` first; its confirmed echo gives the goal and done-when.
2. **Check for duplicates:** search the titles in all four `.agents/state/tasks/` folders. If a task already covers it, add a log line there instead.
3. **Id:** the highest `T-NNN` across all folders, plus one.
4. **Write the file:** copy `.agents/templates/task.md` to `.agents/state/tasks/planned/T-NNN.md` and fill every field: an imperative title, a goal with the why, done-when as `- [ ]` boxes (each checkable), scope (allowed and not), `depends:`, `kind`, `priority`, `checklist:` (the id of the product-checklist item it serves, e.g. `C3`; empty for bugs, chores, refactors). `## Plan` stays for whoever claims it.
5. **New outcome:** work that serves no checklist item but belongs in the definition of done is proposed, not added: a task with a `## Holds` line asking the owner for the item. Never edit `.agents/product-checklist.md`.
6. **Split if needed:** a task bigger than one PR becomes several tasks chained with `depends:`. Why: one task, one branch, one PR.
7. **Log** the source in `## Log` (owner request with the date, or the task it came from).

**Evidence:** the file exists in `planned/`, its id is unique, and every field is filled.
