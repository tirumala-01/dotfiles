#!/usr/bin/env bash
# Emits a tmux-palette JSON array of every window across all sessions, grouped by
# session (category = session name; windows.json sets grouped:true). Selecting one
# switches to that session and selects the window — mirrors window-picker.sh (the
# fzf version on prefix+w). Wired by ~/.config/tmux-palette/palettes/windows.json
# and `bind -n M-w` in ~/.config/tmux/tmux.conf.
#
# Row anatomy:  [icon]  idx: name  - [marker] <colored state>
#   icon color + marker encode state: check/green = the window you're in ·
#   dot/cyan = active window of another session · hollow/dim = a background window.
#   state: pane count · zoom · marked-pane · unseen-activity · last activity.
# The marker leads the description (not `shortcut`) for the same reason as
# palette-repos.sh: the palette right-aligns shortcut using description.length,
# which counts our ANSI bytes and collapses the gap unpredictably.
#
# Colors use truecolor ANSI; the palette strips SGR before width math (text.ts),
# so color never breaks alignment. Only ever set FG inside a description — never a
# full reset (\x1b[0m) or bg, or the row's background is lost mid-line.
# Glyphs are Nerd Font (PUA), built with printf from explicit UTF-8 bytes so they
# survive edits regardless of this file's encoding; codepoint noted per line.
set -euo pipefail

now=$(date +%s)

G_WINDOW=$(printf '\xef\x8b\x90')   # U+F2D0  window
G_PANES=$(printf '\xef\x83\x9b')    # U+F0DB  columns  (pane count)
G_ZOOM=$(printf '\xef\x81\xa5')     # U+F065  expand   (window is zoomed)
G_MARK=$(printf '\xef\x82\x8d')     # U+F08D  pushpin  (marked pane in this window)
G_BOLT=$(printf '\xef\x83\xa7')     # U+F0E7  bolt     (unseen activity/bell)
G_CLOCK=$(printf '\xef\x80\x97')    # U+F017  clock    (last activity)
G_CHECK=$(printf '\xef\x80\x8c')    # U+F00C  check    (the window you're in)
G_DOT=$(printf '\xef\x84\x91')      # U+F111  circle   (active window, other session)
G_HOLLOW=$(printf '\xef\x84\x8c')   # U+F10C  circle-o (background window)

C_GREEN=$(printf  '\x1b[38;2;126;190;99m')
C_BLUE=$(printf   '\x1b[38;2;97;218;251m')
C_AMBER=$(printf  '\x1b[38;2;249;156;0m')
C_YELLOW=$(printf '\x1b[38;2;250;204;21m')
C_CYAN=$(printf   '\x1b[38;2;125;220;228m')
C_MUTED=$(printf  '\x1b[38;2;161;161;161m')
C_DIM=$(printf    '\x1b[38;2;110;110;110m')

rel() {  # $1=epoch -> compact "5m" / "2h" / "3d"
  local d=$(( now - $1 ))
  [ "$d" -lt 0 ] && d=0
  if   [ "$d" -lt 60 ];    then echo "just now"
  elif [ "$d" -lt 3600 ];  then echo "$(( d / 60 ))m"
  elif [ "$d" -lt 86400 ]; then echo "$(( d / 3600 ))h"
  else                          echo "$(( d / 86400 ))d"
  fi
}

# Exactly one pane is "marked" server-wide; note which window (session:index) holds it.
MARKED=$(tmux list-panes -a -F '#{pane_marked}	#{session_name}	#{window_index}' 2>/dev/null \
  | awk -F'\t' '$1=="1"{print $2":"$3; exit}')

FMT=$'#S\t#I\t#W\t#{window_active}\t#{session_attached}\t#{window_panes}\t#{window_zoomed_flag}\t#{window_activity_flag}\t#{window_bell_flag}\t#{window_activity}'

items=()
while IFS=$'\t' read -r session idx wname wactive sattached panes zoom actf bellf activity; do
  [ -z "$session" ] && continue

  if [ "$wactive" = "1" ] && [ "${sattached:-0}" != "0" ]; then
    markseg="${C_GREEN}${G_CHECK}${C_MUTED}"; icolor="#7ebe63"
  elif [ "$wactive" = "1" ]; then
    markseg="${C_CYAN}${G_DOT}${C_MUTED}"; icolor="#7ddce4"
  else
    markseg="${C_DIM}${G_HOLLOW}${C_MUTED}"; icolor="#6e6e6e"
  fi

  seg_panes="${C_BLUE}${G_PANES}${panes}${C_MUTED}"
  seg_flags=""
  [ "$zoom" = "1" ]                  && seg_flags="${seg_flags} ${C_AMBER}${G_ZOOM}${C_MUTED}"
  [ "$session:$idx" = "$MARKED" ]    && seg_flags="${seg_flags} ${C_AMBER}${G_MARK}${C_MUTED}"
  { [ "$actf" = "1" ] || [ "$bellf" = "1" ]; } && seg_flags="${seg_flags} ${C_YELLOW}${G_BOLT}${C_MUTED}"
  seg_act="  ${C_MUTED}${G_CLOCK} $(rel "$activity")"

  desc="${markseg}  ${seg_panes}${seg_flags}${seg_act}"

  items+=("$(jq -nc \
    --arg icon "$G_WINDOW" --arg icolor "$icolor" \
    --arg title "${idx}: ${wname}" --arg desc "$desc" --arg cat "$session" \
    --arg session "$session" --arg idx "$idx" \
    '{icon:$icon, iconColor:$icolor, title:$title, description:$desc, category:$cat,
      action:{shell: ("tmux switch-client -t " + (("="+$session)|@sh)
                      + " ; tmux select-window -t " + (($session+":"+$idx)|@sh))}}')")
done < <(tmux list-windows -a -F "$FMT")

printf '%s\n' "${items[@]}" | jq -sc '.'
