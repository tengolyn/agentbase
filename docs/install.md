# Install, options, update

How `install.sh` works in detail. Quick start: [README](../README.md).

## Requirements
- Linux or macOS (bash 3.2+); Windows through WSL.
- `git` 2.29 or later (AgentBase uses SHA-256 object IDs), `curl`, `python3`, and [Claude Code](https://claude.com/claude-code).
- Remote chat only: bash 4+ (on macOS: `brew install bash`), `tmux` and `bun` (`--chat on` installs what's missing).

## Install
From the project root (a git repo), pinned to a release:

```bash
curl -fsSL https://raw.githubusercontent.com/tengolyn/agentbase/v0.3.0/install.sh | AGENTBASE_REF=v0.3.0 bash
```

- **Options** go after `bash -s --` and skip the [wizard](#setup-wizard). A new prototype project, for example:
  ```bash
  mkdir myproto && cd myproto && git init
  curl -fsSL https://raw.githubusercontent.com/tengolyn/agentbase/v0.3.0/install.sh | AGENTBASE_REF=v0.3.0 bash -s -- --preset prototype
  ```
- **Read it first:** `git clone https://github.com/tengolyn/agentbase`, check out a tag, read `install.sh`, then `./install.sh --target /path/to/project`.
- **Latest unreleased:** replace both `v0.3.0` with `main`.
- **Modes:** `private` (default) keeps the setup git-ignored, so the repo holds application code only; `shared` commits it with the project.

| Want | Add |
|---|---|
| a ready-made setup: fast prototype, one owner, or a team | `--preset prototype`, `--preset solo`, `--preset team` |
| only the parts you want | `--remove scout,usage-report` / `--add task-loop` ([parts](#presets-and-parts)) |
| setup committed with the project | `--mode shared` |
| GitHub Actions as the merge gate | `--ci github` |
| a code layout strategy | `--structure monorepo` |
| Discord remote chat on this machine | `--chat on` ([remote chat](remote-chat.md)) |
| owner review signed with your SSH key (default: `approved` label) | `--review signed` |
| merge without owner review | `--review none` |
| allow Co-Authored-By / "Generated with" lines | `--attribution on` |
| fast prototypes and experiments: no tasks or PRs, direct commits | `--flow prototype` |
| bring an installed project up to date | `--update` (try `--dry-run` first), or `.agents/agentbase update` |
| every option and value | `./install.sh --list` (from a clone) |

## Setup wizard
`install.sh` with no option flags, in a terminal (`curl | bash` too: it reads `/dev/tty`), runs `packages/cli/wizard.sh`: Simple (preset, options) or Advanced (preset, options, parts), then a summary with the equivalent command, Install or Dry run (then "install now?"), and next steps (set `core.hooksPath`, run `check_layout.sh`). In an installed project it first offers Update (same choices) or Change (the preset screen adds Current = the saved setup). Arrow keys, or numbered menus with `AGENTBASE_PLAIN=1` or `TERM=dumb`; `b` back, `q` quit without writing. It only builds flags and runs `install.sh --yes` with them, so the wizard and the flags always give the same install. No terminal (agents, CI, `< /dev/null`) or any option flag = no wizard; `--yes` skips it, `--wizard` forces it.

## Options
`./install.sh --list` is the truth.

| Option | Values | Effect |
|---|---|---|
| `--mode` | `private` (default), `shared` | `private`: `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/` ignored via `.git/info/exclude`, the repo holds application code only (keep a private copy; warns when setup is already tracked). `shared`: the setup is committed through a PR; task files, logs and `.env` stay ignored |
| `--ci` | `local` (default), `github` | `local`: Validate on the rebased branch is the merge gate, so a free GitHub plan never blocks CI. `github`: also ships `.github/workflows/validate.yml` (default branch filled in; fill its run line) and the gate waits for its checks |
| `--structure` | `none` (default), `monorepo` | a code layout strategy: `.agents/structure.md` + `.agents/scripts/structure_check.sh`; `check_layout.sh` (so Validate) fails on violations |
| `--review` | `human` (default), `signed`, `none` | the owner reviews each PR before `merge_task.sh` merges it (until then it exits 3 and the PR stays open). `human`: the `approved` label, or a GitHub approval from another account (agents use the owner's account, which GitHub won't let approve its own PR). `signed`: the owner's SSH signature over the PR's diff, from `.agents/scripts/review.sh approve PR` in the owner's terminal, checked against `.agents/approvers` (`review.sh init`); a clean rebase keeps it, a code change voids it. Agents can't post it without the owner's key, so use a passphrase or hardware key. `none`: no review. Installs from before the option read as `none` until `--update` |
| `--attribution` | `off` (default), `on` | `off`: no `Co-Authored-By:` or "Generated with…" lines in commits, PRs, issues or comments; the `AGENTS.md` rule tells agents, and the `commit-msg` hook, the `pre-push` gate and `merge_task.sh` refuse them (`.agents/scripts/attribution_check.sh`). `on`: such lines are allowed; the rule and the gates let them through. Installs from before the option read as `off` |
| `--flow` | `full` (default), `prototype` | `full`: intent echo, task queue, builders, Validate, PRs through `merge_task.sh` and the review gate. `prototype`: [`.agents/prototype.md`](../packages/template/base/.agents/prototype.md) overrides those for speed: act by default with assumptions logged, the AGENTS.md Quick check after each change, no task files (one log, `.agents/state/proto.md`), the main session writes code, direct commits to the default branch (the `pre-push` gate allows them), `proto-N` checkpoint tags, parallel experiments on `worktree.sh exp-NAME`, stubs instead of waiting; `task_loop.sh` refuses to run. Safety rules (protected paths, secrets, outward-facing actions, attribution) always hold. Graduate: `--update --flow full` prints the steps (log gaps become tasks, fill Validate) |
| `--chat` | `off` (default), `on` | `on` runs [Remote chat](remote-chat.md) setup for this machine |
| `--target DIR`, `--dry-run`, `--update`, `--list`, `--yes`, `--wizard`, `--help` | | |

## Presets and parts
The core setup (orchestrator, builder, tasks, worktrees, merge gate, product checklist, hooks, layout check) always ships. Optional **parts** can be left out; a **preset** is a starting set of parts and option values.

| Flag | Effect |
|---|---|
| `--preset prototype\|solo\|team` | start from `packages/template/presets/<name>.conf`: its `parts=` and option values. A flag given still wins (`--preset team --mode private`). Omitted: the saved parts, else every part (installs before parts = every part) |
| `--add P,..` / `--remove P,..` | add or leave out optional parts, after the preset (repeatable). A part another chosen part `needs` is added with a note; removing it is refused |

Parts (`--list` shows each with its group): `scout`, `reviewer`, `task-loop`, `local-ci`, `self-improve`, `rule-tests`, `rule-docstrings`, `usage-report`. A part left out ships none of its files (`packages/template/parts/<part>/paths`), and Markdown lines marked `<!-- part:NAME -->` (or blocks between `<!-- part:NAME -->` and `<!-- /part -->`) are dropped, so no doc points at a missing file. On `--update`, a part's files that the project left untouched are removed when it is left out (changed ones are listed), its lines are merged out of the docs with the same 3-way merge, and `--add` brings both back. The chosen parts are saved as `parts=` in `install.conf`; scripts ask `.agents/scripts/conf.sh has PART`.

From a clone: `./install.sh --mode private --target /path/to/project`. Deprecated but working: the old mode names `saas` (= `private`) and `common` (= `shared`), as `--mode` or positional (positional `base` = `private`), in `install.conf` too (`--update` saves the new name; `conf.sh` reads either); and `--chat` without a value (= `--chat on`). Each prints a note.

- Target must be a git repo. Copies `packages/template/base/` and each chosen value's `files/`. Never overwrites an existing file; lists skipped ones for a manual merge (or `--update`).
- **State:** `.agents/install.conf` (`mode`, `ci`, `structure`, `chat`, `review`, `attribution`, `flow`, `parts`, `template` = the AgentBase commit). Project scripts read it only through `.agents/scripts/conf.sh get KEY`. It replaces `.agents/mode`, `.agents/ci` and `.agents/structure`: any run migrates them (an old install without `.agents/ci` counts as `github`) and removes them; in `shared` commit the removal.
- **`.git/info/exclude`:** one managed block (`# >>> AgentBase` … `# <<< AgentBase`) = the base lines plus the chosen values' fragments, rewritten on every run; lines an older install appended, and lines of values no longer chosen, are removed. Why: ignored without touching the project's `.gitignore`, shared by all worktrees, right after a mode switch.
- **Switching an option:** re-run with the new value (it is saved). A mode switch prints what to do with git (commit the setup, or `git rm -r --cached` it). Older `shared` installs with tracked state (`.gitkeep` or task files under `.agents/state/`): copy `.agents/state/` aside, `git rm -r --cached .agents/state`, merge that through a PR, then copy it back into each checkout (the installer and `check_layout.sh` say so). Why: pulling a commit that untracks a file deletes it from disk.
- Templates: `base` only for now.

## After install
The installer prints these too. In the `prototype` flow, steps 1 and 3 can wait until you switch to `full`:
1. Fill every `<…>` in `AGENTS.md` (Product, project hard rules, Validate line, costly steps, links) and the project globs in `.agents/protected`. Why: roles, skills, the loop and the hooks read project facts only from there.
2. `git config core.hooksPath .agents/githooks`. Why: blocks direct pushes to the default branch and, while attribution is off, attribution lines in commits.
3. Write `.agents/product-checklist.md` (definition of done: one observable outcome per item, each with an id `[C1]`), turn items into tasks with the orchestrator, and fill or delete the project hard limits in `.agents/prompts/task_loop.md`. Why: the task loop works only on queued tasks and stops when none is ready.
4. `.agents/agentbase doctor`. Why: checks the git hooks, placeholders left, tools, and runs `check_layout.sh` (pointers and listings intact).
5. Optional: `.agents/scripts/task_loop.sh --dry-run`, then start it yourself. Runs with `--dangerously-skip-permissions`: dev container or sandbox only.

## The `.agents/agentbase` command
Every install ships `.agents/agentbase`, so a project needs no global tool:

| Command | Does |
|---|---|
| `status` | options, parts, installed template commit (and its release tag), latest release; offline it still shows the local state |
| `doctor` | git hooks set, `<…>` placeholders left in `AGENTS.md` and `.agents/protected` (the Validate line may wait in the `prototype` flow), `git`/`python3`/`claude`/`gh` (gh in the `full` flow), then `check_layout.sh`; exit 1 on a ✗ |
| `list` | presets and parts, installed ones marked |
| `add` / `remove PART[,PART]` | `install.sh --update --add/--remove` at the **installed** template commit, so nothing else upgrades; a dry run first, then a yes |
| `update [--ref REF]` | to the latest release (or REF): a dry run, then apply on a yes. Never to an older version than installed unless `--ref` names it |

`--yes` applies without asking (agents, scripts); without a terminal and without `--yes` nothing is changed. `AGENTBASE_SRC=/path/to/clone` uses a local AgentBase clone (offline, testing).

## Update an installed project
`--update` (`--dry-run` first): options come from `.agents/install.conf`, nothing re-typed; a flag given overrides and is saved. Files equal to a past template version are replaced; files the project changed get a 3-way merge, written only when clean; conflicts are listed; retired template files (`packages/template/retired`) are removed when untouched. Then `git diff`, Validate, PR. Why: the installer never overwrites otherwise, so projects drift from the template.

## Uninstall
- `private`: delete `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/`; remove the `# >>> AgentBase` … `# <<< AgentBase` block from `.git/info/exclude`; `git config --unset core.hooksPath`.
- `shared`: the same files through `git rm -r`, committed through a PR.
