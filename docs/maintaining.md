# Maintaining AgentBase
Read before changing this repo. Layout: a monorepo where `packages/` holds what exists today, `install.sh` stays at the root because the curl install URL points there, and `apps/` is reserved for the IDE. Why: files here either ship into projects or stay here, and mixing them breaks installs.

Docs: [install](install.md) (installer, options, update, state), [template](template.md) (what ships), [remote chat](remote-chat.md) (`packages/remote-chat/`). A fact lives in one file: the README links here, never repeats.

| Path | Ships to projects? | Role |
|---|---|---|
| `packages/template/<name>/` | yes (all but `exclude`) | one template; `base` = the core setup |
| `packages/template/<name>/exclude` | into the managed block of `.git/info/exclude` | ignore patterns for every mode (no trailing slash: worktree symlinks) |
| `packages/template/options/defaults.conf` | no | every option and its default, one `key=value` line each; the line order is the order options apply |
| `packages/template/options/<option>/<value>/` | yes, when chosen | one value: `about` (one line, required, shown by `--list`), optional `files/` (copied at their relative path), `exclude` (fragment for the managed block), `post.sh` (run after the copy; env `AB_ROOT`, `AB_TARGET`, `AB_DRY`, `AB_UPDATE`, `AB_<OPTION>`), `next` (lines added to the printed next steps) |
| `packages/remote-chat/` | no (installed per machine by `setup.sh`) | `setup.sh` remote-chat setup, `claude-chat` launcher, `config.sh` defaults, `channels.tsv` channel table; installs to `~/.local/share/agentbase/machine/` and reads `~/.config/agentbase/machine.conf`: those keep the old name on purpose, so existing installs keep their config |
| `install.sh` | no | generic: resolves each option (flag, then `.agents/install.conf` or the old state files, then the default), copies `packages/template/base` and the values' `files/`, writes `install.conf` and the exclude block, `--update` merges, runs the values' `post.sh`; no per-option code |
| `README.md` | no | human quick start: what it is, install, links; nothing else |
| `docs/` | no | full context for maintainers and agents (this file, install, template contents, remote chat) |
| `.gitignore` | no | this repo's ignores |
| `apps/` | no | not created yet: the future IDE goes in `apps/ide/`, and it uses `packages/` rather than copying from it |
| `LICENSE` | no | Apache-2.0 |
| `CHANGELOG.md` | no | one entry per release (Keep a Changelog); a change projects will notice adds a line before its tag |

- **Project repo = application code only in `private` mode (owner rule, 2026-11-21; `shared` mode added 2026-11-23):** in `private` everything a template ships stays git-ignored in the project; in `shared` it is committed, `.env` still ignored. Shipped files must work in both modes (read options with `.agents/scripts/conf.sh get KEY`). Keep new setup files under the existing four top-level paths, or add the path to `packages/template/options/mode/private/exclude` and to `worktree.sh`.
- **A new option or value = a new folder, never installer code:** `packages/template/options/<option>/<value>/` with `about` and whatever it needs (`files/`, `exclude`, `post.sh`, `next`); a new option also gets its default line in `defaults.conf`. Project scripts that need it read `conf.sh get <option>`. Why: the installer was diverging per option; one generic loop keeps every option the same shape.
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
- Option changes: install every value of every option (`--list`) into fresh repos, `check_layout.sh` on each; `--update` from an install with the old state files and from one made with the positional mode: `install.conf` holds the old values, the old files are gone, the exclude block is right.
- Structure changes: `install.sh --mode private --structure <name>` in a fresh repo, `check_layout.sh` passes on a valid layout and fails on each rule broken.
- Review gate changes: `install.sh --review <value>` for each value in a fresh repo with a GitHub remote; `review.sh check` exits 3 on an unapproved PR and 0 after the label (human) or `review.sh init` + `approve` (signed); a commit pushed after a signed approval makes it 3 again; `guard_review.py` refuses each command in its rules.
- Attribution changes: `install.sh --attribution off` and `--attribution on` in fresh repos with a bare origin and `core.hooksPath` set; off: `commit-msg` refuses a trailer, `pre-push` refuses a pushed commit carrying one (also one made with `--no-verify`), `merge_task.sh` refuses it in a commit or the PR body; on: all three let it through.
- Flow changes: `install.sh --flow prototype` in a fresh repo with a bare origin and `core.hooksPath` set: `check_layout.sh` passes, a push to the default branch goes through (a commit with an attribution line still doesn't, while attribution is off), `worktree.sh exp-NAME` makes branch `exp/NAME`, `task_loop.sh` refuses; then `--update --flow full`: the Graduate steps print, a push to the default branch is refused again.
- `packages/remote-chat/` changes: `bash -n packages/remote-chat/setup.sh packages/remote-chat/claude-chat`, `packages/remote-chat/setup.sh --check`, `install.sh --mode private --chat on --dry-run`.
