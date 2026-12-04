---
name: create_agent
description: "Add a new role: a standing set of duties, reads, writes and limits."
---

# Skill: create_agent

## Procedure
1. **Confirm it is a role:** recurring duties that no current role covers. Otherwise extend an existing role or write a skill.
2. **Write** `.agents/agents/<snake_name>/AGENT.md`: `# Agent: <name>`, `**Role:**` (one line), then bullets for Skills, Reads, Writes and Boundary (what it never does). Add Output when its result has a fixed form.
3. **Link** (roles Claude Code spawns as sub-agents): run `python3 .agents/scripts/gen_claude_links.py` (writes `.claude/agents/<name>.md`; description = the `**Role:**` line). Claude-only fields (`model`, `tools` when limited, e.g. read-only, `effort`, `maxTurns`) go in `.claude/link_params.json` `agents`. Keep the role file at 30 lines or fewer. Roles run by the app itself (e.g. an AI step inside the product) live outside `.agents/agents/`.
4. **List it** in `.agents/README.md`.

**Evidence:** the files exist, the README lists the role, and `.agents/scripts/check_layout.sh` passes.
