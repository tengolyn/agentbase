#!/usr/bin/env bash
# private: setup already tracked by git is not ignored by .git/info/exclude; say how to untrack it.
tracked=$(git -C "$AB_TARGET" ls-files -- AGENTS.md CLAUDE.md .agents .claude | head -5 | tr '\n' ' ')
[ -z "$tracked" ] || echo "warning: already tracked, so not ignored: $tracked(git rm -r --cached <path>, then commit)"
exit 0
