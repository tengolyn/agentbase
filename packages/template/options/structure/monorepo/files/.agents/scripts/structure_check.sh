#!/usr/bin/env bash
# Structure check for the monorepo strategy (rules in .agents/structure.md). Run by check_layout.sh.
# Checks files git sees (tracked + untracked, not ignored). Exit 1 on any violation.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1
fail=0
err() { echo "structure(monorepo): $*" >&2; fail=1; }

allow_top="scripts tools docs"  # top-level dirs besides apps/ and packages/ that may hold source (list them in structure.md)
src_re='\.(ts|tsx|mts|cts|js|jsx|mjs|cjs|vue|svelte|py|go|rs|java|kt|rb|php|swift|c|cc|cpp|h|cs)$'

# 1. source lives under apps/, packages/ or an allowed top dir; root files (config) and dot dirs are fine
while IFS= read -r f; do
  case "$f" in */*) ;; *) continue ;; esac
  top=${f%%/*}
  case "$top" in .*) continue ;; esac
  case " apps packages $allow_top " in *" $top "*) continue ;; esac
  err "$f: source outside apps/ and packages/"
done < <(git ls-files --cached --others --exclude-standard | grep -E "$src_re")

# 2. imports: quoted specs (JS/TS-style) and Python absolute apps.* imports, under apps/ and packages/
imp="(import|from|require\\(|export)[^'\"]*['\"][^'\"]+['\"]"
py="^[[:space:]]*(from|import)[[:space:]]+apps\\.[A-Za-z0-9_]+"
out=$(git grep --untracked -nIoE -e "$imp" -e "$py" -- 'apps/*' 'packages/*' 2>/dev/null | awk '
  function norm(p,   n, a, o, i, k, s) {  # resolve . and ..; "../" = escapes the repo root
    n = split(p, a, "/"); k = 0
    for (i = 1; i <= n; i++) {
      if (a[i] == "" || a[i] == ".") continue
      if (a[i] == "..") { if (k == 0) return "../"; k--; continue }
      o[++k] = a[i]
    }
    s = ""; for (i = 1; i <= k; i++) s = s (i > 1 ? "/" : "") o[i]
    return s
  }
  function feat(t, own,   n, a, i) {  # 1 if t reaches into another feature past its index
    n = split(t, a, "/")
    for (i = 1; i < n - 1; i++)
      if (a[i] == "features" && a[i+1] != own && a[i+2] !~ /^index(\.|$)/) return 1
    return 0
  }
  {
    f = $0; sub(/:.*/, "", f); r = substr($0, length(f) + 2); ln = r; sub(/:.*/, "", ln); m = substr(r, length(ln) + 2)
    if (f !~ /\.(ts|tsx|mts|cts|js|jsx|mjs|cjs|vue|svelte|py)$/) next
    split(f, u, "/"); kind = u[1]; unit = u[1] "/" u[2]
    own = (kind == "apps" && u[3] == "src" && u[4] == "features") ? u[5] : ""
    at = f ":" ln ": "
    if (m !~ /["\047]/) {  # python: from apps.x
      sub(/^[[:space:]]*(from|import)[[:space:]]+apps\./, "", m)
      if (kind == "packages") print at "package imports app " m
      else if (m != u[2]) print at "app imports app " m
      next
    }
    match(m, /["\047][^"\047]+["\047]$/); s = substr(m, RSTART + 1, RLENGTH - 2)
    if (s ~ /^\.\.?\//) {
      d = f; sub(/\/[^\/]*$/, "", d); t = norm(d "/" s)
      if (index(t "/", unit "/") != 1) { print at "relative import leaves " unit ": " s; next }
      if (kind == "apps" && index(t, unit "/src/features/") == 1 && feat(t, own)) print at "deep import into another feature: " s
      next
    }
    n = split(s, a, "/")
    for (i = 1; i < n; i++) if (a[i] == "apps") {
      if (kind == "packages") print at "package imports app: " s
      else if (a[i+1] != u[2]) print at "app imports app: " s
      next
    }
    if (kind == "apps" && feat(s, own)) print at "deep import into another feature: " s
  }')
[ -z "$out" ] || while IFS= read -r l; do err "$l"; done <<<"$out"

exit "$fail"
