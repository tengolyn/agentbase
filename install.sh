#!/usr/bin/env bash
# Install the AgentBase setup (packages/template/base/ minus the optional parts left out, plus one value per option from
# packages/template/options/) into a project.
# Never overwrites an existing file: skipped files are listed for a manual merge (--update merges them).
# State: .agents/install.conf (key=value: every option, template = the AgentBase commit). Defaults:
# packages/template/options/defaults.conf. An option is a folder packages/template/options/<option>/<value>/ (about, files/, exclude,
# post.sh, next); this script has no per-option code. A part is packages/template/parts/<part>/ (about, group, paths =
# base files it owns, optional needs); a part left out skips its paths, and Markdown lines marked <!-- part:NAME -->
# (or blocks <!-- part:NAME --> ... <!-- /part -->) are dropped. A preset (packages/template/presets/<name>.conf) sets
# parts= and option values; flags still win.
#
# Usage: install.sh [--mode private|shared] [--ci local|github] [--structure none|NAME] [--chat on|off]
#                   [--review human|signed|none] [--attribution off|on] [--flow full|prototype]
#                   [--preset prototype|solo|team] [--add PART,..] [--remove PART,..]
#                   [--target DIR] [--update] [--dry-run] [--list] [--wizard|--yes] [--help]
#   no option flags in a terminal: the setup wizard (packages/cli/wizard.sh) asks, then runs with its flags; --yes
#                  skips it (every part, the saved or default values), --wizard forces it
#   --<option> V   a value folder of packages/template/options/<option>/ (--list shows them); omitted = the saved value from
#                  .agents/install.conf (or the old .agents/mode, ci, structure files), else the default
#   --preset P     start from a preset's parts and option values (omitted = the saved parts, else every part)
#   --add/--remove optional parts to add or leave out (comma list or repeated); parts a chosen part needs are added
#   --update       also bring existing setup files current: a file equal to any past template version is replaced;
#                  one the project changed gets a 3-way merge against its closest past version, written only when
#                  clean; conflicts are listed for a hand merge. Migrates the old state files into install.conf
#   --list         print every option and its values, then exit
#   old mode names saas (= private), common (= shared) and positional saas|common|base still work (deprecated)
#   --chat alone = --chat on
#   from a clone:  ./install.sh --mode private --target /path/to/project
#   remote:        curl -fsSL https://raw.githubusercontent.com/tengolyn/agentbase/main/install.sh | bash -s -- --mode private
#   pin a release: AGENTBASE_REF=v0.3.0 (a tag or branch the remote install clones; default = the default branch)
set -euo pipefail

repo_url=${AGENTBASE_REPO:-https://github.com/tengolyn/agentbase.git}  # override for testing
ref=${AGENTBASE_REF:-}  # tag or branch to install from (remote install only)
usage() { sed -n '2,30p' "${BASH_SOURCE[0]:-/dev/null}" 2>/dev/null | sed 's/^# \{0,1\}//'; }

target=. dry=0 update=0 list=0 preset= add_parts= rm_parts= wiz=auto flags=0
notes=() cli_keys=()
# bash 3 compatible (macOS /bin/bash): per-option values live in variables named <kind>_<option>
put() { printf -v "$1_$2" '%s' "$3"; }
get() { local n="$1_$2"; printf '%s' "${!n:-}"; }
# renamed values (0.2.0): old name -> new name; the old names still work, with a note
renamed() { case "$1=$2" in mode=saas|mode=base) echo private ;; mode=common) echo shared ;; *) echo "$2" ;; esac; }
while [ $# -gt 0 ]; do
  case "$1" in --target|--yes|--wizard) ;; *) flags=1 ;; esac
  case "$1" in
    --target) target="$2"; shift ;;
    --yes) wiz=0 ;;
    --wizard) wiz=1 ;;
    --dry-run) dry=1 ;;
    --update) update=1 ;;
    --list) list=1 ;;
    --preset|--add|--remove) [ $# -gt 1 ] && [[ $2 != -* ]] || { echo "$1 needs a value (see --list)" >&2; exit 2; }
      case "$1" in --preset) preset=$2 ;; --add) add_parts="$add_parts ${2//,/ }" ;; --remove) rm_parts="$rm_parts ${2//,/ }" ;; esac; shift ;;
    -h|--help) usage; exit 0 ;;
    --chat) if [ $# -gt 1 ] && [[ $2 != -* ]]; then put cli chat "$2"; shift; else put cli chat on; notes+=("--chat alone is deprecated: use --chat on"); fi; cli_keys+=(chat) ;;
    --*) k=${1#--}; [[ $k =~ ^[a-z_]+$ ]] || { echo "unknown option $1 (see --help)" >&2; exit 2; }
      [ $# -gt 1 ] && [[ $2 != -* ]] || { echo "$1 needs a value (see --list)" >&2; exit 2; }; put cli "$k" "$2"; cli_keys+=("$k"); shift ;;
    saas|common|base) [ -z "$(get cli mode)" ] || { echo "one mode only" >&2; exit 2; }
      v=$(renamed mode "$1"); put cli mode "$v"; cli_keys+=(mode); notes+=("positional mode '$1' is deprecated: use --mode $v") ;;
    *) echo "unknown argument $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done
