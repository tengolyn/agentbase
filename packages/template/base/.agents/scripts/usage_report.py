#!/usr/bin/env python3
"""Token use by role and model from this project's Claude Code transcripts; stdlib only, reads, never writes.

Reads ~/.claude/projects/<slug>/ for the repo root and its task worktrees (<root>-wt/*): the main session counts
as `orchestrator`, each sub-agent as its role (subagents/agent-*.meta.json agentType). Shows tokens per role and
model and the orchestrator's share: the main session's context is re-read every turn, so a high share means
reading and building stayed in the main session (delegate_task step 3).
Usage: python3 .agents/scripts/usage_report.py [--since YYYY-MM-DD] [--sessions N] [--dir PATH]
"""
from __future__ import annotations

import argparse
import json
import re
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
COLS = ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens")


def project_dirs(root: Path, base: Path) -> list:
    """Transcript folders of the repo root and its worktrees (Claude Code names them after the path)."""
    slug = re.sub(r"[^A-Za-z0-9]", "-", str(root))
    return sorted(d for d in base.glob("*") if d.is_dir() and (d.name == slug or d.name.startswith(slug + "-wt-")))


def _rows(path: Path, since: str):
    """(timestamp, model, usage) for each assistant message in one transcript."""
    for line in path.open(errors="ignore"):
        try:
            d = json.loads(line)
        except ValueError:
            continue
        m = d.get("message")
        if d.get("type") != "assistant" or not isinstance(m, dict) or "usage" not in m:
            continue
        ts = d.get("timestamp", "")
        if since and ts[:10] < since:
            continue
        yield ts, m.get("model", "?"), m["usage"]


def collect(dirs: list, since: str = "") -> tuple:
    """Totals per (role, model) and per session: {key: [messages, *COLS]}."""
    by_role, by_session = defaultdict(lambda: [0] * 5), defaultdict(lambda: [0] * 5)
    for d in dirs:
        for main in d.glob("*.jsonl"):
            files = [(main, "orchestrator")]
            for sub in sorted((d / main.stem / "subagents").glob("agent-*.jsonl")):
                meta = sub.with_name(sub.stem + ".meta.json")
                role = json.loads(meta.read_text()).get("agentType", "?") if meta.is_file() else "sub-agent"
                files.append((sub, role))
            for f, role in files:
                for _, model, u in _rows(f, since):
                    for acc in (by_role[(role, model)], by_session[main.stem]):
                        acc[0] += 1
                        for i, c in enumerate(COLS, 1):
                            acc[i] += u.get(c) or 0
    return by_role, by_session


def _fmt(n: int) -> str:
    return f"{n / 1e6:.1f}M" if n >= 1e6 else f"{n / 1e3:.0f}k" if n >= 1e3 else str(n)


def report(by_role: dict, by_session: dict, sessions: int = 0) -> str:
    if not by_role:
        return "no transcripts found"
    total = sum(sum(v[1:]) for v in by_role.values()) or 1
    out = [f"{'role':18} {'model':22} {'msgs':>6} {'input':>8} {'cache_wr':>9} {'cache_rd':>9} {'output':>8} {'share':>6}"]
    for (role, model), v in sorted(by_role.items(), key=lambda kv: -sum(kv[1][1:])):
        out.append(f"{role:18} {model:22} {v[0]:>6} " + " ".join(f"{_fmt(x):>8}" for x in v[1:2])
                   + f" {_fmt(v[2]):>9} {_fmt(v[3]):>9} {_fmt(v[4]):>8} {sum(v[1:]) / total:>6.0%}")
    orch = sum(sum(v[1:]) for (r, _), v in by_role.items() if r == "orchestrator")
    out.append(f"orchestrator share: {orch / total:.0%} of {_fmt(total)} tokens")
    if sessions:
        out.append(f"\ntop {sessions} sessions by tokens:")
        for s, v in sorted(by_session.items(), key=lambda kv: -sum(kv[1][1:]))[:sessions]:
            out.append(f"  {s}  {v[0]:>5} msgs  {_fmt(sum(v[1:])):>8}")
    return "\n".join(out)


def main(argv: list | None = None) -> int:
    p = argparse.ArgumentParser(description="Token use by role and model from Claude Code transcripts.")
    p.add_argument("--since", default="", help="only messages on or after YYYY-MM-DD")
    p.add_argument("--sessions", type=int, default=0, help="also list the N largest sessions")
    p.add_argument("--dir", type=Path, help="one transcript folder instead of this repo's")
    a = p.parse_args(argv)
    dirs = [a.dir] if a.dir else project_dirs(ROOT, Path.home() / ".claude" / "projects")
    print(report(*collect(dirs, a.since), sessions=a.sessions))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
