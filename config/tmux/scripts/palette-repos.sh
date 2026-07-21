#!/usr/bin/env bash
# Emits a tmux-palette JSON array — one item per project (via list-projects.sh),
# for the session SWITCHER bound to M-r. Selecting a row switches to that repo's
# tmux session, creating it if missing (session-switch.sh).
#
# Each row is annotated with live SESSION state, colored with truecolor ANSI in
# the description (the palette's width math strips SGR, so color doesn't break
# alignment — see text.ts:strip). Rows stay in projects.local order on purpose:
# M-r is muscle memory, and re-sorting by recency would move targets around.
#
# Row anatomy:
#   [icon]  Name  - [marker] <colored stats>
#   marker: check = the session you're in · dot = live, detached · moon = no session.
#   It leads the description rather than sitting in `shortcut`, because the palette
#   right-aligns `shortcut` using description.length, which counts our ANSI bytes
#   and collapses the gap unpredictably (see the note at the marker assignment).
#   stats:  windows · panes · zoom · marked-pane · unseen-activity · branch ·
#           session uptime · time since last visit
#
# Domain split: this palette owns SESSION/activity signals; git dirty/ahead-behind
# is Repo Status's job (palette-repo-status.sh) and a per-repo `git status` walk
# would make the switcher sluggish. Branch is the one cheap git garnish; set
# PALETTE_REPOS_DIRTY=1 to also append a dirty count.
#
# The repo path is stashed in `category` (invisible in this ungrouped palette) so
# it stays fuzzy-searchable without cluttering the row — type part of a path to
# jump. Wired by ~/.config/tmux-palette/palettes/repos.json.
#
# A trailing "New session…" row covers directories NOT in projects.local: it
# opens an fzf directory picker (session-new-from-dir.sh) in a second popup.
# Live sessions not named in projects.local (ad-hoc — made by that picker or
# `tmux new -s`) are appended as rows after the projects, so every active
# session stays reachable from M-s / M-r.
#
# Glyphs are Nerd Font (PUA), built with printf from explicit UTF-8 bytes so they
# survive edits regardless of this file's saved encoding; codepoint noted per line.
# The repo-icon map keys must match the projects.local "Name" exactly, or the repo
# falls through to the generic fallback glyph/color.
set -euo pipefail

switcher="$HOME/.config/tmux/scripts/session-switch.sh"
show_dirty="${PALETTE_REPOS_DIRTY:-0}"
now=$(date +%s)

G_BRANCH=$(printf '\xee\x82\xa0')    # U+E0A0  branch
G_WINDOW=$(printf '\xef\x8b\x90')    # U+F2D0  window   (window count)
G_PANES=$(printf '\xef\x83\x9b')     # U+F0DB  columns  (pane count)
G_ZOOM=$(printf '\xef\x81\xa5')      # U+F065  expand   (a window is zoomed)
G_MARK=$(printf '\xef\x82\x8d')      # U+F08D  pushpin  (a marked pane lives here)
G_BOLT=$(printf '\xef\x83\xa7')      # U+F0E7  bolt     (unseen activity/bell)
G_UPTIME=$(printf '\xef\x89\x94')    # U+F254  hourglass(session uptime)
G_CLOCK=$(printf '\xef\x80\x97')     # U+F017  clock    (since last visit)
G_CHECK=$(printf '\xef\x80\x8c')     # U+F00C  check    (the session you're in)
G_DOT=$(printf '\xef\x84\x91')       # U+F111  circle   (live, detached)
G_MOON=$(printf '\xef\x86\x86')      # U+F186  moon     (no session yet)
G_DIRTY=$(printf '\xef\x81\x80')     # U+F040  pencil   (uncommitted, opt-in)
G_PLUS=$(printf '\xef\x81\xa7')      # U+F067  plus     (New session… row)

# Truecolor foregrounds. IMPORTANT: only ever set FG inside a description — never
# emit a full reset (\x1b[0m) or a bg code, or the row's background (selected vs
# panel) is lost mid-line. C_MUTED (= theme muted #a1a1a1) is the "return to
# neutral" between colored segments.
C_GREEN=$(printf  '\x1b[38;2;126;190;99m')   # branch, "you're here"
C_BLUE=$(printf   '\x1b[38;2;97;218;251m')   # windows / panes
C_AMBER=$(printf  '\x1b[38;2;249;156;0m')    # zoom / marked
C_YELLOW=$(printf '\x1b[38;2;250;204;21m')   # activity
C_CYAN=$(printf   '\x1b[38;2;125;220;228m')  # live-detached dot
C_MUTED=$(printf  '\x1b[38;2;161;161;161m')  # neutral (matches theme muted)
C_DIM=$(printf    '\x1b[38;2;110;110;110m')  # dormant

