#!/usr/bin/env bash
# Fill the default branch into the shipped workflow (only while the placeholder is still there).
wf="$AB_TARGET/.github/workflows/validate.yml"
[ -f "$wf" ] && grep -q '__DEFAULT_BRANCH__' "$wf" || exit 0
dflt=$(git -C "$AB_TARGET" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##') || true
dflt=${dflt:-$(git -C "$AB_TARGET" symbolic-ref -q --short HEAD 2>/dev/null || true)}; dflt=${dflt:-main}
if [ "$AB_DRY" != 1 ]; then sed -i.bak "s/__DEFAULT_BRANCH__/$dflt/" "$wf" && rm -f "$wf.bak"; fi
echo "ci github: workflow default branch = $dflt"
