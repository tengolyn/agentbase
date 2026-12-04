---
name: create_skill
description: "Add a new skill: a repeatable procedure with checkable evidence."
---

# Skill: create_skill

## Procedure
1. **Confirm it is a skill:** a procedure done more than once, with a clear end. One-off work is a task; a standing role is an agent.
2. **Keep it narrow:** if the steps branch a lot, split it into several skills.
3. **Write** `.agents/skills/<snake_name>/SKILL.md` in the Agent Skills format: frontmatter `name` (= folder) and `description` (one line, ≤1536 chars), then `# Skill: <name>`, `## Procedure` (numbered, dense, a why on non-obvious steps), `**Evidence:**` (how anyone checks it was done). Put long examples or schemas in `reference/` next to it; a worked example teaches the reasoning and is never the answer key (the skill says to form one's own verdict before opening it).
4. **Link:** run `python3 .agents/scripts/gen_claude_links.py` (writes `.claude/skills/<snake_name>/SKILL.md`); Claude-only fields (e.g. `disable-model-invocation: true` for a skill with side effects) go in `.claude/link_params.json` `skills`. Never hand-edit the link. Why: Claude Code discovers skills there; hand copies drift.
5. **List it** in the skills row of `.agents/README.md` and in the roles that use it.

**Evidence:** both files exist, `gen_claude_links.py --check` passes, the README lists the skill, and `.agents/scripts/check_layout.sh` passes.