rel() {  # $1=epoch -> compact "5m" / "2h" / "3d"
  local d=$(( now - $1 ))
  [ "$d" -lt 0 ] && d=0
  if   [ "$d" -lt 60 ];    then echo "just now"
  elif [ "$d" -lt 3600 ];  then echo "$(( d / 60 ))m"
  elif [ "$d" -lt 86400 ]; then echo "$(( d / 3600 ))h"
  else                          echo "$(( d / 86400 ))d"
  fi
}

# Per-repo glyph + accent color, keyed by the projects.local "Name". Unknown names
# fall back to the generic repo glyph. Edit the cases to retheme.
repo_meta() {  # $1=name -> sets RICON, RCOLOR
  local ico col
  case "$1" in
    "Workspace") ico=''; col='#f99c00' ;;
    "WS BE") ico='󰌠'; col='#fb923c' ;;
    "WS FE") ico='󰛦'; col='#61dafb' ;;
    "Agent") ico='󱚤'; col='#c4a7e7' ;;
    "Infra") ico=''; col='#7b42bc' ;;
    "BE") ico=''; col='#ffd43b' ;;
    "FE") ico=''; col='#61dafb' ;;
    "Home") ico='󰠦'; col='#ff6568' ;;
    *) ico=''; col='#fcbb00' ;;
  esac
  RICON="$ico"; RCOLOR="$col"
}

# Fixed-cost session snapshot: three tmux calls total, not per-repo. Tab-delimited;
# session names may contain spaces but never tabs.
SESS_BLOB=$(tmux list-sessions -F '#{session_name}	#{session_windows}	#{session_attached}	#{session_last_attached}	#{session_created}	#{session_path}' 2>/dev/null || true)
WIN_BLOB=$(tmux list-windows -a -F '#{session_name}	#{window_activity_flag}	#{window_bell_flag}	#{window_panes}	#{window_zoomed_flag}' 2>/dev/null || true)
# Exactly one pane is "marked" server-wide; find which session holds it (if any).
MARKED_SESS=$(tmux list-panes -a -F '#{pane_marked}	#{session_name}' 2>/dev/null | awk -F'\t' '$1=="1"{print $2; exit}')

proj_list=$("$HOME/.config/tmux/scripts/list-projects.sh")

