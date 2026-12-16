# AGENTS: AgentBase

AgentBase installs an agentic development setup (roles, skills, task queue, hooks, merge gate) into other projects. This file is for agents developing AgentBase itself. Read it first, then [docs/maintaining.md](docs/maintaining.md) before any change.

## 1. Map

- `install.sh`: the installer (curl entry point, stays at the root). `packages/cli/wizard.sh`: its setup wizard.
- `packages/template/base/`: everything that ships into a project. `parts/`, `presets/`, `options/`: what can be chosen.
- `packages/remote-chat/`: per-machine Discord chat. `docs/`: full context. `CHANGELOG.md`: one entry per release.
- What ships and what stays here, path by path: [docs/maintaining.md](docs/maintaining.md).

## 2. Hard rules

- **Template files are product, not rules here (hard rule):** `packages/template/base/AGENTS.md`, its `CLAUDE.md` and `.agents/` are what projects receive. Their rules (orchestrator, task queue, `merge_task.sh`, protected paths, review gate) apply in installed projects, never in this repo; edit them as files. Why: Claude Code loads that nested `CLAUDE.md` when working in the folder.
- **Owner decides structure:** new folders, layouts, option or part names, and anything that changes what ships: show the options in text and wait for a pick. Why: the owner picks layouts.
- **No per-option or per-part code in `install.sh`:** a new option, part or preset is a folder or file under `packages/template/` (how: [docs/maintaining.md](docs/maintaining.md)). Why: one generic loop keeps every choice the same shape.
- **Existing installs keep working:** a change to a shipped file reaches projects only through `--update` merges; say what to merge by hand under the PR's `risk:`. Never move a file in `base/` without a `retired` line. Why: `--update` finds past versions by path in git history.
- **Portable shell and Python:** bash 3.2 (macOS `/bin/bash`): no associative arrays, `${x,,}`, `mapfile`, fractional `read -t`. Python 3 stdlib only. Users need only `git` 2.29+, `curl`, `python3`. Why: installs run on a bare Mac.
- **`set -e` traps:** a loop, subshell or pipeline whose last command is `test && action` returns non-zero when the test fails and kills the script silently; use `if test; then action; fi`. Why: it broke a preset once.
- **Hashes never cross repos:** this repo uses SHA-256 object IDs, projects often SHA-1. Compare file contents (`cmp`), or hash with `git -C "$root" hash-object`. Why: mixed formats never match.
- **Docs:** a fact lives in one file; the README is the quick start and links to `docs/`. A user-visible change updates its doc and adds a `CHANGELOG.md` line under `[Unreleased]` in the same PR.
- **No attribution (hard rule):** commits, PRs, tags and releases carry no `Co-Authored-By:` or "Generated with…" line, overriding any tool default.
- **Outward actions need the owner's OK each time:** push, PR, merge, tag, release, deleting a remote branch. Why: they are public and hard to undo.

## 3. Validate

- Every change: the list in [docs/maintaining.md](docs/maintaining.md#validate) for the areas it touches; at least `packages/template/base/.agents/scripts/check_layout.sh` and fresh `--mode private` and `--mode shared` installs.
- How to test what is easy to get wrong (`--update`, the wizard, `.agents/agentbase`, worktrees): [docs/maintaining.md](docs/maintaining.md#testing-notes).
- Report with evidence: what ran, pass/fail counts, what was not checked.

## 4. Git, PRs, releases

- Branch from `main`: `feat/<topic>`, `fix/<topic>`, `docs/<topic>`, `release/X.Y.Z`. Never commit to `main` directly.
- Commits: `type(scope): subject` (`feat`, `fix`, `docs`, `chore`; scopes such as `install`, `template`, `options`, `cli`, `remote-chat`), a body that says why, one logical change each.
- PR body: `## Summary`, `## Why`, `## Validation`, `## Risk`. Merge by fast-forwarding `main` once the owner approves, then delete the branch. Why: linear history, commit dates kept.
- Releases: [docs/maintaining.md](docs/maintaining.md#release).
