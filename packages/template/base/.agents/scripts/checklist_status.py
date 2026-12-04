#!/usr/bin/env python3
"""Status of each product-checklist item, derived from the tasks that name it (`checklist: C3`); stdlib only, reads only.

Per item: tasks by status and one verdict: gap (no live task), open, done (every live task done; dropped tasks don't
count). `--check` exits 1 on a duplicate item id or a task naming an id the checklist doesn't have (check_layout.sh).
Usage: python3 .agents/scripts/checklist_status.py [--check] [--gaps]
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ITEM = re.compile(r"^\s*-\s*\[(C\d+)\]\s*(.+?)\s*$")
FIELD = re.compile(r"^checklist:\s*([^#\n]*)", re.M)
STATUSES = ("planned", "active", "done", "dropped")


def items(text: str) -> list:
    """(id, outcome) for each `- [Cn] outcome` line, in file order."""
    return [m.groups() for m in map(ITEM.match, text.splitlines()) if m]


def task_refs(tasks_dir: Path) -> list:
    """(task id, status, [item ids]) for each task file; refs that are not ids are ignored."""
    out = []
    for st in STATUSES:
        for f in sorted((tasks_dir / st).glob("T-*.md")):
            m = FIELD.search(f.read_text(errors="ignore"))
            refs = re.findall(r"\bC\d+\b", m.group(1)) if m else []
            out.append((f.stem, st, refs))
    return out


def status(item_list: list, tasks: list) -> list:
    """(id, outcome, {status: [task ids]}, verdict) per item."""
    rows = []
    for cid, text in item_list:
        by = {st: [t for t, s, refs in tasks if s == st and cid in refs] for st in STATUSES}
        live = by["planned"] + by["active"] + by["done"]
        verdict = "dropped" if "(dropped" in text else "gap" if not live else "done" if live == by["done"] else "open"
        rows.append((cid, text, by, verdict))
    return rows


def problems(item_list: list, tasks: list) -> list:
    ids = [cid for cid, _ in item_list]
    out = [f"duplicate checklist id {c}" for c in sorted({c for c in ids if ids.count(c) > 1})]
    out += [f"{t}: checklist {r} not in product-checklist.md" for t, _, refs in tasks for r in refs if r not in ids]
    return out


def main(argv: list | None = None, root: Path = ROOT) -> int:
    args = sys.argv[1:] if argv is None else argv
    cl = root / ".agents/product-checklist.md"
    if not cl.is_file():
        print("no .agents/product-checklist.md")
        return 1 if "--check" in args else 0
    item_list, tasks = items(cl.read_text()), task_refs(root / ".agents/state/tasks")
    bad = problems(item_list, tasks)
    if "--check" in args:
        if bad:
            print("\n".join(bad))
        return 1 if bad else 0
    rows = status(item_list, tasks)
    for cid, text, by, verdict in rows:
        if "--gaps" in args and verdict != "gap":
            continue
        tl = ", ".join(f"{st} {' '.join(ts)}" for st, ts in by.items() if ts and st != "dropped") or "-"
        print(f"{cid:5} {verdict:7} {text[:60]:60}  {tl}")
    done = sum(r[3] == "done" for r in rows)
    print(f"{done}/{len(rows)} done; gaps: {' '.join(r[0] for r in rows if r[3] == 'gap') or 'none'}")
    for p in bad:
        print(f"warning: {p}")
    old = len(re.findall(r"^\s*-\s*\[[ xX]\]", cl.read_text(), re.M))
    if old:
        print(f"note: {old} item(s) in the old checkbox format: give each an id (`- [C1] outcome`), drop ticks and PR numbers")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
