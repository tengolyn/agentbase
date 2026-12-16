#!/usr/bin/env bash
# Checks the .agents/ layout: the generated Claude files are current (gen_claude_links.py --check), links resolve,
# every skill and role is listed in .agents/README.md, size and shape budgets hold, hooks are executable and wired,
# task folders and template exist, done tasks have no open box, the feedback log exists, no setup file is tracked by git,
# the CI mode matches .github/workflows, and the code follows the structure strategy (options from .agents/scripts/conf.sh).
# Exit 1 on any failure.
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 1
fail=0
err() { echo "check_layout: $*" >&2; fail=1; }
readme=.agents/README.md
[ -f "$readme" ] || { err "missing $readme"; exit 1; }

links_resolve() {  # every relative markdown link in $1 points at an existing file
  local f=$1 dir; dir=$(dirname "$f")
  grep -o '](\([^)#]*\))' "$f" | sed 's/^](//; s/)$//' | grep -v '^https\?:' | while read -r l; do
    [ -e "$dir/$l" ] || echo "$f: broken link $l"
  done
}

# generated Claude files (agents, skills, rules, nested CLAUDE.md) match .agents/
if command -v python3 >/dev/null; then
  out=$(python3 .agents/scripts/gen_claude_links.py --check 2>&1) || err "generated Claude files out of date: $(echo "$out" | tr '\n' ' ')"
else err "python3 not found: needed by gen_claude_links.py and the hooks"; fi
[ ! -d .agents/agents/lead ] || err ".agents/agents/lead: the role is now orchestrator; merge any project lines into .agents/agents/orchestrator/AGENT.md, then delete lead/"
for s in .agents/skills/*/SKILL.md; do
  n=$(basename "$(dirname "$s")")
  [ "$(head -1 "$s")" = "---" ] && grep -qx "name: $n" "$s" || err "$s: needs Agent Skills frontmatter (--- name: $n, description ---)"
  d=$(sed -n 's/^description: //p' "$s" | head -1); [ "${#d}" -le 1536 ] || err "$s: description over 1536 chars"
  [ "$(wc -l < "$s")" -lt 500 ] || err "$s: 500 lines or more (split it, or move examples to reference/)"
  grep -q "\`$n\`" "$readme" || err "skill $n: not listed in $readme"
done
for a in .agents/agents/*/AGENT.md; do
  [ -e "$a" ] || continue
  n=$(basename "$(dirname "$a")"); grep -q "\`$n\`" "$readme" || err "role $n: not listed in $readme"
  grep -q '^\*\*Role:\*\* .\+' "$a" || err "$a: no **Role:** line"
  [ "$(wc -l < "$a")" -le 30 ] || err "$a: over 30 lines (move procedures to a skill)"
done
# AGENTS.md shape and size: lean root, nested files hold rules only (AGENTS.md section 7)
if [ -f AGENTS.md ]; then
  [ "$(wc -l < AGENTS.md)" -le 90 ] || err "AGENTS.md: over 90 lines (procedures to skills, project detail to <project>/AGENTS.md)"
  want="0. Who's who|1. Product|2. Hard rules|3. Validate and setup|4. Costly steps|5. Git and PRs|6. Security|7. When to update this file|8. Links"
  have=$(sed -n 's/^## //p' AGENTS.md | paste -sd'|' -)
  [ "$have" = "$want" ] || err "AGENTS.md: sections must be exactly: $want (have: $have)"
fi
if [ -f CLAUDE.md ]; then
  [ "$(head -1 CLAUDE.md)" = "@AGENTS.md" ] || err "CLAUDE.md: first line must be @AGENTS.md"
  [ "$(wc -l < CLAUDE.md)" -le 10 ] || err "CLAUDE.md: over 10 lines (shared rules go in AGENTS.md)"
fi
while IFS= read -r n; do
  [ "$(wc -l < "$n")" -le 30 ] || err "$n: over 30 lines"
  prose=$(tail -n +2 "$n" | grep -cvE '^( *- .*|)$' || true)
  { [ "$prose" -le 1 ] && ! grep -qE '^(\||```)' "$n"; } || err "$n: only a title, one intro line and - bullets (no tables, code blocks or paragraphs)"
