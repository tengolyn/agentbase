#!/usr/bin/env bash
# AgentBase setup wizard: asks for a preset, option values and (Advanced) parts, then prints the matching install.sh
# arguments, one per line, on stdout. All questions and answers go through the terminal (AB_TTY, default /dev/tty), so
# it works under `curl | bash`. Every screen is built from packages/template/ data (presets/, parts/, options/): no
# per-option or per-part code. install.sh runs it; it never writes to the project itself.
#
# Usage: wizard.sh ROOT TARGET        ROOT = AgentBase checkout, TARGET = project; exit 1 = quit, nothing chosen
#        wizard.sh --finish TARGET    after an install: offer the next steps (git hooks, layout check)
#        wizard.sh --again            after a dry run: ask whether to install for real (exit 0 = yes)
# Env:   AB_TTY (input) and AB_TTY_OUT (output), default /dev/tty; AGENTBASE_PLAIN=1 numbered menus instead of arrow keys
set -uo pipefail

exec 3<"${AB_TTY:-/dev/tty}" 4>"${AB_TTY_OUT:-/dev/tty}" || { echo "wizard: no terminal" >&2; exit 1; }
plain=${AGENTBASE_PLAIN:-0}
case "${TERM:-dumb}" in dumb|'') plain=1 ;; esac
if [ "$plain" = 1 ]; then B= D= C= Y= R=; else B=$'\033[1m' D=$'\033[2m' C=$'\033[36m' Y=$'\033[33m' R=$'\033[0m'; fi
out() { printf '%s\n' "$*" >&4; }
cls() { [ "$plain" = 1 ] && { out; return; }; printf '\033[H\033[2J' >&4; }
[ "$plain" = 1 ] || { printf '\033[?25l' >&4; trap 'printf "\033[?25h" >&4' EXIT; }
key() {  # one key press: up down left right enter space esc, or the character
  local k k2
  IFS= read -rsn1 k <&3 || { echo q; return; }
  case "$k" in
    $'\033') IFS= read -rsn2 -t 1 k2 <&3 || true
      case "$k2" in '[A') echo up ;; '[B') echo down ;; '[C') echo right ;; '[D') echo left ;; *) echo esc ;; esac ;;
    '') echo enter ;; ' ') echo space ;; *) echo "$k" ;;
  esac
}
line() { local l; IFS= read -r l <&3 || l=q; printf '%s' "$l"; }  # plain mode: one typed line
yesno() {  # yesno "QUESTION" DEFAULT(y|n): exit 0 = yes
  local a; printf '%s [%s] ' "$1" "$([ "$2" = y ] && echo Y/n || echo y/N)" >&4; a=$(line)
  case "${a:-$2}" in y|Y|yes) return 0 ;; *) return 1 ;; esac
}

# ---- after an install or a dry run ------------------------------------------------------------------------------
if [ "${1:-}" = --again ]; then [ "$plain" = 1 ] || printf '\033[?25h' >&4; yesno "Install now with these choices?" y; exit; fi
if [ "${1:-}" = --finish ]; then
  tgt=$2; [ "$plain" = 1 ] || printf '\033[?25h' >&4
  out; out "${B}Next steps${R}"
  if [ "$(git -C "$tgt" config core.hooksPath 2>/dev/null)" = .agents/githooks ]; then out "  ✓ git hooks already set"
  elif yesno "  Set git hooks (git config core.hooksPath .agents/githooks)?" y; then
    git -C "$tgt" config core.hooksPath .agents/githooks && out "  ✓ git hooks set"; fi
  if yesno "  Run the layout check (.agents/scripts/check_layout.sh)?" y; then
    (cd "$tgt" && .agents/scripts/check_layout.sh) >&4 2>&4 || out "  ${Y}fix the lines above, then re-run it${R}"; fi
  out "  Later: fill every <…> in AGENTS.md and .agents/protected; write .agents/product-checklist.md"
  out "  Any time: .agents/agentbase status | doctor | add PART | remove PART | update"
  exit 0
fi