for k in ${cli_keys[@]+"${cli_keys[@]}"}; do
  v=$(get cli "$k"); n=$(renamed "$k" "$v")
  if [ "$n" != "$v" ]; then put cli "$k" "$n"; notes+=("--$k $v is renamed: use --$k $n"); fi
done

# source: the clone this script sits in, else a fresh clone (piped from curl); --update reads past template versions
tmps=()
trap 'rm -rf ${tmps[@]+"${tmps[@]}"}' EXIT
here=$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2>/dev/null && pwd || true)
if [ -n "$here" ] && [ -d "$here/packages/template" ]; then
  root=$here
else
  root=$(mktemp -d); tmps+=("$root")
  if [ "$update" = 1 ]; then git clone -q ${ref:+--branch "$ref"} "$repo_url" "$root"; else git clone -q --depth 1 ${ref:+--branch "$ref"} "$repo_url" "$root"; fi
fi
opts_dir="$root/packages/template/options"
keys=()
while IFS='=' read -r k v; do keys+=("$k"); put def "$k" "$v"; done < <(grep -E '^[a-z_]+=' "$opts_dir/defaults.conf")
for d in "$opts_dir"/*/; do k=$(basename "$d"); [ -n "$(get def "$k")" ] || { echo "packages/template/options/$k has no default in defaults.conf" >&2; exit 2; }; done
values() { (cd "$opts_dir/$1" && ls -d */ 2>/dev/null | tr -d / | tr '\n' ' '); }
parts_dir="$root/packages/template/parts" presets_dir="$root/packages/template/presets"
all_parts=$( (cd "$parts_dir" 2>/dev/null && ls -d */ 2>/dev/null) | tr -d / | tr '\n' ' ' | sed 's/ $//')
presets=$( (cd "$presets_dir" 2>/dev/null && ls *.conf 2>/dev/null) | sed 's/\.conf$//' | tr '\n' ' ' | sed 's/ $//')
pconf() { grep -m1 "^$2=" "$presets_dir/$1.conf" 2>/dev/null | cut -d= -f2-; }  # pconf PRESET KEY
inlist() { case " $2 " in *" $1 "*) return 0 ;; esac; return 1; }  # inlist WORD "LIST"

if [ "$list" = 1 ]; then
  for k in "${keys[@]}"; do
    echo "--$k"
    for v in $(values "$k"); do
      printf '  %-10s %s%s\n' "$v" "$(head -1 "$opts_dir/$k/$v/about" 2>/dev/null)" "$([ "$v" = "$(get def "$k")" ] && echo " (default)")"
    done
  done
  echo "--preset (omitted: every part, or the saved parts)"
  for p in $presets; do printf '  %-10s %s\n' "$p" "$(pconf "$p" about)"; printf '  %-10s parts: %s\n' "" "$(pconf "$p" parts)"; done
  echo "--add / --remove (optional parts)"
  for p in $all_parts; do
    printf '  %-16s %-9s %s%s\n' "$p" "$(head -1 "$parts_dir/$p/group")" "$(head -1 "$parts_dir/$p/about")" \
      "$([ -s "$parts_dir/$p/needs" ] && echo " (needs: $(tr '\n' ' ' < "$parts_dir/$p/needs" | sed 's/ *$//'))")"
  done
  exit 0
