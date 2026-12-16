---
name: verify_intent
description: "Echo the owner's request back in your own words and get the owner's OK before any task, edit or sub-agent. Catches a misread before it costs a PR."
---

# Skill: verify_intent

## Procedure
1. **When:** every owner request, idea or critique that leads to work (task, code, setup change, decision). Skip: a question that only needs an answer, an unambiguous one-liner (`run the tests`), the owner saying `go` / `no echo`, the `prototype` flow unless the request is truly ambiguous (`.agents/prototype.md`), the task loop (no owner present; it works only on tasks whose goal was confirmed when they were added). Why: a misread costs a whole PR; an echo costs one message.
2. **Look first, read-only:** read the files and tasks the request touches, so the echo names real paths, ids and current behavior. No edits, tasks or sub-agents yet.
3. **Echo in your own words**, never a copy of the request (a copy proves nothing). Short table or bullets:
   - **Intent:** what the owner wants and the problem it solves (the why).
   - **Scope:** what changes; what stays as is.
   - **Done when:** checkable outcome(s).
   - **Assumptions:** each gap you filled, marked as yours.
   - **Questions:** only those whose answer changes the work, at most 3, each with a recommended default.
4. **Approach after intent:** one line on how you'd do it; pushback or a better route goes here with a one-line why. Why: the owner confirms the idea and the plan separately.
5. **Wait for the OK.** Silence or an unrelated reply is not an OK.
6. **On a correction:** re-echo only the changed lines; repeat until confirmed. A second miss on the same point → ask one direct question instead of guessing again.
7. **Carry it forward:** the confirmed echo becomes the task's goal and done-when (`add_task`), or a `## Log` line `intent confirmed by owner YYYY-MM-DD` in an existing task.
   - An owner critique also goes to `capture_feedback`. <!-- part:self-improve -->

**Evidence:** the chat shows the echo before the first edit, task or sub-agent, then the owner's OK; the task's goal and done-when match the confirmed echo.