# ---- data ---------------------------------------------------------------------------------------------------------
root=$1 target=$2
t=$root/packages/template
put() { printf -v "$1_$2" '%s' "$3"; }
get() { local n="$1_${2//-/_}"; printf '%s' "${!n:-}"; }
keys=(); while IFS='=' read -r k v; do keys+=("$k"); put def "$k" "$v"; done < <(grep -E '^[a-z_]+=' "$t/options/defaults.conf")
values() { (cd "$t/options/$1" && ls -d */ 2>/dev/null | tr -d / | tr '\n' ' ' | sed 's/ $//'); }
about() { head -1 "$t/options/$1/$2/about" 2>/dev/null; }
all_parts=$( (cd "$t/parts" && ls -d */) | tr -d / | tr '\n' ' ' | sed 's/ $//')
presets=$( (cd "$t/presets" && ls *.conf) | sed 's/\.conf$//' | tr '\n' ' ' | sed 's/ $//')
pconf() { grep -m1 "^$2=" "$t/presets/$1.conf" 2>/dev/null | cut -d= -f2-; }
inlist() { case " $2 " in *" $1 "*) return 0 ;; esac; return 1; }
needs() { cat "$t/parts/$1/needs" 2>/dev/null | tr '\n' ' '; }
order() { local p; for p in $all_parts; do if inlist "$p" "$1"; then printf '%s ' "$p"; fi; done | sed 's/ $//'; }
conf=$target/.agents/install.conf installed=0
if [ -f "$conf" ]; then installed=1; while IFS='=' read -r k v; do put saved "$k" "$v"; done < <(grep -E '^[a-z_]+=' "$conf"); fi
saved_parts=$(get saved parts); { [ -z "$saved_parts" ] || [ "$saved_parts" = all ]; } && saved_parts=$all_parts
ver=$(git -C "$root" describe --tags --always 2>/dev/null || echo dev)
where="$target$(b=$(git -C "$target" symbolic-ref -q --short HEAD 2>/dev/null) && echo " (git: $b)")"

# ---- menus ----------------------------------------------------------------------------------------------------------
header() { cls; out "${B}AgentBase ${ver}${R} ${D}· ${where}${R}"; out; out "${B}$1${R}"; }
pick=0
radio() {  # radio TITLE DEFAULT "label|description"...: pick = chosen index; exit 1 = back, 2 = quit
  local title=$1 i n k a; pick=$2; shift 2; n=$#
  local items=("$@")
  while :; do
    header "$title"
    for i in "${!items[@]}"; do
      a=${items[$i]}
      if [ "$plain" = 1 ]; then out "  $((i + 1))) $(printf '%-12s' "${a%%|*}") ${a#*|}"
      elif [ "$i" = "$pick" ]; then out "  ${C}❯ $(printf '%-12s' "${a%%|*}")${R} ${a#*|}"
      else out "    $(printf '%-12s' "${a%%|*}") ${D}${a#*|}${R}"; fi
    done
    if [ "$plain" = 1 ]; then
      printf '%s' "choose 1-$n [$((pick + 1))], b back, q quit: " >&4; k=$(line)
      case "$k" in '') return 0 ;; b) return 1 ;; q) return 2 ;; *[!0-9]*) ;; *) [ "$k" -ge 1 ] && [ "$k" -le "$n" ] && { pick=$((k - 1)); return 0; } ;; esac
      continue
    fi
    out; out "${D}↑↓ move · enter choose · b back · q quit${R}"
    case "$(key)" in
      up) [ "$pick" -gt 0 ] && pick=$((pick - 1)) ;; down) [ "$pick" -lt $((n - 1)) ] && pick=$((pick + 1)) ;;
      enter) return 0 ;; b) return 1 ;; q) return 2 ;;
    esac
  done
}

# ---- state and screens ----------------------------------------------------------------------------------------------
action=new kind=simple preset= sel=$saved_parts
for k in "${keys[@]}"; do v=$(get saved "$k"); put cur "$k" "${v:-$(get def "$k")}"; done
apply_preset() {  # preset values over the current ones, and its parts
  local k v; sel=$saved_parts
  [ -n "$preset" ] || return 0
  sel=$(order "$(pconf "$preset" parts)")
  for k in "${keys[@]}"; do v=$(pconf "$preset" "$k"); [ -z "$v" ] || put cur "$k" "$v"; done
}