fi
# the wizard: no option flags and a terminal to ask in (never for agents, CI or pipes to a file)
if [ "$wiz" = auto ]; then wiz=0; [ "$flags" = 0 ] && [ -t 1 ] && { : < /dev/tty; } 2>/dev/null && wiz=1; fi
if [ "$wiz" = 1 ]; then
  [ -d "$target" ] && git -C "$target" rev-parse --git-dir >/dev/null 2>&1 || { echo "target $target is not a git repo (git init first)" >&2; exit 2; }
  target=$(cd "$target" && pwd)
  w="$root/packages/cli/wizard.sh"
  wargs=$(bash "$w" "$root" "$target") || { echo "setup cancelled: nothing written"; exit 1; }
  args=(); while IFS= read -r l; do [ -n "$l" ] && args+=("$l"); done <<<"$wargs"
  run() { bash "$root/install.sh" --yes --target "$target" ${args[@]+"${args[@]}"}; }
  rc=0; run || rc=$?
  if [ "$rc" = 0 ] && inlist --dry-run "${args[*]}"; then
    bash "$w" --again || exit 0
    a=(); for l in "${args[@]}"; do [ "$l" = --dry-run ] || a+=("$l"); done; args=(${a[@]+"${a[@]}"})
    rc=0; run || rc=$?
  fi
  [ "$rc" = 0 ] && bash "$w" --finish "$target"
  exit "$rc"
fi
if [ -n "$preset" ]; then
  [ -f "$presets_dir/$preset.conf" ] || { echo "unknown --preset '$preset': $presets" >&2; exit 2; }
  while IFS='=' read -r k v; do
    case "$k" in about|parts) continue ;; esac
    [ -n "$(get def "$k")" ] && [ -d "$opts_dir/$k/$v" ] || { echo "presets/$preset.conf: unknown $k '$v'" >&2; exit 2; }
    put pre "$k" "$v"
  done < <(grep -E '^[a-z_]+=' "$presets_dir/$preset.conf")
fi
for p in $add_parts $rm_parts; do inlist "$p" "$all_parts" || { echo "unknown part '$p': $all_parts" >&2; exit 2; }; done
for k in ${cli_keys[@]+"${cli_keys[@]}"}; do
  [ -n "$(get def "$k")" ] || { echo "unknown option --$k (see --list)" >&2; exit 2; }
  [ -d "$opts_dir/$k/$(get cli "$k")" ] || { echo "unknown --$k '$(get cli "$k")': $(values "$k")" >&2; exit 2; }
done

