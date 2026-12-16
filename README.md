# AgentBase

An agentic development environment for Claude Code: drop roles, skills, a task queue and a task loop into any project with one command.

- `private` mode (default): the setup stays git-ignored; the project repo holds application code only.
- `shared` mode: the setup is committed with the project.

## Status
Alpha (0.x): options and shipped files can still change between minor versions; `--update` merges them into installed projects. Changes: [CHANGELOG.md](CHANGELOG.md).

## Requirements
- Linux or macOS (bash 3.2+); Windows through WSL.
- `git` 2.29 or later (AgentBase uses SHA-256 object IDs), `curl`, `python3`, and [Claude Code](https://claude.com/claude-code).
- Remote chat only: bash 4+ (on macOS: `brew install bash`), `tmux` and `bun` (`--chat on` installs what's missing).

## Install
From the project root (a git repo), pinned to a release:

```bash
curl -fsSL https://raw.githubusercontent.com/tengolyn/agentbase/v0.3.0/install.sh | AGENTBASE_REF=v0.3.0 bash
```

In a terminal, with no options, a setup wizard asks what you want: **Simple** (pick a preset) or **Advanced** (a preset, then each part), shows the matching command, and sets the git hooks at the end. Agents, CI and runs with options never see it; `--yes` skips it.

Prefer to read it first? `git clone https://github.com/tengolyn/agentbase`, check out a tag, read `install.sh`, then run `./install.sh --target /path/to/project`. Latest unreleased: replace both `v0.3.0` with `main`.

| Want | Add |
|---|---|
| a ready-made setup: fast prototype, one owner, or a team | `--preset prototype`, `--preset solo`, `--preset team` |
| only the parts you want | `--remove scout,usage-report` / `--add task-loop` (parts: `--list`) |
| setup committed with the project | `--mode shared` (`--mode common` up to v0.1.0) |
| GitHub Actions as the merge gate | `--ci github` |
| a code layout strategy | `--structure monorepo` |
| Discord remote chat on this machine | `--chat on` |
| owner review signed with your SSH key (default: `approved` label) | `--review signed` |
| merge without owner review | `--review none` |
| allow Co-Authored-By / "Generated with" lines | `--attribution on` |
| fast prototypes and experiments: no tasks or PRs, direct commits | `--flow prototype` |
| bring an installed project up to date | `--update` (try `--dry-run` first) |
| every option and value | `./install.sh --list` (from a clone) |

Options go after `bash -s --`. For example, a new prototype project:

```bash
mkdir myproto && cd myproto && git init
curl -fsSL https://raw.githubusercontent.com/tengolyn/agentbase/v0.3.0/install.sh | AGENTBASE_REF=v0.3.0 bash -s -- --flow prototype
git config core.hooksPath .agents/githooks
```

In the `prototype` flow, fill the Quick check line in `AGENTS.md`; steps 1 and 3 under Then can wait until `--update --flow full`.

## Then
1. Fill every `<…>` in `AGENTS.md` and `.agents/protected`.
2. `git config core.hooksPath .agents/githooks`
3. Write `.agents/product-checklist.md` and turn its items into tasks with the agent.
4. `.agents/agentbase doctor`: git hooks, placeholders left, tools, layout check.

Later: `.agents/agentbase status`, `list`, `add PART`, `remove PART`, `update` ([docs/install.md](docs/install.md#after-install-agentsagentbase)).

The installer prints these steps too; why each matters: [docs/install.md](docs/install.md#after-install).

## Uninstall
- `private`: delete `AGENTS.md`, `CLAUDE.md`, `.agents/`, `.claude/`; remove the `# >>> AgentBase` … `# <<< AgentBase` block from `.git/info/exclude`; `git config --unset core.hooksPath`.
- `shared`: the same files through `git rm -r`, committed through a PR.

## Docs
- [docs/install.md](docs/install.md): options, update, state, switching modes
- [docs/template.md](docs/template.md): what gets installed
- [docs/remote-chat.md](docs/remote-chat.md): talk to Claude Code from Discord
- [AGENTS.md](AGENTS.md) and [docs/maintaining.md](docs/maintaining.md): changing AgentBase itself (agents: start with AGENTS.md)

## License
[Apache-2.0](LICENSE)
