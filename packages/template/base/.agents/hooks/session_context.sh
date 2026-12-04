#!/bin/sh
# SessionStart (compact): re-print AGENTS.md section 0 (who's who) so it survives compaction. Never fails.
f="$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd)/AGENTS.md"
if [ -f "$f" ]; then
  if grep -q '^## 0\.' "$f"; then
    awk '/^## 0\./{p=1;print;next} p&&/^## /{exit} p' "$f"
  else
    head -n 15 "$f"
  fi
fi
exit 0
