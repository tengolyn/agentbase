# .agents: how AI agents work on this repo

Agents (Claude Code sessions, sub-agents, task loop) read [AGENTS.md](../AGENTS.md) first, then this file.

Install options in `install.conf` (read them with `scripts/conf.sh get KEY`; rules in [AGENTS.md](../AGENTS.md) Hard rules). Mode:
- `private`: setup **local only** (`AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/` ignored via `.git/info/exclude`); the project repo holds application code only. Keep a private copy of the setup.
- `shared`: setup committed with the project; changes go through PRs.

| folder | what |
|---|---|
| `agents/<role>/AGENT.md` | roles: `orchestrator` (main session, strongest model), `builder` (`sonnet`); model and effort per role in `.claude/link_params.json`, routing in `delegate_task` |
| `agents/reviewer/` | role `reviewer` (`sonnet`): reviews a branch against its task <!-- part:reviewer --> |
| `agents/scout/` | role `scout` (read-only finder, `haiku`) <!-- part:scout --> |
| `skills/<name>/SKILL.md` | procedures (Agent Skills format: frontmatter `name`, `description`): `verify_intent` (echo the owner's request, get an OK before work), `work_task`, `add_task`, `delegate_task`, `verify_result`, `commit`, `pull_request` |
| `skills/` (self-improving) | self-evolving, owner-approved: `capture_feedback` (owner critiques + data points, reviewed with the owner), `improve_setup` (repeats become tooling after the owner's OK), `create_skill`, `create_agent` <!-- part:self-improve --> |
| `rules/<name>.md` | path rules (frontmatter `paths:` globs), loaded when matching files are touched <!-- part:rule-tests|rule-docstrings --> |
| `rules/docstrings.md` | rule `docstrings` <!-- part:rule-docstrings --> |
| `rules/tests.md` | rule `tests` <!-- part:rule-tests --> |
| `protected` | protected paths, one glob per line (`!` = allowed exception); read by `hooks/protect_paths.py` |
| `hooks/` | Claude Code hooks wired in `.claude/settings.json`: `protect_paths.py` (PreToolUse: blocks edits to protected paths), `guard_review.py` (PreToolUse Bash: blocks agents approving PRs or changing `approvers`), `session_context.sh` (SessionStart compact: re-prints AGENTS.md section 0) |
| `templates/` | `task.md` (checkbox lists: done-when, plan, gates; ticked as each is true) |
| `prompts/task_loop.md`, `scripts/task_loop.sh` | the task loop: fresh headless Claude sessions working only on queued tasks, one wave each (independent ready tasks in parallel, else one), until no task is ready; logs in `state/task-loop/` <!-- part:task-loop --> |
| `third-party.md` | intake rule for outside code, packages and agent text (pin, isolate, read, scan, vendor) and its audit log; vendored agent text in `skills/vendor/<name>/` with a `SOURCE.md` |
| `product-checklist.md`, `scripts/checklist_status.py` | definition of done as owner-owned outcomes with ids (`- [C3] …`); tasks name the item they serve (`checklist: C3`); the script derives each item's status and lists the gaps (items with no task); agents never edit the checklist |
| `state/feedback.md` | owner feedback log (skill `capture_feedback`): critiques, data points, proposals, owner decisions; local <!-- part:self-improve --> |
| `scripts/check_layout.sh` | checks the generated Claude files are current, every skill and role is listed, file size and shape budgets, hooks executable and wired, task folders exist, git ignores the setup per mode and `.env` always, code follows the structure strategy |
| `scripts/usage_report.py` | tokens by role and model from this repo's Claude Code transcripts, and the orchestrator's share (`--since`, `--sessions N`); read-only <!-- part:usage-report --> |
| `scripts/worktree.sh` | task worktree with the setup linked in (`worktree.sh T-NNN`, `--remove T-NNN`; `exp-NAME` for a prototype experiment on branch `exp/NAME`) |
| `scripts/ci.sh`, `ci_steps` | optional changed-only local CI: runs the steps in `ci_steps` (name, path prefixes, command) whose paths the change touches, one at a time, one summary table (`--all`, `--base REF`, `--plan`) <!-- part:local-ci --> |
| `scripts/setup_git.sh` | once per clone: the `ours` merge driver for generated files named in `.gitattributes` (`<path> merge=ours`); `check_layout.sh` fails when they are named but the driver is unset |
| `scripts/merge_task.sh` | the orchestrator's merge gate (`merge_task.sh T-NNN "pr body"`): rebase, attribution (while off), setup-change and `hold` checks, Validate, PR, GitHub checks in `github` CI mode, owner review, squash-merge, cleanup; exit 3 = waiting for the owner's review; log in `state/ci/` (local) |
| `scripts/review.sh`, `approvers` | the owner review gate (install option `review`): `check PR` (used by `merge_task.sh`), and for the owner only `approve PR` (signs the PR's diff in the owner's terminal) and `init` (adds the owner's public key to `approvers`, a protected path) |
| `prototype.md`, `state/proto.md` | the `prototype` flow (installer `--flow prototype`): the fast rules that override the full flow (shipped always, inert in `full`), and the running log of decisions, tries and gaps (shipped only with `prototype`) that replaces task files and seeds tasks at Graduate |
| `agentbase` | the owner's command for this setup: `status`, `doctor` (git hooks, `<…>` placeholders, tools, `check_layout.sh`), `list`, `add`/`remove PART` (at the installed template version), `update [--ref REF]` (dry run, then apply on a yes; never to an older version unless named) |
| `install.conf`, `scripts/conf.sh` | install options (`mode`, `ci`, `structure`, `chat`, `review`, `attribution`, `flow`, `template` = the AgentBase commit), written by the installer; scripts read them only through `conf.sh get KEY` (falls back to the old `mode`, `ci`, `structure` files) |
| `structure.md`, `scripts/structure_check.sh` | optional code layout strategy (installer `--structure`): layout and rules, check run by `check_layout.sh` |
| `githooks/` | `pre-push` refuses direct pushes to the default branch and, while attribution is off, pushed commits with attribution lines; `commit-msg` refuses those lines at commit time (`git config core.hooksPath .agents/githooks`) |
| `scripts/attribution_check.sh` | the attribution check (install option `attribution`, default `off`): text on stdin, exit 1 listing attribution lines while off; used by both githooks and `merge_task.sh` |
| `scripts/gen_claude_links.py` | writes the Claude Code files from this folder: `.claude/agents/`, `.claude/skills/`, `.claude/rules/`, a `CLAUDE.md` (`@AGENTS.md`) beside each nested `AGENTS.md`; Claude-only params in `.claude/link_params.json`; `--check` (run by `check_layout.sh`) |
| `state/tasks/<status>/T-NNN.md` | the task queue; folder = status |

Claude Code finds the skills through `.claude/skills/<name>/SKILL.md`, the roles through `.claude/agents/<role>.md` and the rules through `.claude/rules/`: all generated from the files here (`scripts/gen_claude_links.py`), never hand-edited. The `orchestrator` gets no link: it is the main session.

## Tasks

- **One task = one file** `T-NNN.md` (copy `templates/task.md`). The folder is its status: `planned/` → `active/` → `done/` or `dropped/`. Moving the file changes the status; also update `status:` and `updated:` inside it.
- **Id:** the highest `T-NNN` across all four folders, plus one.
- **Claim:** move it to `active/` and set `owner:` (session or agent name). An `active/` task with an owner belongs to that owner; don't touch it. Why: parallel agents must not do the same work twice.
- **Pick order:** `planned/` tasks whose `depends:` are all in `done/`, then lowest `priority`, then lowest id.
- **Boxes:** done-when, plan and gates are `- [ ]` lists, ticked the moment each is true (`n/a: <why>` when it does not apply). Why: the file shows progress to the owner and to the next session.
- **Done** only with evidence in the `## Log` (PR number, merged sha, test count). Every box ticked; `check_layout.sh` refuses an open box in `done/`. Why: a task closed on a claim hides gaps.
- **Code tasks** run on a branch `task/T-NNN` (worktree via `scripts/worktree.sh T-NNN` when agents work in parallel: in `private` mode a plain `git worktree add` lacks the ignored setup), PR per the Development loop below.
- `state/` (task files, feedback log, logs) is local in every mode, never tracked (`.git/info/exclude`), and `scripts/worktree.sh` links it into every worktree: one queue, same relative paths everywhere. Why: queue state changes on every claim and would conflict across branches, and a builder in a worktree must tick the real task file. Keep a private copy.

## Holds

- The owner can pause anything by saying so. Record it as a `## Holds` line in the affected task, or as a `hold` task in `active/` with `owner: owner`. Agents never lift a hold themselves.
- An issue the owner raised about an output blocks approving that output (and its siblings from the same source) until fixed and checked on the final artifact. Why: ruling out one cause is not a fix; the owner judges the result.
- Standing gates (always on): outward-facing actions and protected paths per [AGENTS.md](../AGENTS.md) Hard rules.

## Development loop

This section is the `full` flow. In the `prototype` flow (`conf.sh get flow`) the loop is [prototype.md](prototype.md): change, Quick check, commit to the default branch.

Work comes from the task queue (skill `work_task`; new work: `verify_intent`, then `add_task`; sub-agents via `delegate_task` + `verify_result`).

```
claim task → branch (or `scripts/worktree.sh T-NNN`) → commit (one logical change each, `commit`) → Validate → merge gate (`scripts/merge_task.sh`, body per `pull_request`: rebase, Validate, PR, CI, owner review, squash-merge, delete branch) → close task with evidence
```

- Each commit leaves Validate green. Check `git diff --stat`: only files in scope, no secrets or local data; setup files only in `shared` mode.
- **CI mode** (`conf.sh get ci`): `local` = Validate on the rebased branch is the only CI (no GitHub Actions); `github` = that, then the PR's GitHub checks green. A check that never started counts as red.
- **Owner review** (`conf.sh get review`): `human` = the PR needs the `approved` label or a GitHub approval from another account; `signed` = the owner's signature over the PR's diff (`scripts/review.sh approve PR` in the owner's terminal; a code change after it voids it); `none` = no review. Until then `merge_task.sh` exits 3, the PR stays open and the task stays in `active/`; re-run it after the approval.
- Branch from the default branch, never from an open PR; land shared contracts first. Why: a stacked branch rebases twice.
- Revert with `git revert` through the same loop.

<!-- part:task-loop -->
## Task loop

`scripts/task_loop.sh [--max N] [--stall N] [--timebox MIN] [--model M] [--budget USD] [--min-mem MB] [--once] [--dry-run]` (from the repo root, started only by the owner): works only on tasks in the queue, never creates work. A fresh headless session per wave, run as the `orchestrator` with `prompts/task_loop.md`: ready tasks (planned, `depends:` done, no hold) run in parallel when independent (no `depends:` between them, disjoint scope; up to the builder cap), else one at a time; until no task is ready, N sessions in a row make no progress, or `state/TASK_OFF` exists; a task that needs an owner decision gets a hold and is skipped; before each session it waits until `--min-mem` MB (default 2048) are free. PRs labeled `hold` are left for the owner. Runs with `--dangerously-skip-permissions`: dev container or sandbox only.
<!-- /part -->
