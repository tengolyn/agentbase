#!/usr/bin/env python3
"""PreToolUse hook for Bash: exit 2 with the reason when a command would approve a PR or change the owner's approval keys.

Input: the Claude Code hook JSON on stdin. Only the owner approves (.agents/scripts/review.sh, AGENTS.md hard rules).
"""
from __future__ import annotations

import json
import re
import sys

RULES = [
    (r"\bgh\s+pr\s+review\b[^|;&]*\s(--approve|-a)\b", "approving a PR"),
    (r"\bgh\s+(pr|issue)\s+edit\b[^|;&]*--add-label[=\s]+[\"']?[^\s\"']*\bapproved\b", "adding the approved label"),
    (r"\bgh\s+api\b[^|;&]*\blabels\b[^|;&]*\bapproved\b", "adding the approved label"),
    (r"\bgh\s+api\b[^|;&]*\breviews\b[^|;&]*\bAPPROVE\b", "approving a PR"),
    (r"\breview\.sh\s+(approve|init)\b", "running the owner's review.sh approve or init"),
    (r"(>|\btee\b|\bsed\s+-i|\bcp\b|\bmv\b|\brm\b|\bln\b)[^|;&]*\.agents/approvers\b", "changing .agents/approvers"),
]


def reason(cmd: str) -> str | None:
    for pattern, what in RULES:
        if re.search(pattern, cmd):
            return f"{what} is the owner's step (AGENTS.md hard rules: agents never approve); ask the owner to review the PR."
    return None


def main() -> int:
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    msg = reason((data.get("tool_input") or {}).get("command") or "")
    if msg:
        print(msg, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
