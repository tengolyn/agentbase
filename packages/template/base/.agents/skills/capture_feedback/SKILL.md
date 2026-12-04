---
name: capture_feedback
description: "Record every owner critique with its data points in .agents/state/feedback.md, fix the critiqued output, and propose setup upgrades for a review with the owner. Nothing in the setup changes before the owner approves it."
---

# Skill: capture_feedback

Store: [.agents/state/feedback.md](../../state/feedback.md) (local, git-ignored), one `## F-NNN` entry per critique, format at its top.

## Capture (every owner critique, same session)
1. **Record first, verbatim:** new entry, the highest `F-NNN` plus one, status `open`: the owner's words in quotes, date, context (task id, file:line, PR, output name). Why: paraphrase loses what the owner meant.
2. **Principle:** restate the direction, not the instance, in one line and confirm it with the owner (`verify_intent`). Example: "the login error is useless" → *every user-facing error says what failed and what to do next*.
3. **Data points:** audit the artifact and its siblings against the principle: instance count with locations; earlier entries with the same principle (`see F-NNN`); cost (rework, rejected PR, owner time). Why: the review decides on numbers, not on one example.
4. **Fix the critiqued output** inside the current task, through its normal path (build, regenerate), then re-check it. Never hand-patch the old output. A fix bigger than the task → `add_task`.
5. **Propose, don't apply:** the upgrade that would catch it next time, at the cheapest place that fails loudly: a test or the Validate line → a script check → a brief or rubric line → a skill step → a role rule → an AGENTS.md line. Write it in the entry; no setup edit yet.
6. **Tell the owner** in one line: `captured F-NNN (<principle>); open entries: N`.

## Review (with the owner)
1. **When:** the owner asks; or 5+ entries are `open`; or a principle recurs (2+ entries). Suggest a review in one line; never run it without the owner.
2. **Present** one table, grouped by principle: entries, data points, proposed upgrade, cost to build. Recommend per row.
3. **Owner decides per row:** `approved` → `add_task` (PR `setup-change: owner YYYY-MM-DD`); `rejected` (reason kept, so it is not proposed again); `deferred`. Write the decision and date in each entry.
4. **Close:** an `approved` entry becomes `done` when its task merges (log the check's file and name). A rule every session needs goes into the agent's memory store too (type feedback, Why = owner's words).

**Evidence:** every owner critique has an entry with verbatim words, principle, data points and proposal; each reviewed entry carries the owner's decision and date; no setup change without an `approved` entry or task.
