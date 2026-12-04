#!/usr/bin/env bash
# Machine setup for remote chat with Claude Code: deps, channel plugins, tokens, claude-chat launcher (packages/remote-chat/claude-chat).
# Idempotent: re-run after a container rebuild or a config change. Tokens never touch this repo or the chat:
# they go to ~/.claude/channels/<name>/.env (mode 600) via hidden prompt.
#
# Usage: packages/remote-chat/setup.sh [--check] [--dry-run]
#   --check    report state only, change nothing (exit 1 if anything is missing)
#   --dry-run  print what would change
# Config: packages/remote-chat/config.sh, overridden by ~/.config/agentbase/machine.conf
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
mode=apply
case "${1:-}" in
  --check) mode=check ;;
  --dry-run) mode=dry ;;
  -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  "") ;;
  *) echo "unknown option $1 (see --help)" >&2; exit 2 ;;
esac
# shellcheck source=/dev/null
. "$here/config.sh"
user_conf=${AGENTBASE_MACHINE_CONF:-$HOME/.config/agentbase/machine.conf}
# shellcheck source=/dev/null
[ -f "$user_conf" ] && . "$user_conf"
chan_dir=${CLAUDE_CHANNELS_DIR:-$HOME/.claude/channels}

missing=0
ok()   { printf '  ok    %s\n' "$*"; }
todo() { printf '  todo  %s\n' "$*"; missing=1; }
act()  { # act <description> <command...>: run in apply mode, print otherwise
  local d=$1; shift
  case $mode in
    apply) printf '  do    %s\n' "$d"; "$@" || { printf '  fail  %s\n' "$d"; missing=1; } ;;
    dry)   printf '  would %s\n' "$d" ;;
    check) todo "$d" ;;
  esac
}
sudo_cmd() { if [ "$(id -u)" = 0 ]; then "$@"; elif sudo -n true 2>/dev/null; then sudo "$@"; else return 1; fi; }

# channel table -> plugin/token/deps per selected channel
declare -A PLUGIN TOKEN DEPS
while IFS=$'\t' read -r n p t d; do
  case "$n" in ''|'#'*) continue ;; esac
  PLUGIN[$n]=$p TOKEN[$n]=$t DEPS[$n]=$d
done < "$here/channels.tsv"

active=() deps=(tmux)
echo "channels: $CHANNELS"
for c in $CHANNELS; do
  [ -n "${PLUGIN[$c]+x}" ] || { echo "  error unknown channel '$c' (see channels.tsv)" >&2; exit 2; }
  if [ "${PLUGIN[$c]}" = - ]; then todo "$c: no plugin yet; skipped (build one, then fill its channels.tsv line)"; continue; fi
  active+=("$c"); [ "${DEPS[$c]}" = - ] || deps+=(${DEPS[$c]//,/ })
done

install_dep() {
  case $1 in
    bun)  if command -v npm >/dev/null; then npm install -g --silent bun >/dev/null
          else curl -fsSL https://bun.sh/install | bash && export PATH="$HOME/.bun/bin:$PATH"; fi ;;
    *)    if command -v apt-get >/dev/null; then sudo_cmd apt-get install -y -qq "$1" >/dev/null 2>&1 || { sudo_cmd apt-get update -qq && sudo_cmd apt-get install -y -qq "$1"; }
          elif command -v brew >/dev/null; then brew install "$1"
          else echo "  error install $1 by hand" >&2; return 1; fi ;;
  esac
}

echo "deps:"
command -v claude >/dev/null && ok "claude $(claude --version 2>/dev/null | cut -d' ' -f1)" || { todo "claude CLI not found: install Claude Code first"; }
for d in $(printf '%s\n' "${deps[@]}" | sort -u); do
  if command -v "$d" >/dev/null; then ok "$d"; else act "install $d" install_dep "$d"; fi
done

echo "plugins:"
installed=$(claude plugin list 2>/dev/null || true)
for c in "${active[@]}"; do
  p=${PLUGIN[$c]}
  if grep -qF "$p" <<<"$installed"; then ok "$p"; else act "install $p (user scope)" claude plugin install -s user "$p"; fi
done

save_token() { # save_token <channel> <var>: hidden prompt, never echoed or logged
  local f="$chan_dir/$1/.env" t
  # /dev/tty, not stdin: works under `curl | bash`, where stdin is the script
  { : < /dev/tty; } 2>/dev/null || { echo "  error no terminal for the $1 token prompt: re-run setup.sh in a terminal" >&2; return 1; }
  read -rsp "  $2 (hidden): " t < /dev/tty; echo
  [ -n "$t" ] || { echo "  error empty token" >&2; return 1; }
  mkdir -p "$(dirname "$f")" && umask 077 && printf '%s=%s\n' "$2" "$t" > "$f" && chmod 600 "$f"
}
echo "tokens:"
for c in "${active[@]}"; do
  v=${TOKEN[$c]} f="$chan_dir/$c/.env"
  if [ -f "$f" ] && grep -q "^$v=." "$f"; then ok "$c token in $f"; else act "ask for $c token ($v), save to $f" save_token "$c" "$v"; fi
done

echo "access:"
for c in "${active[@]}"; do
  a="$chan_dir/$c/access.json"
  if [ ! -f "$a" ]; then todo "$c: not paired. Start claude-chat --dm, DM the bot (direct message, not a server channel), run /$c:access pair <code>"; continue; fi
  read -r pol n < <(python3 -c 'import json,sys;d=json.load(open(sys.argv[1]));print(d.get("dmPolicy","pairing"),len(d.get("allowFrom",[])))' "$a" 2>/dev/null || echo "unknown 0")
  if [ "$pol" = allowlist ] && [ "$n" -gt 0 ]; then ok "$c: allowlist, $n sender(s)"
  else todo "$c: policy $pol, $n sender(s). Pair, then /$c:access policy allowlist"; fi
done

launcher="$BIN_DIR/claude-chat" share=${AGENTBASE_SHARE:-$HOME/.local/share/agentbase/machine}
install_launcher() { # launcher + the config/table it reads, so it works after the AgentBase clone is gone
  mkdir -p "$BIN_DIR" "$share"
  cp "$here/config.sh" "$here/channels.tsv" "$share/" && install -m 755 "$here/claude-chat" "$launcher"
}
echo "launcher:"
if [ ${#active[@]} -eq 0 ]; then todo "no channel with a plugin selected: no launcher"
elif cmp -s "$here/claude-chat" "$launcher" && cmp -s "$here/config.sh" "$share/config.sh" && cmp -s "$here/channels.tsv" "$share/channels.tsv"; then ok "$launcher"
else act "install $launcher (+ $share)" install_launcher; fi
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) todo "$BIN_DIR not in PATH: add 'export PATH=\"$BIN_DIR:\$PATH\"' to your shell rc" ;; esac

if [ "$mode" = check ]; then [ "$missing" = 0 ] && echo "machine: ok" || echo "machine: incomplete"; exit "$missing"; fi
if [ "$missing" = 0 ]; then echo "next: claude-chat --dm (general DM session) or claude-chat [project dir] (#<project> channel); after a container rebuild, re-run this script"
else echo "incomplete: fix the todo/fail lines above, then re-run"; fi
exit "$missing"
