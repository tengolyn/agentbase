#!/usr/bin/env python3
"""Generate the Claude Code files in .claude/ from .agents/ (the tool-neutral source); stdlib only.

Writes .claude/agents/<role>.md (description = the role's **Role:** line), .claude/skills/<name>/SKILL.md (name and
description from the skill's frontmatter), .claude/rules/<name>.md (copies of .agents/rules/) and a CLAUDE.md
(`@AGENTS.md`) beside every nested AGENTS.md. Claude-only frontmatter comes from .claude/link_params.json.
`--check` writes nothing, names each stale, missing or extra file, exits 1.
Usage: python3 .agents/scripts/gen_claude_links.py [--check]
"""
from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKIP_ROLES = {"orchestrator"}  # the main session, never spawned as a sub-agent
SKIP_DIRS = {".git", "node_modules", ".venv", "venv", ".agents", ".claude", "dist", "build", "vendor"}


def _role_desc(src: Path) -> str:
    m = re.search(r"^\*\*Role:\*\*\s*(.+?)\s*$", src.read_text(), re.M)
    if not m:
        raise SystemExit(f"{src}: no **Role:** line")
    return m.group(1)


def _frontmatter(src: Path) -> dict:
    """The flat `key: value` frontmatter of a skill (Agent Skills format: name = folder, description)."""
    parts = src.read_text().split("---\n", 2)
    if parts[0] or len(parts) < 3:
        raise SystemExit(f"{src}: no frontmatter (--- name, description ---)")
    meta = {}
    for line in parts[1].splitlines():
        k, sep, v = line.partition(":")
        if sep and not line.startswith((" ", "\t")):
            v = v.strip()
            meta[k.strip()] = json.loads(v) if v.startswith('"') else v
    if meta.get("name") != src.parent.name or not meta.get("description"):
        raise SystemExit(f"{src}: frontmatter needs name = folder name and a description")
    return meta


def _val(v) -> str:
    return json.dumps(v) if isinstance(v, bool) else str(v)


def _walk(root: Path, name: str) -> list:
    """Directories below the root (not the root itself) that hold a file called `name`."""
    out = []
    for d, dirs, files in os.walk(root):
        dirs[:] = [x for x in dirs if x not in SKIP_DIRS]
        if name in files and Path(d) != root:
            out.append(Path(d))
    return sorted(out)


def _render(name: str, desc: str, params: dict | None, body: str) -> str:
    fm = [f"name: {name}", f"description: {json.dumps(desc, ensure_ascii=False)}"]
    fm += [f"{k}: {_val(v)}" for k, v in (params or {}).items()]
    return "---\n" + "\n".join(fm) + f"\n---\n\n{body}\n"


def sources(root: Path = ROOT) -> dict:
    """Each generated path (relative to root) with its expected content."""
    pf = root / ".claude/link_params.json"
    params = json.loads(pf.read_text()) if pf.is_file() else {}
    out, names = {}, {"agents": set(), "skills": set()}
    for src in sorted((root / ".agents/agents").glob("*/AGENT.md")):
        role = src.parent.name
        if role in SKIP_ROLES:
            continue
        names["agents"].add(role)
        body = f"You are the `{role}`. Follow [.agents/agents/{role}/AGENT.md](../../.agents/agents/{role}/AGENT.md)."
        out[f".claude/agents/{role}.md"] = _render(role, _role_desc(src), params.get("agents", {}).get(role), body)
    for src in sorted((root / ".agents/skills").glob("*/SKILL.md")):
        n = src.parent.name
        names["skills"].add(n)
        body = f"Follow [.agents/skills/{n}/SKILL.md](../../../.agents/skills/{n}/SKILL.md)."
        out[f".claude/skills/{n}/SKILL.md"] = _render(n, _frontmatter(src)["description"], params.get("skills", {}).get(n), body)
    for src in sorted((root / ".agents/rules").glob("*.md")):
        out[f".claude/rules/{src.name}"] = src.read_text()
    for d in _walk(root, "AGENTS.md"):
        out[f"{d.relative_to(root).as_posix()}/CLAUDE.md"] = "@AGENTS.md\n"
    for kind in names:
        for key in params.get(kind, {}):
            if key not in names[kind]:
                raise SystemExit(f".claude/link_params.json: {kind} key '{key}' has no source in .agents/")
    return out


def existing(root: Path = ROOT) -> set:
    found = [*(root / ".claude/agents").glob("*.md"), *(root / ".claude/skills").glob("*/SKILL.md"),
             *(root / ".claude/rules").glob("*.md"), *(d / "CLAUDE.md" for d in _walk(root, "CLAUDE.md"))]
    return {p.relative_to(root).as_posix() for p in found}


def main(argv: list | None = None, root: Path = ROOT) -> int:
    check = "--check" in (sys.argv[1:] if argv is None else argv)
    want, problems = sources(root), []
    for rel, content in want.items():
        p = root / rel
        now = p.read_text() if p.is_file() else None
        if now != content:
            problems.append(f"{'missing' if now is None else 'stale'}: {rel}")
            if not check:
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text(content)
    for rel in sorted(existing(root) - set(want)):
        problems.append(f"extra: {rel}")
        if not check:
            (root / rel).unlink()
            if rel.startswith(".claude/skills/"):
                try:
                    (root / rel).parent.rmdir()
                except OSError:
                    pass
    if check and problems:
        print("\n".join(problems))
        print("run: python3 .agents/scripts/gen_claude_links.py")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
