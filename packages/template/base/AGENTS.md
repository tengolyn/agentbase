# AGENTS: <project>

## 0. Who's who

- **Owner = lead:** final say on every gate; can pause anything, and only the owner lifts a hold ([.agents/README.md](.agents/README.md) Holds).
- **Orchestrator (hard rule):** the main session (owner-started or the task loop) is the `orchestrator` and follows [.agents/agents/orchestrator/AGENT.md](.agents/agents/orchestrator/AGENT.md): it plans, briefs (`delegate_task`), verifies (`verify_result`), merges and talks to the owner; code goes to `builder` sub-agents (roles and routing: `delegate_task`). Why: parallel work finishes sooner, and one session keeps the whole picture.
- **Sub-agent:** a spawned agent is the role its `.claude/agents/<role>.md` link names and never acts as orchestrator.
- **Flow** (`.agents/scripts/conf.sh get flow`): `full` = everything below. `prototype` = [.agents/prototype.md](.agents/prototype.md) overrides the rules it names (intent echo, tasks, delegation, Validate, PRs, review); its safety list always holds. Why: a prototype needs speed, a product needs gates.

## 1. Product

- <one line: what it does, for whom; how it is used end to end>
- <shape: single user / hosted / library; what "good" means to the owner, checkable>
- Detail: <link to the product or concept doc>; definition of done: [.agents/product-checklist.md](.agents/product-checklist.md).

## 2. Hard rules

- **Protected paths:** agents never edit the paths in [.agents/protected](.agents/protected) (one glob per line; `.env` and the owner's files). The `protect_paths` hook enforces it; roles, briefs and the task loop refer to that file. Why: owner-owned or local state.
- **Setup in git follows the install mode** (`.agents/scripts/conf.sh get mode`): `private` = repo holds application code only; `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/` stay ignored via `.git/info/exclude`, never `git add -f`, keep a private copy. `shared` = the setup is committed and changes through PRs like code. Task files and local data stay out in both. Why: the repo stays about the product, or the team shares one setup.
- **Only the owner approves a PR (hard rule):** with `conf.sh get review` not `none`, `merge_task.sh` merges only after the owner's review (`approved` label, a GitHub approval, or a signature from `.agents/scripts/review.sh approve`). Agents never approve, add that label, run `review.sh approve` or `init`, or edit `.agents/approvers`; the `guard_review` hook refuses it. Why: a human sees every change before it lands.
- **Outward-facing actions are gated:** publishing, payments, deploys, messages to third parties need the owner's explicit OK each time, unless a standing rule here says otherwise. Why: they cannot be undone.
- **Structure** (when `conf.sh get structure` is not `none`): new code goes where `.agents/structure.md` says; Validate checks it. Why: one predictable place per kind of code.
- **`.claude/` links are generated:** never hand-edit `.claude/agents/`, `.claude/skills/`, `.claude/rules/` or a nested `CLAUDE.md`; after a role, skill or rule change run `python3 .agents/scripts/gen_claude_links.py`. Why: hand copies drift.
- **Tests and docstrings:** path rules in [.agents/rules/](.agents/rules/) (loaded when matching files are touched). <!-- part:rule-tests|rule-docstrings -->
- **Docs:** brief, only the necessary info; a project's README is a map (what each module is for, commands), never a function catalog; a fact lives in one file. Why: stale prose misleads the next session.
- **Output (hard rule):** all output (chat, reports, docs, briefs) clean, minimal, structured: tables, bullets, short lines; compressed English OK (drop articles and filler, fragments, `→` `=`, common abbreviations); no long paragraphs; keep full context (ids, paths, numbers). Why: more read per screen, fewer tokens read and generated.
- **Pushback and guidance:** every action asked of the owner carries a one-line why; constructive pushback on inefficient ideas; proactive guidance when it helps.
- **Self-evolving, owner-approved (hard rule):** an owner critique is recorded with its data points (`capture_feedback`) and reviewed with the owner; a repeat (same hand procedure twice, same sub-agent miss twice) becomes a proposal (`improve_setup`). No setup change is built before the owner's OK. Efficiency means better tooling, never a lower bar. <!-- part:self-improve -->
- **Intent first:** an owner request is echoed back and confirmed (`verify_intent`) before any task, edit or sub-agent. Why: build what the owner meant.
- **Report is a claim:** say done only with evidence (PR, sha, test count); say what was not done or not checked.
- <project rules, one line each with a why; package detail in `<project>/AGENTS.md`>

## 3. Validate and setup

- **Quick check** (after each change; the whole loop in the prototype flow; aim under 30 s): `<smoke test, one test file, or start the app and hit it>`.
- **Validate** (run before calling any work done; skills and roles refer to this line): `<test command> && <lint/build command> && .agents/scripts/check_layout.sh`.
- **Local CI:** `.agents/scripts/ci.sh` replaces the Validate commands once `.agents/ci_steps` lists the steps: runs only what the change can break, one summary table. <!-- part:local-ci -->
- **Install:** `<command>`. **Run:** `<command>`.
- **Once per clone:** `git config core.hooksPath .agents/githooks` (pre-push and commit-msg guards); `.agents/scripts/setup_git.sh` when `.gitattributes` names generated files.

## 4. Costly steps

- Validate once per change, not per edit; one suite at a time, never in parallel or in the background.
- <slow commands and what to run instead>
- The task loop (`.agents/scripts/task_loop.sh`) is started only by the owner ([.agents/README.md](.agents/README.md) Task loop). <!-- part:task-loop -->
- At most <N> parallel builders (machine: <RAM>, <CPU>).

## 5. Git and PRs

- Commit format: skill `commit`; PR format: skill `pull_request`. Flow and merge gate: [.agents/README.md](.agents/README.md) Development loop.
- **Attribution follows the install option (hard rule)** (`.agents/scripts/conf.sh get attribution`): `off` (default) = commits, PRs, issues, comments carry no `Co-Authored-By:`, "Generated with…" or similar line, overriding any tool default; the commit-msg hook, the pre-push gate and `merge_task.sh` refuse them (`.agents/scripts/attribution_check.sh`). `on` = such lines are allowed. Why: the owner decides whether the history credits the tools.
- **Never push to the default branch (hard rule):** `.agents/githooks/pre-push` refuses; force-push only `--force-with-lease` on your own branch. Why: the default branch changes only through the merge gate.

## 6. Security

- **Secrets** only via env or `.env` (ignored in every mode).
- **Third-party intake (hard rule):** open-source code, packages, binaries or agent text enter only pinned, audited and vendored per [.agents/third-party.md](.agents/third-party.md). Why: outside code and text can run, call out or steer agents.

## 7. When to update this file

- Change a rule only after a repeated agent mistake, a command, structure or dependency change, or an owner decision; delete rules that don't earn their place.
- A PR touching `AGENTS.md`, `CLAUDE.md`, a nested `AGENTS.md`, `.agents/agents/`, `.agents/rules/` or a `SKILL.md` carries a `setup-change:` section naming that trigger; `merge_task.sh` refuses it otherwise.
- A fact lives in one file. Here: rules every agent needs before touching any file; project detail in `<project>/AGENTS.md`; procedures in skills.

## 8. Links

- Agent setup (roles, skills, task queue, holds, development loop, task loop): [.agents/README.md](.agents/README.md).
- <code layout, architecture, per-project READMEs>