s_installed() {
  radio "AgentBase is installed here (parts: $(echo "$saved_parts" | wc -w | tr -d ' '), template $(get saved template))" 0 \
    "Update|bring the files up to date, same choices" "Change|add or remove parts, change options" || return
  [ "$pick" = 0 ] && action=update || action=change
}
s_kind() {
  radio "Setup type" "$([ "$kind" = advanced ] && echo 1 || echo 0)" "Simple|pick a preset" "Advanced|pick a preset, then choose each part" || return
  [ "$pick" = 0 ] && kind=simple || kind=advanced
}
s_preset() {
  local items=() i=0 def=0 p
  [ "$installed" = 1 ] && { items+=("Current|keep the installed parts and options"); i=1; }
  for p in $presets; do
    items+=("$(echo "${p:0:1}" | tr a-z A-Z)${p:1}|$(pconf "$p" about)")
    { [ "$p" = "${preset:-solo}" ] && [ "$installed" = 0 ]; } && def=$i
    i=$((i + 1))
  done
  [ -n "$preset" ] && [ "$installed" = 1 ] && { i=1; for p in $presets; do [ "$p" = "$preset" ] && def=$i; i=$((i + 1)); done; }
  radio "Preset" "$def" "${items[@]}" || return
  if [ "$installed" = 1 ] && [ "$pick" = 0 ]; then preset=
    for k in "${keys[@]}"; do v=$(get saved "$k"); put cur "$k" "${v:-$(get def "$k")}"; done
  else set -- $presets; i=$((pick - installed + 1)); preset=${!i}; fi
  apply_preset
}
s_options() {
  local row=0 n=${#keys[@]} k v vs i j
  while :; do
    header "Options"
    for i in "${!keys[@]}"; do
      k=${keys[$i]} v=$(get cur "${keys[$i]}")
      if [ "$plain" = 1 ]; then out "  $((i + 1))) $(printf '%-12s %-10s' "$k" "$v") $(about "$k" "$v")"
      elif [ "$i" = "$row" ]; then out "  ${C}❯ $(printf '%-12s' "$k") ‹ $(printf '%-9s' "$v") ›${R} $(about "$k" "$v")"
      else out "    $(printf '%-12s' "$k")   $(printf '%-9s' "$v")   ${D}$(about "$k" "$v")${R}"; fi
    done
    if [ "$plain" = 1 ]; then
      printf '%s' "number to change, enter keeps all, b back, q quit: " >&4; i=$(line)
      case "$i" in '') return 0 ;; b) return 1 ;; q) return 2 ;; *[!0-9]*) continue ;; esac
      [ "$i" -ge 1 ] && [ "$i" -le "$n" ] || continue
      k=${keys[$((i - 1))]}; printf '%s' "$k ($(values "$k" | sed 's/ /, /g')) [$(get cur "$k")]: " >&4; v=$(line)
      [ -n "$v" ] && inlist "$v" "$(values "$k")" && put cur "$k" "$v"
      continue
    fi
    out; out "${D}↑↓ move · ←→ change · enter next · b back · q quit${R}"
    k=${keys[$row]} v=$(get cur "$k"); vs=($(values "$k")); j=0
    for i in "${!vs[@]}"; do [ "${vs[$i]}" = "$v" ] && j=$i; done
    case "$(key)" in
      up) [ "$row" -gt 0 ] && row=$((row - 1)) ;; down) [ "$row" -lt $((n - 1)) ] && row=$((row + 1)) ;;
      right) put cur "$k" "${vs[$(((j + 1) % ${#vs[@]}))]}" ;; left) put cur "$k" "${vs[$(((j - 1 + ${#vs[@]}) % ${#vs[@]}))]}" ;;
      enter) return 0 ;; b) return 1 ;; q) return 2 ;;
    esac
  done
}
s_parts() {
  local rows=() g p row=0 i n msg="" a q
  for g in roles workflow rules extras; do
    for p in $all_parts; do [ "$(head -1 "$t/parts/$p/group")" = "$g" ] && rows+=("$p"); done
  done
  n=${#rows[@]}
  toggle() {  # toggle PART: on adds what it needs; off is refused while a chosen part needs it
    local p=$1 q added=""
    if inlist "$p" "$sel"; then
      for q in $sel; do inlist "$p" "$(needs "$q")" && { msg="✗ $p is needed by $q: turn that off first"; return; }; done
      sel=$(order "$(for q in $sel; do [ "$q" = "$p" ] || printf '%s ' "$q"; done)"); msg=""
    else
      sel="$sel $p"; local todo=$p
      while [ -n "$todo" ]; do
        set -- $todo; q=$1; shift; todo=$*
        for a in $(needs "$q"); do inlist "$a" "$sel" || { sel="$sel $a"; added="$added $a"; todo="$todo $a"; }; done
      done
      sel=$(order "$sel"); msg=""; [ -z "$added" ] || msg="+ added$added (needed by $p)"
    fi
  }
  while :; do
    header "Parts"
    g=
    for i in "${!rows[@]}"; do
      p=${rows[$i]} a=$(head -1 "$t/parts/$p/group")
      [ "$a" = "$g" ] || { g=$a; out "  ${B}$(echo "${g:0:1}" | tr a-z A-Z)${g:1}${R}"; }
      q=$(inlist "$p" "$sel" && echo x || echo ' ')
      if [ "$plain" = 1 ]; then out "   $(printf '%2d' $((i + 1)))) [$q] $(printf '%-16s' "$p") $(head -1 "$t/parts/$p/about")"
      elif [ "$i" = "$row" ]; then out "  ${C}❯ [$q] $(printf '%-16s' "$p")${R} $(head -1 "$t/parts/$p/about")"
      else out "    [$q] $(printf '%-16s' "$p") ${D}$(head -1 "$t/parts/$p/about")${R}"; fi
    done
    [ -z "$msg" ] || { out; out "  ${Y}${msg}${R}"; }
    if [ "$plain" = 1 ]; then
      printf '%s' "numbers to toggle (e.g. 1 3), enter next, r reset to preset, b back, q quit: " >&4; a=$(line)
      case "$a" in '') return 0 ;; b) return 1 ;; q) return 2 ;; r) apply_preset; msg= ;; *)
        for i in $a; do case "$i" in *[!0-9]*) ;; *) [ "$i" -ge 1 ] && [ "$i" -le "$n" ] && toggle "${rows[$((i - 1))]}" ;; esac; done ;; esac
      continue
    fi
    out; out "${D}↑↓ move · space toggle · enter next · esc reset to preset · b back · q quit${R}"
    case "$(key)" in
      up) [ "$row" -gt 0 ] && row=$((row - 1)) ;; down) [ "$row" -lt $((n - 1)) ] && row=$((row + 1)) ;;
      space) toggle "${rows[$row]}" ;; esc) apply_preset; msg= ;;
      enter) return 0 ;; b) return 1 ;; q) return 2 ;;
    esac
  done
}
build() {  # args = the install.sh flags for the current choices, only those that differ from what it would pick anyway
  local k v want base p
  args=()
  [ "$action" = new ] || args+=(--update)
  [ -z "$preset" ] || args+=(--preset "$preset")
  for k in "${keys[@]}"; do
    v=$(get cur "$k"); want=""
    [ -n "$preset" ] && want=$(pconf "$preset" "$k"); [ -n "$want" ] || want=$(get saved "$k"); [ -n "$want" ] || want=$(get def "$k")
    [ "$v" = "$want" ] || args+=("--$k" "$v")
  done
  if [ -n "$preset" ]; then base=$(pconf "$preset" parts); else base=$saved_parts; fi
  a=""; r=""
  for p in $sel; do inlist "$p" "$base" || a="$a,$p"; done
  for p in $base; do inlist "$p" "$sel" || r="$r,$p"; done
  [ -z "$a" ] || args+=(--add "${a#,}")
  [ -z "$r" ] || args+=(--remove "${r#,}")
  return 0
}
s_summary() {  # pick 0 = install, 1 = dry run
  local diff="" p base k opts="" i items=("Install|write the files" "Dry run|show what would change, write nothing")
  build
  if [ -n "$preset" ]; then base=$(pconf "$preset" parts); else base=$saved_parts; fi
  for p in $sel; do inlist "$p" "$base" || diff="$diff +$p"; done
  for p in $base; do inlist "$p" "$sel" || diff="$diff −$p"; done
  for k in "${keys[@]}"; do opts="$opts · $k $(get cur "$k")"; done
  pick=0
  while :; do
    header "Summary"
    out "  preset   ${preset:-current setup}${diff:+  (${diff# })}"
    printf '  options  %s\n' "${opts# · }" | fold -s -w 110 >&4
    printf '  parts    %s\n' "${sel:-none}" | fold -s -w 110 >&4
    out; out "  command  ${C}install.sh ${args[*]}${R}"; out
    if [ "$plain" = 1 ]; then
      printf '%s' "1) Install  2) Dry run  b back  q quit [1]: " >&4
      case "$(line)" in ''|1) pick=0; return 0 ;; 2) pick=1; return 0 ;; b) return 1 ;; q) return 2 ;; esac
      continue
    fi
    for i in 0 1; do
      if [ "$i" = "$pick" ]; then out "  ${C}❯ ${items[$i]%%|*}${R}  ${D}${items[$i]#*|}${R}"; else out "    ${items[$i]%%|*}"; fi
    done
    out; out "${D}↑↓ move · enter choose · b back · q quit${R}"
    case "$(key)" in up) pick=0 ;; down) pick=1 ;; enter) return 0 ;; b) return 1 ;; q) return 2 ;; esac
  done
}

# ---- flow: a list of screens; back steps to the previous one ---------------------------------------------------------
steps=()
[ "$installed" = 1 ] && steps+=(s_installed)
steps+=(s_kind s_preset s_options s_parts s_summary)
i=0
while [ "$i" -lt ${#steps[@]} ]; do
  s=${steps[$i]}
  if [ "$s" = s_parts ] && [ "$kind" = simple ]; then i=$((i + 1)); continue; fi
  "$s"; rc=$?
  case "$rc" in
    0) if [ "$s" = s_installed ] && [ "$action" = update ]; then args=(--update); break; fi
       if [ "$s" = s_summary ]; then [ "$pick" = 1 ] && args+=(--dry-run); break; fi
       i=$((i + 1)) ;;
    1) while :; do i=$((i - 1)); [ "$i" -lt 0 ] && { i=0; break; }
         { [ "${steps[$i]}" = s_parts ] && [ "$kind" = simple ]; } || break; done ;;
    *) exit 1 ;;
  esac
done
[ "$plain" = 1 ] || printf '\033[?25h' >&4
printf '%s\n' ${args[@]+"${args[@]}"}