src="$root/packages/template/base"
[ -d "$target" ] || { echo "target $target is not a directory" >&2; exit 2; }
target=$(cd "$target" && pwd)
gitdir=$(git -C "$target" rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
  || { echo "target $target is not a git repo (git init first)" >&2; exit 2; }
exclude="$gitdir/info/exclude"
[ "$dry" = 1 ] && echo "dry run: nothing is written"

# saved values: install.conf, else the old state files (an install with .agents/mode; missing ci there meant github)
conf="$target/.agents/install.conf"
old_files=()
if [ -f "$conf" ]; then
  while IFS='=' read -r k v; do put saved "$k" "$v"; done < <(grep -E '^[a-z_]+=' "$conf")
elif [ -f "$target/.agents/mode" ]; then
  put saved mode "$(tr -d '[:space:]' < "$target/.agents/mode")"; put saved ci github; put saved structure none
  [ -f "$target/.agents/ci" ] && put saved ci "$(tr -d '[:space:]' < "$target/.agents/ci")"
  [ -f "$target/.agents/structure" ] && put saved structure "$(tr -d '[:space:]' < "$target/.agents/structure")"
fi
for f in mode ci structure; do [ -f "$target/.agents/$f" ] && old_files+=(".agents/$f"); done
for k in "${keys[@]}"; do
  s=$(get saved "$k"); n=$(renamed "$k" "$s")
  if [ -n "$s" ] && [ "$n" != "$s" ]; then put saved "$k" "$n"; notes+=("$k '$s' is now called '$n' (saved)"); fi
done
for k in "${keys[@]}"; do
  v=$(get cli "$k"); [ -n "$v" ] || v=$(get pre "$k"); [ -n "$v" ] || v=$(get saved "$k"); [ -n "$v" ] || v=$(get def "$k")
  [ -d "$opts_dir/$k/$v" ] || { echo ".agents/install.conf: unknown $k '$v': $(values "$k")" >&2; exit 2; }
  s=$(get saved "$k"); if [ -n "$s" ] && [ "$s" != "$v" ]; then notes+=("$k: $s -> $v (saved)"); fi
  if [ -z "$s" ] && [ -n "$(get saved mode)" ]; then notes+=("$k: new option, set to $v ($([ -n "$(get cli "$k")$(get pre "$k")" ] && echo given || echo "the default; --$k to change"))"); fi
  put val "$k" "$v"
done
# parts: the preset's, else the saved ones (no parts line = every part), then --add / --remove, then what they need
old_parts=$(get saved parts); { [ -z "$old_parts" ] || [ "$old_parts" = all ]; } && old_parts=$all_parts
if [ -n "$preset" ]; then sel=$(pconf "$preset" parts); else sel=$old_parts; fi
for p in $add_parts; do inlist "$p" "$sel" || sel="$sel $p"; done
for p in $rm_parts; do sel=$(for q in $sel; do [ "$q" = "$p" ] || printf '%s ' "$q"; done); done
changed=1
while [ "$changed" = 1 ]; do
  changed=0
  for p in $sel; do
    for n in $(cat "$parts_dir/$p/needs" 2>/dev/null); do
      inlist "$n" "$sel" && continue
      inlist "$n" "$rm_parts" && { echo "part $p needs $n: keep $n or remove $p too" >&2; exit 2; }
      sel="$sel $n"; changed=1; notes+=("part $n added: needed by $p")
    done
  done
done
sel=$(for p in $all_parts; do if inlist "$p" "$sel"; then printf '%s ' "$p"; fi; done | sed 's/ $//')  # canonical order
if [ -n "$(get saved mode)" ]; then
  [ -n "$(get saved parts)" ] || notes+=("parts: new setting, every part kept ($sel); --remove PART or --preset to change")
  [ "$old_parts" = "$sel" ] || notes+=("parts: $old_parts -> $sel (saved)")
fi
off_paths=()
for p in $all_parts; do inlist "$p" "$sel" || while IFS= read -r l; do [ -n "$l" ] && off_paths+=("$l"); done < "$parts_dir/$p/paths"; done
is_off() { local p; for p in ${off_paths[@]+"${off_paths[@]}"}; do if [ "$1" = "$p" ] || [[ "$1" == "$p"/* ]]; then return 0; fi; done; return 1; }
render() {  # render "PARTS" < markdown: drop lines/blocks marked for a part not in PARTS (a,b = all of; a|b = any of)
  awk -v on=" $1 " '
    function ok(s,  a, n, i, b, m, j, hit) { n = split(s, a, ","); for (i = 1; i <= n; i++) { m = split(a[i], b, "|"); hit = 0
      for (j = 1; j <= m; j++) if (index(on, " " b[j] " ")) hit = 1; if (!hit) return 0 } return 1 }
    function spec(s) { match(s, /<!-- part:[a-z0-9,|-]+ -->/); return substr(s, RSTART + 10, RLENGTH - 14) }
    /^[ \t]*<!-- part:[a-z0-9,|-]+ -->[ \t]*$/ { skip = !ok(spec($0)); if (!skip) print; next }
    /^[ \t]*<!-- \/part -->[ \t]*$/ { if (!skip) print; skip = 0; next }
    skip { next }
    /<!-- part:[a-z0-9,|-]+ -->/ { if (!ok(spec($0))) next }
    { print }'
}
stage=$(mktemp -d); tmps+=("$stage")
mode=$(get val mode)
if [ -n "$(get saved mode)" ] && [ "$(get saved mode)" != "$mode" ]; then
  notes+=("mode changed: $([ "$mode" = shared ] && echo "commit the setup through a PR" || echo "untrack the setup (git rm -r --cached AGENTS.md CLAUDE.md .agents .claude), then commit")")
fi
if [ "$mode" = shared ] && [ -n "$(git -C "$target" ls-files -- .agents/state 2>/dev/null | head -1)" ]; then
  notes+=(".agents/state is tracked but now local in every mode (worktree.sh links it into worktrees): copy it aside, git rm -r --cached .agents/state, merge that through a PR, then copy it back into each checkout")
fi

copied=0 skipped=() skipped_src=() skipped_tpl=()
copy() {  # copy one file to a target-relative path (Markdown rendered for the chosen parts); never overwrites
  local s=$1
  is_off "$2" && return
  case "$2" in *.md) mkdir -p "$(dirname "$stage/$2")"; render "$sel" < "$1" > "$stage/$2"; s=$stage/$2 ;; esac
  if [ -e "$target/$2" ]; then skipped+=("$2"); skipped_src+=("$s"); skipped_tpl+=("$1"); return; fi
  if [ "$dry" = 0 ]; then mkdir -p "$(dirname "$target/$2")" && cp -p "$s" "$target/$2"; fi
  copied=$((copied + 1))
}
copy_tree() {  # copy_tree DIR [SKIP]: every file below DIR, at its relative path
  [ -d "$1" ] || return 0
  while IFS= read -r -d '' f; do rel=${f#"$1"/}; [ "$rel" = "${2:-}" ] && continue; copy "$f" "$rel"; done < <(find "$1" -type f -print0 | sort -z)
}
copy_tree "$src" exclude
for k in "${keys[@]}"; do copy_tree "$opts_dir/$k/$(get val "$k")/files"; done

# install.conf (the state); the old state files it replaces are removed
sha=$(git -C "$root" rev-parse --short HEAD 2>/dev/null || echo unknown)
if [ "$dry" = 0 ]; then
  mkdir -p "$target/.agents"
  { echo "# AgentBase install options (install.sh writes this; read with .agents/scripts/conf.sh get KEY)"
    for k in "${keys[@]}"; do echo "$k=$(get val "$k")"; done; echo "parts=$sel"; echo "template=$sha"; } > "$conf"
  for f in ${old_files[@]+"${old_files[@]}"}; do rm -f "$target/$f"; done
fi
[ ${#old_files[@]} -eq 0 ] || notes+=("migrated ${old_files[*]} into .agents/install.conf$([ "$mode" = shared ] && echo "; commit the removal" || true)")

# .git/info/exclude: one managed block = base lines + the chosen values' fragments. Lines any template fragment owns,
# and the block of an earlier run, are dropped from the rest of the file, so a mode switch leaves no stale line.
frag() { grep -vE '^[[:space:]]*(#|$)' "$1" 2>/dev/null || true; }
want=$( { frag "$src/exclude"; for k in "${keys[@]}"; do frag "$opts_dir/$k/$(get val "$k")/exclude"; done; } | awk '!seen[$0]++')
owned=$( { frag "$src/exclude"; for f in "$opts_dir"/*/*/exclude; do frag "$f"; done; } | sort -u)
begin="# >>> AgentBase (managed by install.sh: lines here are replaced on every run)" end="# <<< AgentBase"
rest=""
[ -f "$exclude" ] && rest=$(awk -v b="$begin" -v e="$end" '$0==b{s=1;next} $0==e{s=0;next} !s' "$exclude" \
  | grep -vxF -f <(printf '%s\n' "$owned") | grep -v '^# AgentBase (' || true)
new=$(printf '%s\n%s\n%s\n%s\n' "$rest" "$begin" "$want" "$end" | sed '/./,$!d')
excl_changed=0
[ "$new" = "$(cat "$exclude" 2>/dev/null)" ] || excl_changed=1
if [ "$dry" = 0 ] && [ "$excl_changed" = 1 ]; then mkdir -p "$(dirname "$exclude")"; printf '%s\n' "$new" > "$exclude"; fi

echo "AgentBase ($(for k in "${keys[@]}"; do printf '%s %s, ' "$k" "$(get val "$k")"; done)template $sha) -> $target"
echo "parts: ${sel:-none}$([ -n "$preset" ] && echo " (preset $preset)")"
echo "copied: $copied file(s)"
echo ".git/info/exclude: $([ "$excl_changed" = 1 ] && echo "managed block written" || echo "current")"
[ ${#notes[@]} -eq 0 ] || printf 'note: %s\n' "${notes[@]}"
if [ "$update" = 1 ] && [ ${#skipped[@]} -gt 0 ]; then
  # each existing file vs the template: current, replaced (an untouched past version), merged (clean 3-way), or conflict
  git -C "$root" rev-parse -q --verify HEAD >/dev/null && [ "$(git -C "$root" rev-parse --is-shallow-repository)" = false ] \
    || { echo "--update needs the AgentBase clone's full history (git fetch --unshallow)" >&2; exit 2; }
  btext() { case "$2" in *.md) git -C "$root" cat-file -p "$1" | render "$old_parts" ;; *) git -C "$root" cat-file -p "$1" ;; esac; }  # a past version as the project got it
  tmp=$(mktemp -d); rows=()
  for k in "${!skipped[@]}"; do
    rel=${skipped[$k]} s=${skipped_src[$k]} tgt="$target/${skipped[$k]}"
    cmp -s "$s" "$tgt" && continue
    tpath=${skipped_tpl[$k]#"$root"/}
    blobs=$(git -C "$root" log --follow --format= --raw --no-abbrev -- "$tpath" | awk '!/^$/ && $4 !~ /^0+$/ && !seen[$4]++ {print $4}')  # newest first
    hit=0; for b in $blobs; do btext "$b" "$rel" | cmp -s - "$tgt" && { hit=1; break; }; done
    if [ "$hit" = 1 ]; then
      [ "$dry" = 1 ] || cp -p "$s" "$tgt"; rows+=("replaced  $rel"); continue
    fi
    best="" bestn=""  # closest past version = the merge base; on a tie the older one (the project likely started there)
    for b in $blobs; do
      n=$(btext "$b" "$rel" | diff - "$tgt" | grep -c '^[<>]' || true)
      [ -n "$bestn" ] && [ "$n" -gt "$bestn" ] || { best=$b; bestn=$n; }
    done
    if [ -z "$best" ]; then rows+=("by hand   $rel (no template history)"); continue; fi
    btext "$best" "$rel" > "$tmp/base"; cp "$tgt" "$tmp/out"
    if git merge-file -q "$tmp/out" "$tmp/base" "$s" 2>/dev/null; then
      if cmp -s "$tmp/out" "$tgt"; then rows+=("kept      $rel (project changes on the current template)"); continue; fi
      [ "$dry" = 1 ] || cat "$tmp/out" > "$tgt"; rows+=("merged    $rel")
    else rows+=("conflict  $rel (merge by hand: template $tpath)"); fi
  done
  rm -rf "$tmp"
  echo "update: ${#rows[@]} file(s) differ from the template$([ "$dry" = 1 ] && echo " (dry run: nothing written)"); review with git diff"
  [ ${#rows[@]} -eq 0 ] || printf '  %s\n' "${rows[@]}"
  skipped=()
fi
if [ "$update" = 1 ] && [ -f "$root/packages/template/retired" ]; then
  # retired template files: deleted when equal to a past template version (untouched), else listed for a hand move
  rrows=()
  while IFS= read -r rel; do
    case "$rel" in ''|\#*) continue ;; esac
    tgt="$target/$rel"; [ -f "$tgt" ] || continue
    blobs=$(git -C "$root" log --format= --raw --no-abbrev -- "packages/template/base/$rel" | awk '{print $3; print $4}' | grep -v '^0*$' || true)
    if grep -qx "$(git -C "$root" hash-object "$tgt")" <<<"$blobs"; then
      [ "$dry" = 1 ] || { rm -f "$tgt"; rmdir "$(dirname "$tgt")" 2>/dev/null || true; }; rrows+=("removed   $rel (retired)")
    else rrows+=("retired   $rel (changed by the project: move its project lines to the replacement, then delete it)"); fi
  done < "$root/packages/template/retired"
  [ ${#rrows[@]} -eq 0 ] || { echo "retired: ${#rrows[@]} file(s)$([ "$dry" = 1 ] && echo " (dry run: nothing written)")$([ "$mode" = shared ] && echo "; commit the removal")"; printf '  %s\n' "${rrows[@]}"; }
fi
# files of parts left out: deleted on --update when equal to a past template version (untouched), else listed
off_found=()
for o in ${off_paths[@]+"${off_paths[@]}"}; do
  [ -e "$target/$o" ] || continue
  while IFS= read -r -d '' f; do off_found+=("${f#"$target"/}"); done < <(find "$target/$o" -type f -print0 | sort -z)
done
if [ ${#off_found[@]} -gt 0 ] && [ "$update" = 0 ]; then
  notes+=("${#off_found[@]} file(s) of parts left out are still here: re-run with --update to remove the untouched ones")
elif [ ${#off_found[@]} -gt 0 ]; then
  orows=()
  for rel in "${off_found[@]}"; do
    tgt="$target/$rel" hit=0
    for b in $(git -C "$root" log --format= --raw --no-abbrev -- "packages/template/base/$rel" | awk '{print $3; print $4}' | grep -v '^0*$' | sort -u); do
      { git -C "$root" cat-file -p "$b" | cmp -s - "$tgt"; } || { case "$rel" in *.md) git -C "$root" cat-file -p "$b" | render "$old_parts" | cmp -s - "$tgt" ;; *) false ;; esac; } || continue
      hit=1; break
    done
    if [ "$hit" = 1 ]; then
      [ "$dry" = 1 ] || { rm -f "$tgt"; rmdir "$(dirname "$tgt")" 2>/dev/null || true; }; orows+=("removed   $rel")
    else orows+=("kept      $rel (changed by the project: delete it by hand once its lines are moved)"); fi
  done
  echo "parts left out: ${#orows[@]} file(s)$([ "$dry" = 1 ] && echo " (dry run: nothing written)")$([ "$mode" = shared ] && echo "; commit the removal")"
  printf '  %s\n' "${orows[@]}"
fi
if [ ${#skipped[@]} -gt 0 ]; then
  echo "skipped (already exist, merge by hand or re-run with --update): ${#skipped[@]}"
  printf '  %s\n' "${skipped[@]}"
fi
echo "next:"
n=0
for line in "fill every <…> in AGENTS.md (Product, hard rules, Validate line, costly steps, links) and .agents/protected" \
            "git config core.hooksPath .agents/githooks (pre-push and commit-msg guards)" \
            "write .agents/product-checklist.md and turn its items into tasks$(inlist task-loop "$sel" && echo "; fill or delete the project hard limits in .agents/prompts/task_loop.md")" \
            ".agents/agentbase doctor (git hooks, placeholders, tools, layout check)"; do n=$((n + 1)); echo "  $n. $line"; done
for k in "${keys[@]}"; do
  f="$opts_dir/$k/$(get val "$k")/next"
  [ -f "$f" ] && while IFS= read -r line; do [ -n "$line" ] && { n=$((n + 1)); echo "  $n. $line"; }; done < "$f"
done

# post.sh per chosen value, in option order; env: AB_ROOT, AB_TARGET, AB_DRY, AB_UPDATE, AB_PARTS, AB_<OPTION> for every option
export AB_ROOT=$root AB_TARGET=$target AB_DRY=$dry AB_UPDATE=$update AB_PARTS=$sel
for k in "${keys[@]}"; do export "AB_$(tr a-z A-Z <<<"$k")=$(get val "$k")"; done
rc=0
for k in "${keys[@]}"; do
  p="$opts_dir/$k/$(get val "$k")/post.sh"
  [ -f "$p" ] || continue
  bash "$p" || { echo "post.sh failed: packages/template/options/$k/$(get val "$k")" >&2; rc=1; }
done
exit "$rc"
