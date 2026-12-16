#!/usr/bin/env bash
# The install options of this project, from .agents/install.conf (key=value, written by AgentBase install.sh).
# Missing install.conf: the pre-install.conf files .agents/mode, .agents/ci, .agents/structure, then what an install
# without them meant (mode private, ci github, structure none, chat off, review none, attribution off, flow full). Old mode names map to the new ones
# (saas, base = private; common = shared). Scripts read options only through this helper.
#
# Usage: .agents/scripts/conf.sh get KEY    print one value (exit 1 for an unknown key)
#        .agents/scripts/conf.sh list       print every key=value
#        .agents/scripts/conf.sh has PART   exit 0 when the part is installed (no parts line = every part)
set -euo pipefail
dir="$(cd "$(dirname "$0")/.." && pwd)"
conf="$dir/install.conf"

legacy() {  # legacy KEY: the old state file's value, else its old meaning
  local f d
  case "$1" in
    mode) f=$dir/mode d=private ;; ci) f=$dir/ci d=github ;; structure) f=$dir/structure d=none ;;
    chat) echo off; return ;; review) echo none; return ;; attribution) echo off; return ;; flow) echo full; return ;; parts) echo all; return ;; *) return 1 ;;
  esac
  if [ -f "$f" ] && [ -n "$(tr -d '[:space:]' < "$f")" ]; then tr -d '[:space:]' < "$f"; echo; else echo "$d"; fi
}

renamed() {  # renamed KEY VALUE: the current name of a value an older install saved
  case "$1=$2" in mode=saas|mode=base) echo private ;; mode=common) echo shared ;; *) echo "$2" ;; esac
}

raw() {
  local v
  if [ -f "$conf" ] && v=$(grep -m1 "^$1=" "$conf"); then echo "${v#*=}"; return; fi
  legacy "$1" || { echo "conf.sh: unknown key '$1'" >&2; return 1; }
}

get() { local v; v=$(raw "$1") || return 1; renamed "$1" "$v"; }

has() { local p; p=$(raw parts) || return 0; [ "$p" = all ] && return 0; case " $p " in *" $1 "*) return 0 ;; esac; return 1; }

case "${1:-}" in
  has) [ -n "${2:-}" ] || { echo "usage: conf.sh has PART" >&2; exit 2; }; has "$2" ;;
  get) [ -n "${2:-}" ] || { echo "usage: conf.sh get KEY" >&2; exit 2; }; get "$2" ;;
  list)
    if [ -f "$conf" ]; then keys=$(grep -oE '^[a-z_]+=' "$conf" | tr -d =); else keys="mode ci structure chat review attribution flow"; fi
    for k in $keys; do echo "$k=$(get "$k")"; done ;;
  *) sed -n '7,9s/^# \{0,1\}//p' "$0" >&2; exit 2 ;;
esac
