#!/usr/bin/env bash
# The owner review gate before a merge (install option review, read with .agents/scripts/conf.sh get review).
# human: the PR has the `approved` label, or a non-bot account approved it on GitHub (and none asks for changes).
# signed: a PR comment holds the owner's SSH signature over the PR's diff (git patch-id), checked against
# .agents/approvers (allowed_signers lines; a protected path). A clean rebase keeps it valid; a code change voids it.
# none: no review. Agents never approve: the guard_review hook refuses approve, init and the label to Claude Code.
#
# Usage: .agents/scripts/review.sh check PR              exit 0 = approved (or review none), 3 = waiting for the owner
#        .agents/scripts/review.sh approve PR [--key F]   owner, own terminal: show the diff, sign it, post the approval
#        .agents/scripts/review.sh init [PUBKEY]          owner: add a public key (default ~/.ssh/id_ed25519.pub)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
approvers=$root/.agents/approvers
NS=agentbase-approve
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
die() { echo "review: $1" >&2; exit "${2:-1}"; }
usage() { sed -n '8,10s/^# \{0,1\}//p' "$0" >&2; exit 2; }

pr_diff() {  # pr_diff PR: sets base, head, patch (patch-id of the PR's diff against its base) and msg (what is signed)
  local repo
  read -r base head < <(gh pr view "$1" --json baseRefName,headRefOid -q '"\(.baseRefName) \(.headRefOid)"') \
    || die "gh pr view $1 failed (gh auth status?)" 2
  repo=$(gh repo view --json nameWithOwner -q .nameWithOwner) || die "gh repo view failed" 2
  git -C "$root" fetch -q origin "$base" "pull/$1/head" || die "git fetch of PR #$1 failed" 2
  patch=$(git -C "$root" diff "origin/$base...$head" | git patch-id --stable | cut -d' ' -f1)
  [ -n "$patch" ] || die "PR #$1 has no diff against $base" 2
  msg="$NS repo=$repo pr=$1 patch=$patch"
}

has_keys() { grep -qE '^[^#[:space:]]+[[:space:]]+(ssh-|ecdsa-|sk-)' "$approvers" 2>/dev/null; }

check() {
  local n=$1 mode v principal s
  mode=$("$here/conf.sh" get review)
  case "$mode" in
    none) echo "review: none (install option)"; return 0 ;;
    human)
      if gh pr view "$n" --json labels -q '.labels[].name' | grep -qx approved; then echo "review: approved (label)"; return 0; fi
      v=$(gh pr view "$n" --json reviews -q '[.reviews[] | select((.author.login | test("\\[bot\\]$")) | not)
        | select(.state == "APPROVED" or .state == "CHANGES_REQUESTED")] | group_by(.author.login) | map(last.state)
        | if length > 0 and all(. == "APPROVED") then "yes" else "no" end')
      if [ "$v" = yes ]; then echo "review: approved (GitHub review)"; return 0; fi
      echo "review: PR #$n waits for the owner: add the label approved, or approve from another GitHub account" >&2
      return 3 ;;
    signed)
      has_keys || die "review signed: no key in .agents/approvers (the owner runs .agents/scripts/review.sh init)" 2
      pr_diff "$n"
      printf '%s\n' "$msg" > "$tmp/msg"
      # every signature block right after a line equal to msg, one file each
      gh pr view "$n" --json comments -q '.comments[].body' | tr -d '\r' | awk -v m="$msg" -v d="$tmp" '
        $0 == m { want = 1; next }
        want && /^-----BEGIN SSH SIGNATURE-----$/ { k++; f = d "/sig" k; on = 1 }
        on { print > f }
        on && /^-----END SSH SIGNATURE-----$/ { on = 0; want = 0; close(f) }'
      for s in "$tmp"/sig*; do
        [ -f "$s" ] || continue
        principal=$(ssh-keygen -Y find-principals -s "$s" -f "$approvers" 2>/dev/null | head -1) || continue
        if ssh-keygen -Y verify -f "$approvers" -I "$principal" -n "$NS" -s "$s" < "$tmp/msg" >/dev/null 2>&1; then
          echo "review: approved (signed by $principal, patch ${patch:0:12})"; return 0
        fi
      done
      echo "review: PR #$n waits for the owner's signed approval of patch ${patch:0:12}: in your own terminal run .agents/scripts/review.sh approve $n" >&2
      return 3 ;;
    *) die ".agents/install.conf: unknown review '$mode' (human, signed or none)" 2 ;;
  esac
}

approve() {
  local n=$1 key=${2:-} a
  [ -t 0 ] && [ -r /dev/tty ] || die "approve runs only in the owner's own terminal" 2
  export GIT_PAGER=cat GH_PAGER=cat  # a pager would take the answer meant for the prompt
  if [ -z "$key" ]; then key=$(git -C "$root" config user.signingkey || true); [ -f "$key" ] || key=$HOME/.ssh/id_ed25519; fi
  [ -f "$key" ] || die "no key $key: pass --key FILE" 2
  pr_diff "$n"
  gh pr view "$n" --json title,url -q '"#'"$n"' \(.title)\n\(.url)"'
  git -C "$root" diff --stat "origin/$base...$head"
  read -r -p "approve PR #$n exactly as shown (patch ${patch:0:12})? [y/N] " a < /dev/tty
  [ "$a" = y ] || die "not approved"
  printf '%s\n' "$msg" > "$tmp/msg"
  ssh-keygen -q -Y sign -f "$key" -n "$NS" "$tmp/msg" < /dev/tty || die "signing failed"
  if has_keys && ! ssh-keygen -Y find-principals -s "$tmp/msg.sig" -f "$approvers" >/dev/null 2>&1; then
    die "$key is not in .agents/approvers: add it with review.sh init, or pass --key"
  fi
  gh pr comment "$n" --body "$(printf 'Owner approval (signed, .agents/scripts/review.sh)\n\n```\n%s\n%s\n```\n' "$msg" "$(cat "$tmp/msg.sig")")" \
    >/dev/null || die "gh pr comment failed"
  echo "approved PR #$n (patch ${patch:0:12}); merge_task.sh merges it on its next run"
}

init() {
  local pub=${1:-$HOME/.ssh/id_ed25519.pub} who line
  [ -f "$pub" ] || die "no public key $pub: pass its path" 2
  who=$(git -C "$root" config user.email || echo owner)
  line="$who $(awk '{print $1, $2; exit}' "$pub")"
  [ -f "$approvers" ] || printf '# Owner keys for signed review (ssh allowed_signers: principal keytype key). Protected path.\n' > "$approvers"
  if grep -qxF "$line" "$approvers"; then echo "already in .agents/approvers: $who"; else echo "$line" >> "$approvers"; echo "added $who to .agents/approvers"; fi
}

case "${1:-}" in
  check) [[ ${2:-} =~ ^[0-9]+$ ]] || usage; check "$2" ;;
  approve) [[ ${2:-} =~ ^[0-9]+$ ]] || usage; k=""; [ "${3:-}" = --key ] && k=${4:-}; approve "$2" "$k" ;;
  init) init "${2:-}" ;;
  *) usage ;;
esac
