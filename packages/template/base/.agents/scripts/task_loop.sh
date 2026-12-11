#!/usr/bin/env bash
# Task loop: run headless Claude Code again and again until the task queue has no ready task.
# Works only on queued tasks (.agents/state/tasks/planned/): never creates work. Each iteration is one fresh `claude -p`
# session with .agents/prompts/task_loop.md: it finishes one wave (independent ready tasks in parallel, else one task)
# through PRs, then exits. Never started automatically.
#
# Ready = planned, every depends: id in done/, no `## Holds` line. Work left = ready tasks + active tasks owned by
# task-loop. Progress = origin's default branch (origin/HEAD; fallback main) moved, the done count rose or work left changed.
#
# Usage: .agents/scripts/task_loop.sh [--max N] [--stall N] [--timebox MIN] [--model M] [--budget USD] [--min-mem MB] [--once] [--dry-run]
#   --max N        iterations at most (default 40)
#   --stall N      stop after N iterations in a row with no progress on the default branch (default 3)
#   --timebox MIN  kill an iteration after MIN minutes (default 120)
#   --model M      claude model (default opus)
#   --budget USD   per-iteration spend cap passed to claude (--max-budget-usd); default none
#   --min-mem MB   before each iteration wait until this much memory is available (default 2048; 0 = off)
# Stop: touch .agents/state/TASK_OFF  (checked before every iteration)  or Ctrl-C / kill the pid in .agents/state/task-loop/pid
#
# Runs with --dangerously-skip-permissions: the session may run any command without asking. The prompt's hard limits
# are instructions, not enforcement. Run it only in a dev container or sandbox, never on a machine with data you can't lose.
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$root"
mode=$(.agents/scripts/conf.sh get mode)
if [ "$(.agents/scripts/conf.sh get flow)" = prototype ]; then
  echo "task_loop: not in the prototype flow (no queue, direct commits; .agents/prototype.md). Switch with install.sh --update --flow full" >&2
  exit 2
fi
prompt_file=.agents/prompts/task_loop.md
tasks=.agents/state/tasks
state=.agents/state/task-loop
stop_file=.agents/state/TASK_OFF

base=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##') || true
base=${base:-main}

max=40 stall_max=3 timebox=120 model=opus budget="" min_mem=2048 once=0 dry=0
while [ $# -gt 0 ]; do
  case "$1" in
    --max) max="$2"; shift ;;
    --stall) stall_max="$2"; shift ;;
    --timebox) timebox="$2"; shift ;;
    --model) model="$2"; shift ;;
    --budget) budget="$2"; shift ;;
    --min-mem) min_mem="$2"; shift ;;
    --once) once=1 ;;
    --dry-run) dry=1 ;;
    -h|--help) sed -n '2,20p' "$root/.agents/scripts/$(basename "$0")"; exit 0 ;;
    *) echo "unknown option $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done

cmd=(timeout "${timebox}m" claude -p --dangerously-skip-permissions --model "$model" --output-format json)
[ -n "$budget" ] && cmd+=(--max-budget-usd "$budget")

avail_mb() {  # MemAvailable in MB; a large number when it cannot be read (then no wait)
  awk '/^MemAvailable:/ {print int($2 / 1024); found = 1} END {if (!found) print 999999}' /proc/meminfo 2>/dev/null || echo 999999
}

ready_tasks() {  # ids of planned tasks whose depends: are all in done/ and that carry no `## Holds` line
  local f d deps ok
  for f in "$tasks"/planned/T-*.md; do
    [ -e "$f" ] || continue
    grep -q '^## Holds' "$f" && continue
    deps=$(sed -n 's/^depends:[[:space:]]*\[\(.*\)\].*/\1/p' "$f" | tr ',' ' ')
    ok=1; for d in $deps; do [ -e "$tasks/done/$d.md" ] || { ok=0; break; }; done
    [ "$ok" = 0 ] || basename "$f" .md
  done
}
work_left() {  # ready tasks + active tasks the loop owns; "missing" without a task queue
  [ -d "$tasks/planned" ] || { echo missing; return; }
  echo $(( $(ready_tasks | wc -l) + $(grep -l '^owner: task-loop' "$tasks"/active/T-*.md 2>/dev/null | wc -l) ))
}
done_count() { ls "$tasks"/done/T-*.md 2>/dev/null | wc -l | tr -d ' '; }

