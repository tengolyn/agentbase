#!/usr/bin/env bash
# Local CI: runs the steps in .agents/ci_steps that the branch's changes can break, one at a time, and prints one
# summary table. A step runs when a changed file starts with one of its paths (`*` = always). Changed = committed
# since the merge base with --base, plus uncommitted and untracked files.
# Step file: one step per line, tab-separated `name<TAB>paths<TAB>command` (paths space-separated); `#` comments.
#
# Usage: .agents/scripts/ci.sh [--base REF] [--all] [--plan]
#   --base REF  compare against REF (default origin's default branch)
#   --all       every step, whatever changed
#   --plan      print the steps that would run, then exit
# Exit 0 = all green, 1 = a step failed, 2 = usage or setup error.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$(git -C "$here" rev-parse --show-toplevel)" || exit 2
steps_file=.agents/ci_steps base= all=0 plan=0
usage() { sed -n '7,10s/^# \{0,1\}//p' "$here/ci.sh" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --base) [ $# -ge 2 ] || usage; base=$2; shift 2 ;;
    --all) all=1; shift ;;
    --plan) plan=1; shift ;;
    *) usage ;;
  esac
done
[ -f "$steps_file" ] || { echo "ci: missing $steps_file" >&2; exit 2; }
if [ -z "$base" ]; then
  d=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null) || true
  base=${d:-$(git rev-parse -q --verify origin/main >/dev/null && echo origin/main || echo main)}
fi
mb=$(git merge-base "$base" HEAD 2>/dev/null) || { echo "ci: no merge base with $base" >&2; exit 2; }
changed=$({ git diff --name-only "$mb"; git ls-files --others --exclude-standard; } | sort -u | sed '/^$/d')

names=() cmds=()
while IFS=$'\t' read -r name paths cmd; do
  case "$name" in ''|'#'*) continue ;; esac
  [ -n "${cmd:-}" ] || { echo "ci: $steps_file: step '$name' needs name<TAB>paths<TAB>command" >&2; exit 2; }
  run=$all
  read -ra pa <<<"$paths"  # no glob expansion: `*` stays a word
  for p in "${pa[@]}"; do
    [ "$p" = '*' ] && run=1
    [ "$run" = 1 ] && break
    while IFS= read -r f; do case "$f" in "$p"*) run=1; break ;; esac; done <<<"$changed"
  done
  [ "$run" = 1 ] && { names+=("$name"); cmds+=("$cmd"); }
done < <(sed 's/\r$//' "$steps_file")

if [ "$plan" = 1 ]; then
  echo "base $base ($(printf '%s\n' "$changed" | sed '/^$/d' | wc -l) changed files)"
  printf '%s\n' "${names[@]}"; exit 0
fi
logs=$(mktemp -d "${TMPDIR:-/tmp}/ci.XXXXXX") rows=() fail=0 t_all=$SECONDS
for i in "${!names[@]}"; do
  n=${names[$i]} log="$logs/${names[$i]//\//_}.log" t=$SECONDS
  if bash -c "${cmds[$i]}" >"$log" 2>&1; then r=pass; else r=FAIL; fail=1; tail -20 "$log" >&2; fi
  note=$(tail -1 "$log" | cut -c1-80); note=${note//|//}; note=${note:-no output}
  [ "$r" = pass ] || note="$note; log $log"
  rows+=("| $n | $r | $((SECONDS - t))s | $note |")
done
echo
echo "| step | result | time | detail |"
echo "|---|---|---|---|"
[ ${#rows[@]} -eq 0 ] || printf '%s\n' "${rows[@]}"
echo "| total | $([ $fail = 0 ] && echo pass || echo FAIL) | $((SECONDS - t_all))s | base $base, ${#names[@]} step(s) |"
[ $fail = 0 ] && rm -rf "$logs"
exit $fail
