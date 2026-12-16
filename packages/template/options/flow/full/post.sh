#!/usr/bin/env bash
# full: coming from prototype (its log still in place), print the Graduate steps of .agents/prototype.md.
log="$AB_TARGET/.agents/state/proto.md"
[ -f "$log" ] || exit 0
echo "flow full: graduating from prototype (.agents/state/proto.md is still there):"
echo "  1. turn each Gaps and stubs line of .agents/state/proto.md into a task (add_task)"
echo "  2. fill the AGENTS.md Validate line, starting from the Quick check; fill the remaining <…> in AGENTS.md"
echo "  3. direct pushes to the default branch are blocked again: changes go through merge_task.sh"
echo "  4. then archive the log: mv .agents/state/proto.md .agents/state/proto-done.md"
[ "$AB_PARTS" = "$(cd "$AB_ROOT/packages/template/parts" && ls | tr '\n' ' ' | sed 's/ $//')" ] \
  || echo "  5. parts are still the prototype's ($AB_PARTS): add the rest with --update --preset solo, or --add PART"
exit 0