if [ "$dry" = 1 ]; then
  git fetch -q origin || true
  printf 'work left: %s (ready: %s) (default branch %s, mode %s)\n' "$(work_left)" "$(ready_tasks | tr '\n' ' ')" "$base" "$mode"
  printf 'cd %q && %s < %q\n' "$root" "$(printf '%q ' "${cmd[@]}")" "$prompt_file"
  exit 0
fi

command -v claude >/dev/null || { echo "claude CLI not found" >&2; exit 1; }
[ -f "$prompt_file" ] || { echo "missing $prompt_file" >&2; exit 1; }
mkdir -p "$state"
exec 9>"$state/lock"
flock -n 9 || { echo "another task loop is running" >&2; exit 1; }
echo $$ > "$state/pid"
trap 'rm -f "$state/pid"' EXIT
summary="$state/summary.log"

i=0 stall=0
while :; do
  if [ -e "$stop_file" ]; then echo "stop file $stop_file present: stopping"; break; fi
  git fetch -q origin || echo "warning: git fetch failed"
  left=$(work_left)
  if [ "$left" = missing ]; then echo "missing $tasks/planned: run install.sh" >&2; exit 1; fi
  if [ "$left" = 0 ]; then echo "no ready task: done (held or blocked tasks wait for the owner)"; break; fi
  if [ "$i" -ge "$max" ]; then echo "reached --max $max iterations: stopping"; break; fi
  # wait for memory: a session runs tests and builds locally; starting short gets it killed mid-task
  waited=0
  while [ "$min_mem" -gt 0 ] && [ "$(avail_mb)" -lt "$min_mem" ] && [ ! -e "$stop_file" ]; do
    [ "$waited" = 1 ] || echo "$(date -u +%Y%m%dT%H%M%SZ) waiting: $(avail_mb) MB available, need $min_mem" | tee -a "$summary"
    waited=1
    sleep 10  # short, so the stop file ends the wait quickly
  done
  if [ -e "$stop_file" ]; then echo "stop file $stop_file present: stopping"; break; fi
  i=$((i + 1))
  # start each iteration from a clean, current default branch when the tree allows it; leftovers are the session's to resolve
  if [ -z "$(git status --porcelain --untracked-files=no)" ]; then
    git switch -q "$base" && git pull -q --ff-only origin "$base" || echo "warning: could not update $base"
  fi
  main_before=$(git rev-parse origin/$base)
  done_before=$(done_count)
  ts=$(date -u +%Y%m%dT%H%M%SZ)
  log="$state/$ts-$i.json"
  printf '%s iteration %s: %s task(s) left, %s %s\n' "$ts" "$i" "$left" "$base" "${main_before:0:7}" | tee -a "$summary"
  rc=0
  "${cmd[@]}" < "$prompt_file" > "$log" 2> "$log.err" || rc=$?
  line=$(python3 -c 'import json,sys
try:
    d = json.load(open(sys.argv[1]))
    r = str(d.get("result", "")).strip().splitlines()
    loop = [x for x in r if x.startswith("LOOP:")]
    print((loop[-1] if loop else (r[-1] if r else "(no result)"))[:300], "| cost", d.get("total_cost_usd"))
except Exception as e:
    print("(unreadable result:", e, ")")' "$log")
  git fetch -q origin || true
  main_after=$(git rev-parse origin/$base)
  left_after=$(work_left)
  done_after=$(done_count)
  printf '  rc %s  %s  open %s -> %s  %s %s -> %s\n' "$rc" "$line" "$left" "$left_after" "$base" "${main_before:0:7}" "${main_after:0:7}" \
    | tee -a "$summary"
  case "$line" in LOOP:\ nothing-left*) echo "session reports nothing left: stopping"; break ;; esac
  if [ "$main_after" = "$main_before" ] && [ "$left_after" = "$left" ] && [ "$done_after" = "$done_before" ]; then
    stall=$((stall + 1))
    if [ "$stall" -ge "$stall_max" ]; then echo "no progress for $stall iteration(s): stopping"; break; fi
  else
    stall=0
  fi
  [ "$once" = 1 ] && break
done
echo "task loop finished after $i iteration(s). Summary: $summary"
