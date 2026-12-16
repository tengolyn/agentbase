# Changelog

All notable changes to this project are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/).

## [0.3.0] - 2026-12-16

Upgrade with `install.sh --update` (or `.agents/agentbase update` from 0.3.0 on): an install from before parts keeps every part (`parts=` is added to `.agents/install.conf`). Cloning AgentBase needs git 2.29 or later: the repo uses SHA-256 object IDs.

### Added
- Optional parts (`--add` / `--remove`): `scout`, `reviewer`, `task-loop`, `local-ci`, `self-improve`, `rule-tests`, `rule-docstrings`, `usage-report`. A part left out ships none of its files, and the doc lines about it are dropped (`<!-- part:NAME -->` markers), so no doc points at a missing file. `--update` removes an untouched part's files when it is left out and merges its lines out; `--add` brings them back. Parts can `need` others, added automatically.
- Presets (`--preset prototype|solo|team`): a starting set of parts and option values; flags still win. `--list` shows presets and parts.
- `conf.sh has PART`.
- `.agents/agentbase` in every project: `status`, `doctor` (git hooks, placeholders, tools, layout check), `list`, `add`/`remove PART` at the installed template version, `update [--ref REF]` (dry run, then a yes; never to an older version unless named).
- Setup wizard (`packages/cli/wizard.sh`): `install.sh` with no option flags in a terminal asks Simple (preset) or Advanced (preset, then parts), shows the equivalent command, offers a dry run, and sets the git hooks at the end. Never runs without a terminal or with option flags; `--yes` skips it, `--wizard` forces it.

### Changed
- Roles and routing now live in `delegate_task`; `AGENTS.md` and the orchestrator role no longer name `reviewer` and `scout` directly. The Local CI line in `AGENTS.md` is its own bullet.
- `gen_claude_links.py` ignores `.claude/link_params.json` entries for roles or skills that are not installed, where it used to stop with an error.

### Fixed
- `--update` removes untouched retired files again when AgentBase and the project use different git object formats (SHA-256 and SHA-1): the project file is hashed in AgentBase's format.

## [0.2.0] - 2026-12-11

Upgrade with `install.sh --update`: existing settings carry over, old mode names are saved under the new ones, and the update turns on the owner review gate (`--review human`); pass `--review none` to keep merging without review.

### Added
- Prototype flow (`--flow full|prototype`, default `full`): `prototype` follows `.agents/prototype.md` for speed: act by default with assumptions logged, a Quick check line (new in `AGENTS.md`) instead of full Validate, one log (`.agents/state/proto.md`) instead of task files, the main session writes code, direct commits to the default branch (the `pre-push` gate allows them only in this flow), checkpoint tags, parallel experiments on `worktree.sh exp-NAME`, stubs instead of waiting. Safety rules always hold; `task_loop.sh` refuses to run. `--update --flow full` prints the Graduate steps.
- Attribution option (`--attribution off|on`, default `off`, today's behaviour): `off` keeps the no-attribution rule and its gates; the `pre-push` hook now also refuses pushed commits with attribution lines, which catches ones made with `--no-verify`. `on` allows the lines. One check, `.agents/scripts/attribution_check.sh`, serves the `commit-msg` hook, the `pre-push` gate and `merge_task.sh`.
- Owner review gate (`--review human|signed|none`, default `human`): `merge_task.sh` merges a PR only after the owner approves it, and otherwise exits 3 with the PR left open. `human` accepts the `approved` label or a GitHub approval from another account; `signed` accepts the owner's SSH signature over the PR's diff (`.agents/scripts/review.sh approve`). A new `guard_review` hook stops agents from approving. Merges now use `--match-head-commit`. Existing installs keep merging without review until `--update`.

### Changed
- Install modes renamed for what they do: `saas` is now `private` (the default) and `common` is now `shared`. The old names still work, from the CLI and in `.agents/install.conf`, and print a note; `--update` saves the new name.

## [0.1.0] - 2026-12-04

First public release.

### Added
- `install.sh`: installs the agent setup into any git repo and never overwrites a file. `--update` brings installed projects up to date with a 3-way merge and removes retired files. `AGENTBASE_REF` pins a release.
- Install options as folders: `--mode saas|common`, `--ci local|github`, `--structure none|monorepo`, `--chat off|on`.
- Template: orchestrator, builder, reviewer and scout roles; skills for tasks, delegation, verification, commits and PRs; a task queue and task loop; a layout check; a merge gate; an optional changed-only local CI; owner-approved setup changes.
- Remote chat (`packages/remote-chat/`): a Discord session per project for Claude Code.
- Apache-2.0 license.

[0.3.0]: https://github.com/tengolyn/agentbase/releases/tag/v0.3.0
[0.2.0]: https://github.com/tengolyn/agentbase/releases/tag/v0.2.0
[0.1.0]: https://github.com/tengolyn/agentbase/releases/tag/v0.1.0
