# Contents of `packages/template/base/`

What ships into a project. Inside a project, `.agents/README.md` is the agents' map. Files owned by an optional part (`packages/template/parts/<part>/paths`: `scout`, `reviewer`, `task-loop`, `local-ci`, `self-improve`, `rule-tests`, `rule-docstrings`, `usage-report`) ship only when that part is chosen ([install](install.md#presets-and-parts)).
| Path | What |
|---|---|
| `AGENTS.md` | single source of truth (tool-agnostic), lean (≤90 lines, fixed sections 0-8): who's who (owner = lead, main session = `orchestrator`), hard rules, Validate, costly steps, git, security, update triggers, links |
| `CLAUDE.md` | `@AGENTS.md` import plus a short Claude-only list |
| `.agents/README.md` | layout, task rules, holds, development loop, task loop |
| `.agents/product-checklist.md` | definition of done as owner-owned outcomes with ids (`- [C3] …`); tasks name their item (`checklist: C3`); `checklist_status.py` derives status and gaps |
| `.agents/agents/` | roles: `orchestrator` (the main session), `builder`, `reviewer`, `scout` (read-only finder on `haiku`) (≤30 lines each) |
| `.agents/skills/` | Agent Skills format (frontmatter `name`, `description`): `verify_intent` (echo the owner's request, get an OK before work), `add_task`, `work_task`, `delegate_task` (model tiers), `verify_result`, `commit`, `pull_request`, `create_skill`, `create_agent`, `capture_feedback` (owner critiques + data points, reviewed with the owner), `improve_setup` (repeats become tooling after the owner's OK) |
| `.agents/third-party.md` | intake rule for outside code, packages and agent text, plus its audit log |
| `.agents/templates/task.md`, `.agents/state/tasks/` | task queue; folder = status; checkbox lists ticked as work is done; `.agents/state/` is local in every mode and linked into each worktree (one shared queue) |
| `.agents/state/feedback.md` | owner feedback log (`capture_feedback`); local |
| `.agents/scripts/`, `.agents/prompts/` | task loop, layout check (generated links, size and shape budgets, hooks), `worktree.sh` (task worktree with the ignored setup linked in), `merge_task.sh` (the merge gate, incl. the `setup-change:` trigger check and the owner review), `review.sh` (owner review: `check`, owner-only `approve` and `init`), `ci.sh` + `.agents/ci_steps` (optional changed-only local CI), `setup_git.sh` (merge driver for generated files), `usage_report.py` (tokens by role and model from the Claude Code transcripts), `checklist_status.py` (checklist item status and gaps from the tasks) |
| `.agents/rules/` | path rules (frontmatter `paths:`): `docstrings`, `tests` |
| `.agents/protected` | protected paths, one glob per line; read by the `protect_paths` hook |
| `.agents/hooks/` | Claude Code hooks: `protect_paths.py` (blocks edits to protected paths), `guard_review.py` (blocks agents approving PRs), `session_context.sh` (who's who after compaction) |
| `.agents/githooks/` | `pre-push` refuses direct pushes to the default branch and, while attribution is off, pushed commits with attribution lines; `commit-msg` refuses those lines at commit time; both use `.agents/scripts/attribution_check.sh` |
| `.agents/scripts/gen_claude_links.py` | generates `.claude/agents/`, `.claude/skills/`, `.claude/rules/` and nested `CLAUDE.md` from `.agents/` (stdlib Python; `--check` in `check_layout.sh`) |
| `.claude/skills/`, `.claude/agents/`, `.claude/rules/` | generated Claude Code links to the above; never hand-edited |
| `.claude/link_params.json` | Claude-only link fields per role and skill (`model`, `tools`, `effort`, `maxTurns`, `disable-model-invocation`) |
| `.claude/settings.json` | wires the two hooks; `CLAUDE_CODE_SUBAGENT_MODEL=sonnet` so no sub-agent silently inherits the main session's model |
| `.agents/agentbase` | the owner's command: `status`, `doctor`, `list`, `add`/`remove PART`, `update [--ref REF]`; fetches AgentBase (`AGENTBASE_REPO`, or a local clone in `AGENTBASE_SRC`) and runs `install.sh --update` with the matching flags |
| `.agents/scripts/conf.sh` | reads the install options (`conf.sh get KEY`); `check_layout.sh`, `worktree.sh`, `merge_task.sh`, `review.sh` and `task_loop.sh` use it |
| `exclude` | not copied: lines for the managed block in `.git/info/exclude` (every mode) |
| `.agents/prototype.md` | the `prototype` flow's rules (act by default, Quick check, direct commits, experiments, Graduate); inert in `full` |
| `.agents/state/proto.md` | not in the base template: shipped by `--flow prototype`; the prototype log (decisions, tries, gaps and stubs) |
| `.agents/install.conf` | not in the template: written by the installer |
| `.agents/approvers` | not in the template: the owner's public keys for `--review signed`, written by `review.sh init`; a protected path |
| `.github/workflows/validate.yml`, `.agents/structure.md`, `.agents/scripts/structure_check.sh` | not in the template: from the chosen option values (`packages/template/options/`) |
