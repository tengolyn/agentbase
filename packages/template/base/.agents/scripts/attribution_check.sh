#!/bin/sh
# Attribution gate (install option attribution, read with .agents/scripts/conf.sh get attribution): text on stdin.
# off (default): exit 1 and list each attribution line (Co-Authored-By:, "Generated with"); on: always exit 0.
# Used by the commit-msg and pre-push hooks and merge_task.sh, so the pattern lives here only.
#
# Usage: .agents/scripts/attribution_check.sh < text    exit 0 = fine, 1 = attribution line found while off
here=$(cd "$(dirname "$0")" && pwd)
mode=$("$here/conf.sh" get attribution 2>/dev/null || echo off)
if [ "$mode" = on ]; then cat > /dev/null; exit 0; fi
bad=$(grep -v '^#' | grep -iE '^[[:space:]]*co-authored-by:|generated with' || true)
[ -z "$bad" ] && exit 0
printf '%s\n' "$bad"
exit 1
