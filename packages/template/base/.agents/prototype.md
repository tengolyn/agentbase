# Prototype flow

Active only while `.agents/scripts/conf.sh get flow` is `prototype` (installer `--flow prototype`); inert in `full`. Goal: learn fast what works. Where this file and a
skill, role or `AGENTS.md` rule disagree, this file wins, except for the safety rules at the end, which always hold.
Switch back with `install.sh --update --flow full` (Graduate, below).

## Rules
- **Act by default:** make the obvious choice, write the assumption in `.agents/state/proto.md`, keep going. Ask the owner only for what can't be undone or leaves the machine (deploys, payments, messages, real data). `verify_intent` only when a request is truly ambiguous. Why: waiting is the slowest step.
- **Nothing to fill in first:** a `<…>` placeholder in `AGENTS.md` is never a reason to stop; skip that step.
- **One fast loop:** after each change run the AGENTS.md **Quick check** (aim under 30 s: a smoke test, start the app and hit it, one test file). Still a placeholder: use the fastest check that shows the change works, and write the command into that line once one exists. Full test suite and `check_layout.sh` only on the owner's word or at Graduate.
- **No task files:** the log `.agents/state/proto.md` replaces them: tried, result, decision, gaps. One line each.
- **The main session writes the code.** Sub-agents only for parallel experiments, never for an edit faster done than briefed.
- **Git:** small commits, subject line only, straight to the default branch and pushed (the pre-push gate allows it in this flow). No PR, no merge gate, no review. Tag a checkpoint before a risky turn: `git tag proto-N && git push origin proto-N`; undo = `git revert` (pushed) or `git reset --hard proto-N` (unpushed only).
- **Experiments:** two or three approaches at once, each on `.agents/scripts/worktree.sh exp-<name>` (branch `exp/<name>`), one sub-agent each. Compare on the Quick check and the owner's goal, merge the winner into the default branch, delete the rest (`worktree.sh --remove exp-<name>`, `git branch -D exp/<name>`). Log the comparison.
- **Timebox:** each experiment or open question gets a budget (turns or minutes, the owner's or yours, logged). When it runs out, stop and report what was learned. No polishing.
- **Stub, don't wait:** a missing key, service or data source gets a mock or fake data; the real one goes on the Gaps list.
- **Tests only for logic you'll keep;** docstring, structure and layout-budget rules wait for Graduate.
- The task loop (`task_loop.sh`) does not run in this flow: it is for queued tasks and PRs. <!-- part:task-loop -->

## Always (never relaxed)
- Protected paths (`.agents/protected`), `.env` and secrets: never edited, never committed.
- Outward-facing actions need the owner's OK each time.
- Never force-push or rewrite history others have pulled; `reset --hard` only on unpushed commits.
- Attribution per `conf.sh get attribution`; the pre-push gate still checks it.

## Graduate (to `full`)
`install.sh --update --flow full`, then: each Gaps and Stubs line in `proto.md` becomes a task (`add_task`); fill the AGENTS.md Validate line, starting from the Quick check; fill the remaining `<…>` in `AGENTS.md`; pushes to the default branch are blocked again. Then archive the log: `mv .agents/state/proto.md .agents/state/proto-done.md`.
