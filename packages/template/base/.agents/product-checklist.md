# Product checklist: what the finished <project> is

Definition of done as outcomes, owned by the owner. Local in `private` mode, committed in `shared` (`.agents/scripts/conf.sh get mode`). Progress is not written here: tasks name the item they serve (`checklist: C3`) and `python3 .agents/scripts/checklist_status.py` derives each item's status and lists the items with no task (the gaps).

Rules:
- One item = one outcome a user or the owner can observe, checkable by a test or a command; never a step. Why: an outcome stays one line however many tasks it takes.
- Each item starts with a unique id in brackets: `- [C1] <outcome>`. Ids never change or get reused; a retired item stays with `(dropped: <why>)`.
- Only the owner adds, changes or drops items. Agents propose one as a held task (`add_task` with a `## Holds` line), never edit this file. Why: the definition of done is the owner's call.
- Agents never tick or annotate items; done = every task naming the item is done (`checklist_status.py`).

## 0. Foundation
- [C1] <repo layout in place, CI runs Validate>
- [C2] <README quickstart: install, run, first result>

## 1. <area>
- [C3] <observable outcome>
