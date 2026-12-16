# Maintaining AgentBase
Read before changing this repo. Layout: a monorepo where `packages/` holds what exists today, `install.sh` stays at the root because the curl install URL points there, and `apps/` is reserved for the IDE. Why: files here either ship into projects or stay here, and mixing them breaks installs.

Docs: [install](install.md) (installer, options, update, state), [template](template.md) (what ships), [remote chat](remote-chat.md) (`packages/remote-chat/`). A fact lives in one file: the README links here, never repeats.

| Path | Ships to projects? | Role |
|---|---|---|
| `packages/template/<name>/` | yes (all but `exclude`) | one template; `base` = the core setup |
| `packages/template/<name>/exclude` | into the managed block of `.git/info/exclude` | ignore patterns for every mode (no trailing slash: worktree symlinks) |
| `packages/template/parts/<part>/` | no (its files live in `base/`) | one optional part: `about` (one line), `group` (`roles`, `workflow`, `rules`, `extras`: the wizard's headings), `paths` (target-relative files or folders in `base/` it owns, one per line), optional `needs` (parts it requires, space-separated) |
| `packages/template/presets/<name>.conf` | no | one preset: `about=`, `parts=` (space-separated), and option values (`key=value`) |
| `packages/template/options/defaults.conf` | no | every option and its default, one `key=value` line each; the line order is the order options apply |
| `packages/template/options/<option>/<value>/` | yes, when chosen | one value: `about` (one line, required, shown by `--list`), optional `files/` (copied at their relative path), `exclude` (fragment for the managed block), `post.sh` (run after the copy; env `AB_ROOT`, `AB_TARGET`, `AB_DRY`, `AB_UPDATE`, `AB_<OPTION>`), `next` (lines added to the printed next steps) |
| `packages/cli/wizard.sh` | no | the setup wizard `install.sh` runs (no option flags + a terminal): screens built from `presets/`, `parts/`, `options/`; prints `install.sh` flags, one per line; input `AB_TTY` (default `/dev/tty`) |
| `packages/remote-chat/` | no (installed per machine by `setup.sh`) | `setup.sh` remote-chat setup, `claude-chat` launcher, `config.sh` defaults, `channels.tsv` channel table; installs to `~/.local/share/agentbase/machine/` and reads `~/.config/agentbase/machine.conf`: those keep the old name on purpose, so existing installs keep their config |
| `install.sh` | no | generic: resolves each option (flag, then `.agents/install.conf` or the old state files, then the default), copies `packages/template/base` and the values' `files/`, writes `install.conf` and the exclude block, `--update` merges, runs the values' `post.sh`; no per-option code |
| `AGENTS.md`, `CLAUDE.md` (root) | no | rules for agents developing this repo (`CLAUDE.md` = `@AGENTS.md`); not the shipped `packages/template/base/AGENTS.md` |
| `README.md` | no | human quick start: what it is, install, links; nothing else |
| `docs/` | no | full context for maintainers and agents (this file, install, template contents, remote chat) |
| `.gitignore` | no | this repo's ignores |
| `apps/` | no | not created yet: the future IDE goes in `apps/ide/`, and it uses `packages/` rather than copying from it |
| `LICENSE` | no | Apache-2.0 |
| `CHANGELOG.md` | no | one entry per release (Keep a Changelog); a change projects will notice adds a line before its tag |

- **Project repo = application code only in `private` mode (owner rule, 2026-11-21; `shared` mode added 2026-11-23):** in `private` everything a template ships stays git-ignored in the project; in `shared` it is committed, `.env` still ignored. Shipped files must work in both modes (read options with `.agents/scripts/conf.sh get KEY`). Keep new setup files under the existing four top-level paths, or add the path to `packages/template/options/mode/private/exclude` and to `worktree.sh`.
- **A new option or value = a new folder, never installer code:** `packages/template/options/<option>/<value>/` with `about` and whatever it needs (`files/`, `exclude`, `post.sh`, `next`); a new option also gets its default line in `defaults.conf`. Project scripts that need it read `conf.sh get <option>`. Why: the installer was diverging per option; one generic loop keeps every option the same shape.
- **A new optional part = a folder, never installer code:** `packages/template/parts/<part>/` listing the `base/` paths it owns. Every Markdown line that only makes sense with the part ends with `<!-- part:NAME -->` (`a,b` = needs both, `a|b` = either); a longer passage goes between a `<!-- part:NAME -->` line and a `<!-- /part -->` line. Prose that names a part inside a shared line is reworded or split so the line can carry a marker. Scripts check `conf.sh has PART`. Why: files stay in `base/` so `--update` keeps finding their past versions in git history.
- Project-specific facts never go in shipped files; use `<…>` placeholders in `AGENTS.md` and `.agents/protected`. Why: one setup for every project.
- Shipped `.claude/` links are generated: edit `.agents/` (and `.claude/link_params.json`), then `python3 packages/template/base/.agents/scripts/gen_claude_links.py`. Keep the template inside its own budgets (`check_layout.sh`). Shipped scripts and hooks stay executable (git mode 100755).
- A shipped file is never overwritten in a project. A change to an existing file needs a manual merge note in the PR `risk:`.
- New template: only on the owner's decision (stack templates deferred, 2026-11-21).
- Owner request unclear (file name, which file, ship or not): restate the understanding and wait for OK before editing. Why: misread requests here reached the default branch (#1 deleted `.example.gitignore`; #1-#3 tracked the setup the owner wanted ignored).
- New structure strategy: add `packages/template/options/structure/<name>/` (`about`, `files/.agents/structure.md`, optional `files/.agents/scripts/structure_check.sh`: run from repo root, exit 1 on violation). Project-specific names stay placeholders.

## Validate

- Every change: `packages/template/base/.agents/scripts/check_layout.sh`, then `./install.sh --mode private --target <fresh git repo>` and `./install.sh --mode shared --target <another>`; in each: `check_layout.sh`, `git status` clean (shared: after committing the setup), `worktree.sh T-001` + `--remove T-001`, `task_loop.sh --dry-run`.
- CI changes: `--ci local` and `--ci github` installs, `check_layout.sh` passes on each and fails when `.github/workflows` doesn't match; `merge_task.sh` usage and stop cases.
- Update changes: install from an older commit (`git archive <sha> | tar -x`), customize `AGENTS.md` and a skill, then `--update --dry-run` and `--update`: untouched files replaced, clean merges keep project lines, a both-sides change is a conflict, a second run changes nothing new; a retired file (`packages/template/retired`) is removed when untouched and listed when changed.
- Part changes: install each preset and `--preset prototype --remove rule-tests,rule-docstrings` (no parts) into fresh repos, `check_layout.sh` on each, no Markdown link or `part:` line left for a missing part; from a committed clone, update a v0.2.0 install with project edits, then `--update --remove P` (untouched files removed, project lines kept) and `--update --add P` (files and lines back). Uncommitted template changes make untouched files look changed: test `--update` from a commit.
- Option changes: install every value of every option (`--list`) into fresh repos, `check_layout.sh` on each; `--update` from an install with the old state files and from one made with the positional mode: `install.conf` holds the old values, the old files are gone, the exclude block is right.
- Structure changes: `install.sh --mode private --structure <name>` in a fresh repo, `check_layout.sh` passes on a valid layout and fails on each rule broken.
- Review gate changes: `install.sh --review <value>` for each value in a fresh repo with a GitHub remote; `review.sh check` exits 3 on an unapproved PR and 0 after the label (human) or `review.sh init` + `approve` (signed); a commit pushed after a signed approval makes it 3 again; `guard_review.py` refuses each command in its rules.
- Attribution changes: `install.sh --attribution off` and `--attribution on` in fresh repos with a bare origin and `core.hooksPath` set; off: `commit-msg` refuses a trailer, `pre-push` refuses a pushed commit carrying one (also one made with `--no-verify`), `merge_task.sh` refuses it in a commit or the PR body; on: all three let it through.
- Flow changes: `install.sh --flow prototype` in a fresh repo with a bare origin and `core.hooksPath` set: `check_layout.sh` passes, a push to the default branch goes through (a commit with an attribution line still doesn't, while attribution is off), `worktree.sh exp-NAME` makes branch `exp/NAME`, `task_loop.sh` refuses; then `--update --flow full`: the Graduate steps print, a push to the default branch is refused again.
- `.agents/agentbase` changes: from a committed clone (`AGENTBASE_SRC=<clone>`, with local `main` and feature branches) install into a fresh repo, then `status`; `doctor` (✗ for hooks, placeholders, missing tools; ✓ once fixed); `list`; `remove P` without a terminal changes nothing, `--yes` applies, `add P --yes` brings it back; `update` refuses an older latest release, applies a newer tag after a yes, says up to date after; `update --ref <older branch>` shows only the dry run.
- Wizard changes: `bash -n packages/cli/wizard.sh`; drive it through a pty (`printf` keys with pauses `| TERM=xterm script -q /dev/null ./install.sh --target <repo>`) in arrow mode and with `AGENTBASE_PLAIN=1`: Simple, Advanced with a part toggled, Dry run then install, an installed project (Update; Change → Current → command `--update`), `q` writes nothing; `./install.sh --target <repo> < /dev/null` never prompts.
- `packages/remote-chat/` changes: `bash -n packages/remote-chat/setup.sh packages/remote-chat/claude-chat`, `packages/remote-chat/setup.sh --check`, `install.sh --mode private --chat on --dry-run`.

## Testing notes

- **`--update` only from commits:** it finds untouched files by their past versions in git history, so uncommitted template changes make untouched files look changed. Test from a scratch clone with the change committed (`git clone <repo> <tmp>`, apply, commit there).
- **Scratch work:** fresh `git init` repos in a temp folder; never `rm -rf` a path built from a variable. Old versions via `git worktree add --detach <tmp> vX.Y.Z` (remove it after).
- **Worktree tests need an origin:** `worktree.sh` branches from origin's default branch; give the test repo a bare origin (`git init --bare`, push `main`, `git remote set-head origin main`). In `shared` mode push the setup commit too.
- **Wizard:** drive it through a pty: `{ sleep 1.5; printf '<keys>'; sleep 5; } | TERM=xterm script -q /dev/null ./install.sh --target <repo>`; pause between keys, keep the pipe open until it ends, arrow keys as `$'\033[B'`. `AGENTBASE_PLAIN=1` for numbered menus.
- **`.agents/agentbase`:** point it at a local clone with `AGENTBASE_SRC=<clone>`; the clone needs local branches for every `--ref` tested (`git branch main origin/main`).
- **No terminal:** `./install.sh --target <repo> < /dev/null` must never prompt.

## Release

1. `CHANGELOG.md`: `[Unreleased]` becomes `[X.Y.Z] - YYYY-MM-DD` with an "Upgrade with" line; add the link reference at the bottom.
2. Pins: the curl line in `README.md`; the two curl lines and "replace both `vX.Y.Z` with `main`" in `docs/install.md`; `pin a release:` in the `install.sh` header.
3. PR from `release/X.Y.Z`: `docs: changelog and install pins for X.Y.Z`; merge (fast-forward).
4. Tag on `main`: `git tag -a vX.Y.Z -m "AgentBase X.Y.Z: <highlights>"`, push it, then `gh release create vX.Y.Z --verify-tag --title "AgentBase X.Y.Z"` with the changelog section plus the pinned install command as notes.
5. After: from GitHub (no `AGENTBASE_SRC`), a pinned curl install into a fresh repo passes `check_layout.sh`; `.agents/agentbase status` shows the new tag and `update` says up to date; an install of the previous release upgrades with `--update`.

