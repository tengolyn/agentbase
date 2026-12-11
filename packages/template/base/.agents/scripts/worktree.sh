#!/usr/bin/env bash
# Task worktree with the agent setup linked in. In private mode the setup is git-ignored, so `git worktree add` alone gives
# a checkout without AGENTS.md, skills or roles; links share one setup and one task queue with the main checkout.
# In shared mode committed setup comes with the checkout; only paths it lacks get linked, plus .agents/state (local,
# never tracked: task queue, feedback log, logs), so builders tick the real task file at its usual relative path.
#
# Usage: .agents/scripts/worktree.sh T-NNN           create ../<repo>-wt/T-NNN on new branch task/T-NNN from origin's default branch
#        .agents/scripts/worktree.sh exp-NAME        the same for an experiment (prototype flow): branch exp/NAME
#        .agents/scripts/worktree.sh --remove ID     remove it (the branch stays)
set -euo pipefail
root=$(git rev-parse --show-toplevel)
cd "$root"
setup=(AGENTS.md CLAUDE.md .agents .claude)
remove=0
[ "${1:-}" = --remove ] && { remove=1; shift; }
id=${1:?usage: worktree.sh [--remove] T-NNN}
wt="$(dirname "$root")/$(basename "$root")-wt/$id"

if [ "$remove" = 1 ]; then
  dirty=$(git -C "$wt" status --porcelain)
  [ -z "$dirty" ] || { echo "$wt has uncommitted changes; commit or discard them first:" >&2; echo "$dirty" >&2; exit 1; }
  [ -L "$wt/.agents/state" ] && rm "$wt/.agents/state"
  for p in "${setup[@]}"; do [ -L "$wt/$p" ] && rm "$wt/$p"; done
  git worktree remove "$wt"
  echo "removed $wt"
  exit 0
fi

base=$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##') || true
base=${base:-main}
git fetch -q origin
case "$id" in exp-?*) branch="exp/${id#exp-}" ;; *) branch="task/$id" ;; esac
git worktree add -q -b "$branch" "$wt" "origin/$base"
mode=$("$root/.agents/scripts/conf.sh" get mode)
linked=()
for p in "${setup[@]}"; do
  if [ -e "$p" ] && [ ! -e "$wt/$p" ]; then ln -s "$root/$p" "$wt/$p"; linked+=("$p"); fi
done
# shared mode: .agents is a real folder from git; share the local state folder (the one task queue) with this checkout
if [ -d .agents/state ] && [ -d "$wt/.agents" ] && [ ! -L "$wt/.agents" ]; then
  if [ ! -e "$wt/.agents/state" ]; then ln -s "$root/.agents/state" "$wt/.agents/state"; linked+=(.agents/state)
  else echo "warning: $wt/.agents/state is tracked by git, so it can't be linked: untrack it (check_layout.sh says how)" >&2; fi
fi
echo "$wt (mode $mode, branch $branch from origin/$base, linked: ${linked[*]:-none})"
[ "$mode" = shared ] || [ ${#linked[@]} -gt 0 ] || echo "warning: private mode but nothing linked: the worktree has no setup" >&2
