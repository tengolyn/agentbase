#!/usr/bin/env python3
"""PreToolUse hook for Edit|Write|NotebookEdit: exit 2 with the reason when the target is a protected path.

Input: the Claude Code hook JSON on stdin. Globs: .agents/protected (one per line, `!` = allowed exception).
"""
from __future__ import annotations

import fnmatch
import json
import os
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parents[2]


def repo_root(target: Path, cwd: Path) -> Path:
    for start in (target.parent, cwd, HERE):
        while not start.exists() and start != start.parent:
            start = start.parent
        r = subprocess.run(["git", "-C", str(start), "rev-parse", "--show-toplevel"], capture_output=True, text=True)
        if r.returncode == 0 and r.stdout.strip():
            return Path(r.stdout.strip())
    return HERE


def globs(root: Path) -> tuple[list[str], list[str]]:
    f = root / ".agents" / "protected"
    if not f.is_file():
        f = HERE / ".agents" / "protected"
    lines = [ln.strip() for ln in f.read_text().splitlines()] if f.is_file() else []
    lines = [ln for ln in lines if ln and not ln.startswith("#")]
    return [ln for ln in lines if not ln.startswith("!")], [ln[1:] for ln in lines if ln.startswith("!")]


def reason(rel: str, protected: list[str], allowed: list[str]) -> str | None:
    if any(fnmatch.fnmatch(rel, p) for p in allowed):
        return None
    if any(rel == p or fnmatch.fnmatch(rel, p) for p in protected):
        return f"{rel} is a protected path (.agents/protected, AGENTS.md hard rules); agents never edit it."
    return None


def main() -> int:
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    ti = data.get("tool_input") or {}
    fp = ti.get("file_path") or ti.get("notebook_path")
    if not fp:
        return 0
    cwd = Path(data.get("cwd") or os.getcwd())
    target = Path(os.path.normpath(fp if os.path.isabs(fp) else cwd / fp))
    root = repo_root(target, cwd).resolve()
    try:
        rel = target.resolve().relative_to(root).as_posix()
    except ValueError:
        return 0
    msg = reason(rel, *globs(root))
    if msg:
        print(msg, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