# Live sessions whose names aren't in projects.local — ad-hoc ones made by
# the "New session…" picker or plain `tmux new -s`. Appended after the stable
# project rows (so muscle-memory positions don't shift) and decorated with
# the same live stats, with session_path standing in for the repo path.
# Matching is by session NAME only: a session named after a project dir's
# basename (not its project Name) intentionally shows as its own row.
# (macOS awk can't take multi-line -v strings, hence the two-input NR==FNR form.)
adhoc=$(awk -F'\t' '
  NR==FNR { name=$0; sub(/:.*/, "", name); proj[name]=1; next }
  NF && !($1 in proj) { print $1 ":" $6 }
' <(printf '%s\n' "$proj_list") <(printf '%s\n' "$SESS_BLOB"))

items=()
while IFS=: read -r name path; do
  [ -z "$name" ] && continue
  path="${path/#\~/$HOME}"

  repo_meta "$name"
  icon="$RICON"; color="$RCOLOR"

  branch=""
  if [ -d "$path/.git" ]; then
    branch=$(git -C "$path" symbolic-ref --short -q HEAD 2>/dev/null \
             || git -C "$path" rev-parse --short HEAD 2>/dev/null || true)
  fi

  dirty_n=0
  if [ "$show_dirty" = "1" ] && [ -d "$path/.git" ]; then
    dirty_n=$(git -C "$path" status --porcelain 2>/dev/null | grep -c . || true)
  fi
  dirtytxt=""
  [ "${dirty_n:-0}" -gt 0 ] && dirtytxt=" ${C_AMBER}${G_DIRTY}${dirty_n}${C_MUTED}"

  sline=$(printf '%s\n' "$SESS_BLOB" | awk -F'\t' -v n="$name" '$1==n{print; exit}')

  if [ -n "$sline" ]; then
    win=$(printf     '%s' "$sline" | cut -f2)
    att=$(printf     '%s' "$sline" | cut -f3)
    last=$(printf    '%s' "$sline" | cut -f4)
    created=$(printf '%s' "$sline" | cut -f5)

    # Aggregate this session's windows: total panes, any zoomed, any unseen activity.
    agg=$(printf '%s\n' "$WIN_BLOB" | awk -F'\t' -v n="$name" \
      '$1==n{p+=$4; if($5=="1")z=1; if($2=="1"||$3=="1")a=1} END{printf "%d\t%d\t%d", p, z+0, a+0}')
    panes=$(printf '%s' "$agg" | cut -f1)
    zoom=$(printf  '%s' "$agg" | cut -f2)
    alert=$(printf '%s' "$agg" | cut -f3)
    marked=0; [ "$name" = "$MARKED_SESS" ] && marked=1

    # Marker leads the description (left-aligned) rather than living in `shortcut`:
    # the palette right-aligns shortcut using description.length, which counts our
    # ANSI bytes and collapses the gap unpredictably. Leading it is stable.
    if [ "${att:-0}" != "0" ]; then markseg="${C_GREEN}${G_CHECK}${C_MUTED}"; else markseg="${C_CYAN}${G_DOT}${C_MUTED}"; fi

    seg_wp="${C_BLUE}${G_WINDOW}${win} ${G_PANES}${panes}${C_MUTED}"
    seg_flags=""
    [ "$zoom" = "1" ]   && seg_flags="${seg_flags} ${C_AMBER}${G_ZOOM}${C_MUTED}"
    [ "$marked" = "1" ] && seg_flags="${seg_flags} ${C_AMBER}${G_MARK}${C_MUTED}"
    [ "$alert" = "1" ]  && seg_flags="${seg_flags} ${C_YELLOW}${G_BOLT}${C_MUTED}"
    seg_branch=""
    [ -n "$branch" ] && seg_branch="  ${C_GREEN}${G_BRANCH} ${branch}${C_MUTED}${dirtytxt}"
    seg_up="  ${C_MUTED}${G_UPTIME} $(rel "$created")"
    seg_seen=""
    if [ "${att:-0}" = "0" ] && [ -n "$last" ] && [ "$last" != "0" ]; then
      seg_seen="  ${C_MUTED}${G_CLOCK} $(rel "$last")"
    fi
    desc="${markseg}  ${seg_wp}${seg_flags}${seg_branch}${seg_up}${seg_seen}"
  else
    # Dormant rows go fully dim — branch and dirty count included — so live
    # sessions are the only colorful rows. The repo icon keeps its accent
    # color regardless (iconColor is painted by the palette, not this desc).
    desc="${C_DIM}${G_MOON} dormant"
    [ -n "$branch" ] && desc="${desc}  ${G_BRANCH} ${branch}"
    [ "${dirty_n:-0}" -gt 0 ] && desc="${desc} ${G_DIRTY}${dirty_n}"
    desc="${desc}${C_MUTED}"
  fi

  items+=("$(jq -nc \
    --arg icon "$icon" --arg color "$color" --arg title "$name" \
    --arg desc "$desc" --arg cat "$path $branch" \
    --arg switcher "$switcher" --arg path "$path" \
    '{icon:$icon, iconColor:$color, title:$title, description:$desc,
      category:$cat,
      action: {shell: ($switcher + " " + ($title|@sh) + " " + ($path|@sh))}}')")
done < <(printf '%s\n' "$proj_list" "$adhoc")

# Trailing "New session…" row for directories outside projects.local. The
# palette can't act on the typed query itself (search only filters items),
# so this row chains into a second popup running an fzf directory picker
# (session-new-from-dir.sh). A `tmux:` action, not `popup:` — popup actions
# relaunch the palette after closing, which would reopen M-r on top of the
# freshly switched session.
items+=("$(jq -nc \
  --arg icon "$G_PLUS" \
  --arg desc "${C_DIM}open any directory as a session${C_MUTED}" \
  '{icon:$icon, iconColor:"#7ebe63", title:"New session…", description:$desc,
    category:"new open create directory path",
    action:{tmux:"display-popup -E -b rounded -w 72 -h 22 \"$HOME/.config/tmux/scripts/session-new-from-dir.sh\""}}')")

printf '%s\n' "${items[@]}" | jq -sc '.'
