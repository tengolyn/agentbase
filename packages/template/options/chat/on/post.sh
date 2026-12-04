#!/usr/bin/env bash
# Machine chat setup (per machine, not per project). Incomplete setup (e.g. not paired yet) is expected on a new
# machine: report it, never fail the template install.
echo; echo "chat setup (packages/remote-chat/setup.sh):"
if [ "$AB_DRY" = 1 ]; then "$AB_ROOT/packages/remote-chat/setup.sh" --dry-run || true
else "$AB_ROOT/packages/remote-chat/setup.sh" || echo "chat setup incomplete: finish the todo lines, then re-run packages/remote-chat/setup.sh from an AgentBase clone"; fi
exit 0
