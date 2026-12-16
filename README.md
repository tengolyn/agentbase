# AgentBase

A ready-made agent setup for [Claude Code](https://claude.com/claude-code): roles, skills, a task queue and safety hooks, installed into any git project with one command.

Alpha (0.x): changes are listed in the [CHANGELOG](CHANGELOG.md).

## Install

Needs macOS or Linux (Windows through WSL), `git` 2.29+, `curl` and `python3`. From your project's root:

```bash
curl -fsSL https://raw.githubusercontent.com/tengolyn/agentbase/v0.3.0/install.sh | AGENTBASE_REF=v0.3.0 bash
```

A setup wizard asks what you want: **Simple** (pick a preset) or **Advanced** (choose each part). Prefer flags, or want to see every option? See [docs/install.md](docs/install.md).

## Then

1. Fill every `<…>` in `AGENTS.md` and `.agents/protected`.
2. Run `.agents/agentbase doctor` and fix what it lists.
3. Write `.agents/product-checklist.md`, then turn its items into tasks with the agent.

Later, `.agents/agentbase` shows and changes the setup: `status`, `add`, `remove`, `update`.

## Docs

- [Install, options and updates](docs/install.md)
- [What gets installed](docs/template.md)
- [Remote chat from Discord](docs/remote-chat.md)
- [Developing AgentBase](AGENTS.md)

## License

[Apache-2.0](LICENSE)
