#!/usr/bin/env bash
# The install options of this project, from .agents/install.conf (key=value, written by AgentBase install.sh).
# Missing install.conf: the pre-install.conf files .agents/mode, .agents/ci, .agents/structure, then what an install
# without them meant (mode saas, ci github, structure none, chat off). Scripts read options only through this helper.
#
# Usage: .agents/scripts/conf.sh get KEY    print one value (exit 1 for an unknown key)
#        .agents/scripts/conf.sh list       print every key=value
set -euo pipefail
dir="$(cd "$(dirname "$0")/.." && pwd)"
conf="$dir/install.conf"

legacy() {  # legacy KEY: the old state file's value, else its old meaning
  local f d
  case "$1" in
    mode) f=$dir/mode d=saas ;; ci) f=$dir/ci d=github ;; structure) f=$dir/structure d=none ;;
    chat) echo off; return ;; *) return 1 ;;
  esac
  if [ -f "$f" ] && [ -n "$(tr -d '[:space:]' < "$f")" ]; then tr -d '[:space:]' < "$f"; echo; else echo "$d"; fi
}

get() {
  local v
  if [ -f "$conf" ] && v=$(grep -m1 "^$1=" "$conf"); then echo "${v#*=}"; return; fi
  legacy "$1" || { echo "conf.sh: unknown key '$1'" >&2; return 1; }
}

case "${1:-}" in
  get) [ -n "${2:-}" ] || { echo "usage: conf.sh get KEY" >&2; exit 2; }; get "$2" ;;
  list)
    if [ -f "$conf" ]; then grep -E '^[a-z_]+=' "$conf"
    else for k in mode ci structure chat; do echo "$k=$(legacy "$k")"; done; fi ;;
  *) sed -n '6,7s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
