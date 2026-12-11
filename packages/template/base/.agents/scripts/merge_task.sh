#!/usr/bin/env bash
# The orchestrator's merge gate for one task branch (work_task step 7). Stops at the first failed step; nothing after it runs.
# Rebase task/T-NNN on origin's default branch, refuse attribution lines while attribution is off (commits, PR body;
# attribution_check.sh) and a `hold` label, run the
# AGENTS.md Validate line on the rebased branch, push (--force-with-lease), open or reuse the PR; in `github` CI mode
# (.agents/scripts/conf.sh get ci) also wait for its GitHub checks: failed, pending or never started = no merge. Then the owner review
# (review.sh check, install option review; none = skip), squash-merge exactly the checked head, verify
# MERGED, update the main checkout, remove the worktree and the local branch.
# Works in the task worktree (../<repo>-wt/T-NNN, from worktree.sh) or in the main checkout on task/T-NNN.
# Validate log: .agents/state/ci/T-NNN.log in the main checkout (kept after the worktree is gone; git-ignored).
#
# Usage: .agents/scripts/merge_task.sh T-NNN "pr body"
#   env VALIDATE="cmd"  override the command read from the AGENTS.md Validate line
# Exit 0 = merged, 1 = a step failed (the message names it), 2 = usage or setup error, 3 = waiting for the owner's review.
# Setup change control: a diff touching AGENTS.md, CLAUDE.md, a nested AGENTS.md, .agents/agents/**, .agents/rules/**
# or a SKILL.md needs a `setup-change:` section in the PR body naming one trigger (AGENTS.md section 7).
# Test hook: merge_task.sh --setup-check "body" reads changed paths on stdin; exit 1 when the trigger is missing.
set -euo pipefail
SETUP_RE='^(AGENTS|CLAUDE)\.md$|^.+/AGENTS\.md$|^\.agents/(agents|rules)/|^\.agents/skills/[^/]+/SKILL\.md$'
setup_check() {  # setup_check BODY, changed paths on stdin: 0 = fine, 1 = setup files changed without a trigger
  local files sec; files=$(grep -E "$SETUP_RE" || true); [ -n "$files" ] || return 0
  sec=$(awk 'tolower($0) ~ /^setup-change:/ {on=1; sub(/^[^:]*:/,""); print; next} on && /^[a-z-]+:[[:space:]]*$/ {exit} on' <<<"$1")
  if grep -qiE '(^|[^a-z-])(structure|command|dependency)([^a-z-]|$)' <<<"$sec" ||
     grep -qiE 'repeated-mistake.*(T-[0-9]+|#[0-9]+)' <<<"$sec" ||
     grep -qiE 'owner[^0-9]*[0-9]{4}-[0-9]{2}-[0-9]{2}' <<<"$sec"; then return 0; fi
  {
    echo "setup files changed without a trigger (AGENTS.md section 7):"; sed 's/^/  /' <<<"$files"
    echo "add a section to the PR body naming one trigger:"
    echo "  setup-change:"
    echo "  - repeated-mistake T-NNN / #NN | structure | command | dependency | owner YYYY-MM-DD"
  } >&2
  return 1
}
if [ "${1:-}" = --setup-check ]; then setup_check "${2:-}"; exit $?; fi
[ $# -eq 2 ] && [[ $1 =~ ^T-[0-9]+$ ]] && [ -n "$2" ] || { sed -n '12,14s/^# \{0,1\}//p' "$0" >&2; exit 2; }
T=$1 BODY=$2
here=$(cd "$(dirname "$0")" && pwd)
MAIN=$(cd "$here" && cd "$(git rev-parse --path-format=absolute --git-common-dir)/.." && pwd)
WT="$(dirname "$MAIN")/$(basename "$MAIN")-wt/$T"
LOG=$MAIN/.agents/state/ci/$T.log
die() { echo "merge_task $T: $1" >&2; exit "${2:-1}"; }

ci=$("$here/conf.sh" get ci)
case "$ci" in local|github) ;; *) die ".agents/install.conf: unknown ci '$ci' (local or github)" 2 ;; esac
base=$(git -C "$MAIN" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##') || true
base=${base:-main}
command -v gh >/dev/null || die "gh not found" 2

bad=$("$here/attribution_check.sh" <<<"$BODY") || die "PR body carries an attribution line (attribution off; AGENTS.md Git and PRs): $bad"
if [ -d "$WT" ]; then dir=$WT; else dir=$MAIN; fi
cd "$dir"
[ "$(git branch --show-current)" = "task/$T" ] || die "$dir is not on task/$T (and no worktree $WT)"
if [ -z "${VALIDATE:-}" ]; then  # first `…` on the branch's AGENTS.md Validate line
  VALIDATE=$(grep -m1 '^- \*\*Validate\*\*' AGENTS.md 2>/dev/null | sed -n 's/^[^`]*`\([^`]*\)`.*/\1/p')
fi
[ -n "$VALIDATE" ] && [[ $VALIDATE != *'<'* ]] || die "no Validate command: fill the AGENTS.md Validate line (or set VALIDATE)" 2
[ -z "$(git status --porcelain --untracked-files=no)" ] || die "uncommitted changes in $dir"
git fetch -q origin
git rebase -q "origin/$base" || die "REBASE CONFLICT: resolve in $dir (git rebase --continue), then re-run"
[ -n "$(git log --format=%h "origin/$base..HEAD")" ] || die "no commits on task/$T over origin/$base"
bad=$(git log --format=%B "origin/$base..HEAD" | "$here/attribution_check.sh") || die "attribution line in a commit message (attribution off; reword it): $bad"
git diff --name-only "origin/$base...HEAD" | setup_check "$BODY" || die "SETUP CHANGE needs a trigger (see above)"

mkdir -p "$(dirname "$LOG")"
echo "validate: $VALIDATE"
if ! bash -c "$VALIDATE" >"$LOG" 2>&1; then tail -15 "$LOG" >&2; die "VALIDATE FAILED (log $LOG)"; fi
echo "validate: pass (log $LOG)"

git push -q --force-with-lease -u origin "task/$T" >>"$LOG" 2>&1 || die "push failed (log $LOG)"
N=$(gh pr list --head "task/$T" --state open --json number -q '.[0].number') || die "gh pr list failed (gh auth status; remote on GitHub?)"
if [ -z "$N" ]; then
  gh pr create --base "$base" --title "$(git log --format=%s "origin/$base..HEAD" | tail -1)" --body "$BODY" >>"$LOG" 2>&1 \
    || die "gh pr create failed (log $LOG)"
  N=$(gh pr list --head "task/$T" --state open --json number -q '.[0].number')
fi
[ -n "$N" ] || die "no open PR for task/$T"
gh pr view "$N" --json labels -q '.labels[].name' | grep -qx hold && die "PR #$N is labeled hold: left for the owner"

if [ "$ci" = github ]; then
  sleep 10  # let GitHub register the checks for the pushed sha
  if ! gh pr checks "$N" --watch --fail-fast >>"$LOG" 2>&1; then
    gh pr checks "$N" >&2 || true
    die "GITHUB CHECKS not green on PR #$N (failed, none reported, or never started: billing or runner). Not merged. Fix it, or switch to local CI (ci=local in .agents/install.conf)"
  fi
  echo "github checks: pass"
fi

rc=0; "$here/review.sh" check "$N" || rc=$?
[ "$rc" = 0 ] || { [ "$rc" = 3 ] && die "REVIEW WAITING: PR #$N is not merged until the owner approves; re-run merge_task.sh $T then (the task stays active)" 3
  die "review check failed (exit $rc)" "$rc"; }
sha=$(git rev-parse HEAD)
gh pr merge "$N" --squash --delete-branch --match-head-commit "$sha" >>"$LOG" 2>&1 || true  # local branch delete fails inside a worktree
[ "$(gh pr view "$N" --json state -q .state)" = MERGED ] || die "PR #$N not merged (log $LOG)"
cd "$MAIN"
if [ "$dir" = "$WT" ]; then "$here/worktree.sh" --remove "$T" >/dev/null || echo "merge_task $T: remove $WT by hand" >&2
else git switch -q "$base"; fi
git branch -D "task/$T" >/dev/null 2>&1 || true
if [ "$(git branch --show-current)" = "$base" ]; then git pull -q --ff-only || echo "merge_task $T: pull $base by hand" >&2
else echo "merge_task $T: main checkout is on $(git branch --show-current), not $base: pull by hand" >&2; fi
git fetch -q origin || true
echo "merged #$N -> $(git rev-parse --short "origin/$base") $(git log --format=%s -1 "origin/$base")"