done < <(find . -mindepth 2 -name AGENTS.md -not -path './.git/*' -not -path '*/node_modules/*' -not -path './.agents/*' 2>/dev/null)
# hooks: executable, and wired in .claude/settings.json when it exists
for h in .agents/hooks/* .agents/githooks/* .agents/agentbase; do [ -e "$h" ] && { [ -x "$h" ] || err "$h: not executable (chmod +x; git update-index --chmod=+x)"; }; done
if [ -f .claude/settings.json ]; then
  grep -q 'protect_paths.py' .claude/settings.json || err ".claude/settings.json: PreToolUse hook protect_paths.py not wired"
  grep -q 'session_context.sh' .claude/settings.json || err ".claude/settings.json: SessionStart hook session_context.sh not wired"
  grep -q 'guard_review.py' .claude/settings.json || err ".claude/settings.json: PreToolUse hook guard_review.py not wired"
fi
[ -f .agents/protected ] || err "missing .agents/protected (protected paths, one glob per line)"
for f in .claude/skills/*/SKILL.md .claude/agents/*.md .agents/README.md AGENTS.md CLAUDE.md; do
  [ -e "$f" ] || continue
  out=$(links_resolve "$f"); [ -z "$out" ] || err "$out"
done
for st in planned active done dropped; do [ -d ".agents/state/tasks/$st" ] || err "missing .agents/state/tasks/$st"; done
# checklist ids unique, every task's checklist: id exists (checklist_status.py)
if [ -f .agents/product-checklist.md ] && command -v python3 >/dev/null; then
  out=$(python3 .agents/scripts/checklist_status.py --check 2>&1) || err "product checklist: $(echo "$out" | tr '\n' ';')"
fi
t=.agents/templates/task.md
for k in id title status priority owner branch depends; do grep -q "^$k:" "$t" 2>/dev/null || err "$t: missing $k"; done
for sec in "Done when" Plan Gates; do grep -q "^## $sec" "$t" 2>/dev/null || err "$t: missing ## $sec (checkbox list)"; done
# a done task has every box ticked (work_task step 8); n/a boxes are ticked with a reason
for f in .agents/state/tasks/done/T-*.md; do
  [ -e "$f" ] || continue
  open=$(grep -c '^[[:space:]]*- \[ \]' "$f" || true); [ "$open" = 0 ] || err "$f: done with $open open box(es): tick them (n/a: <why>) or move it back to active/"
done
! .agents/scripts/conf.sh has self-improve || [ -f .agents/state/feedback.md ] || err "missing .agents/state/feedback.md (owner feedback log, skill capture_feedback)"

# in a project (this dir is the repo root): options from .agents/install.conf via conf.sh. private: setup local only, git
# tracks none of it. shared: setup committed, so it must not be ignored. Both: .env ignored.
if top=$(git rev-parse --show-toplevel 2>/dev/null) && [ "$top" = "$(pwd -P)" ]; then
  conf=.agents/scripts/conf.sh
  mode=$($conf get mode)
  case "$mode" in
    private)
      tracked=$(git ls-files -- AGENTS.md CLAUDE.md .agents .claude | head -5 | tr '\n' ' ')
      [ -z "$tracked" ] || err "private mode: setup files tracked by git (git rm -r --cached them): $tracked"
      { git check-ignore -q --no-index AGENTS.md && git check-ignore -q --no-index .agents; } \
        || err "private mode: setup not ignored: run install.sh --mode private or add the template exclude lines to .git/info/exclude" ;;
    shared)
      ! git check-ignore -q --no-index AGENTS.md && ! git check-ignore -q --no-index .agents \
        || err "shared mode: setup is ignored, so it can't be committed: remove the setup lines from .git/info/exclude"
      ttracked=$(git ls-files -- .agents/state | head -5 | tr '\n' ' ')
      [ -z "$ttracked" ] || err ".agents/state is local in every mode (worktree.sh links it), but tracked: $ttracked(copy .agents/state aside, git rm -r --cached .agents/state, commit, then copy it back: pulling that commit deletes the files in every checkout, this one too)"
      git check-ignore -q --no-index .agents/state \
        || err ".agents/state not ignored: re-run install.sh (adds the template [all] exclude lines)" ;;
    *) err ".agents/install.conf: unknown mode '$mode' (private or shared)" ;;
  esac
  git check-ignore -q --no-index .env || err ".env not ignored: add the template [all] exclude lines to .git/info/exclude"
  # generated files: a `merge=ours` line in .gitattributes needs the driver, else git falls back to a text merge
  if grep -qE '(^|[[:space:]])merge=ours([[:space:]]|$)' .gitattributes 2>/dev/null && [ -z "$(git config merge.ours.driver)" ]; then
    err ".gitattributes names merge=ours but the driver is not set: run .agents/scripts/setup_git.sh"
  fi
  # CI mode: local = no GitHub Actions; github = a filled workflow
  ci=$($conf get ci)
  wfs=$(ls .github/workflows/*.yml .github/workflows/*.yaml 2>/dev/null | tr '\n' ' ')
  case "$ci" in
    local) [ -z "$wfs" ] || err "ci local: GitHub workflows present ($wfs): they run on GitHub's plan; remove them or set ci=github in .agents/install.conf" ;;
    github)
      if [ -z "$wfs" ]; then err "ci github: no .github/workflows: re-run install.sh --ci github, or set ci=local in .agents/install.conf"
      else ph=$(grep -l '<AGENTS.md Validate line>' $wfs 2>/dev/null | tr '\n' ' '); [ -z "$ph" ] || err "ci github: fill the Validate run line in $ph"; fi ;;
    *) err ".agents/install.conf: unknown ci '$ci' (local or github)" ;;
  esac
  # owner review before a merge: signed needs a key to check against
  r=$($conf get review)
  case "$r" in
    none|human) ;;
    signed) grep -qE '^[^#[:space:]]+[[:space:]]+(ssh-|ecdsa-|sk-)' .agents/approvers 2>/dev/null \
      || err "review signed: no key in .agents/approvers: the owner runs .agents/scripts/review.sh init" ;;
    *) err ".agents/install.conf: unknown review '$r' (human, signed or none)" ;;
  esac
  a=$($conf get attribution)
  case "$a" in on|off) ;; *) err ".agents/install.conf: unknown attribution '$a' (off or on)" ;; esac
  f=$($conf get flow)
  case "$f" in
    full) ;;
    prototype) [ -f .agents/prototype.md ] || err "flow prototype: missing .agents/prototype.md: re-run install.sh --flow prototype" ;;
    *) err ".agents/install.conf: unknown flow '$f' (full or prototype)" ;;
  esac
  # structure strategy (optional): doc required; its check runs when shipped
  s=$($conf get structure)
  if [ "$s" != none ]; then
    [ -f .agents/structure.md ] || err "structure $s: missing .agents/structure.md"
    if [ -f .agents/scripts/structure_check.sh ]; then
      bash .agents/scripts/structure_check.sh || err "structure $s: violations above (rules in .agents/structure.md)"
    fi
  fi
fi

[ "$fail" = 0 ] && echo "check_layout: ok"
exit "$fail"
