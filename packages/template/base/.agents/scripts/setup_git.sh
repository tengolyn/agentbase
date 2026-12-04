#!/usr/bin/env bash
# One-time git setup per clone (worktrees share it): the `ours` merge driver that .gitattributes can name for
# generated files (`<path> merge=ours`). On a conflict git keeps the checked-out side; then regenerate the file
# (work_task, Generated files). Why: a hand merge of generated text is error-prone.
# Usage: .agents/scripts/setup_git.sh
set -euo pipefail
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
git config merge.ours.name "keep the checked-out side of a generated file"
git config merge.ours.driver true
echo "merge driver ours: set"
