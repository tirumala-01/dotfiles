#!/usr/bin/env bash
# Emits a tmux-palette JSON array of every pane across all sessions/windows.
# Selecting one opens that pane's recent scrollback in a centered popup pager —
# you READ another pane's output (dev server, test runner, worker, ssh) WITHOUT
# switching your cursor to it. The palette version of capture-pane-by-title.sh.
# Wired by ~/.config/tmux-palette/palettes/peek.json (reachable from the main
# palette via the "Peek Pane Output" command, or bind a key to
# `tmux-palette.sh peek`).
#
# Targets use pane_id (%N) — globally unique — so spaces in session/window names
# never break the action. The pane your cursor is in gets a ◦ marker. The glyph
# + color encode the running command (edit the awk map to retheme); colors are
# the same status-dot idiom the repos palette uses.
set -euo pipefail

current=$(tmux display-message -p '#{pane_id}')

# The action is `peek-pane.sh <pane_id>` (a bare command, no pipe), NOT an inline
# `capture | less`: tmux-palette interpolates popup actions into an eval'd command
# line unquoted, so an inline pipe is parsed by the outer shell and the pager
# never runs in the popup. peek-pane.sh holds the capture|pager pipeline. See it
# for the full rationale (and the LESS=-R / -F gotcha).
tmux list-panes -a -F '#{pane_id}'$'\t''#S'$'\t''#W'$'\t''#{pane_current_command}'$'\t''#{pane_title}' \
| awk -F'\t' -v cur="$current" -v home="$HOME" '
  function jesc(s) { gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); return s }
  BEGIN {
    printf "["; sep = ""
    icon["nvim"]="";      color["nvim"]="#7fb236"
    icon["vim"]="";       color["vim"]="#7fb236"
    icon["python"]="󰌠";   color["python"]="#ffd43b"
    icon["python3"]="󰌠";  color["python3"]="#ffd43b"
    icon["node"]="";      color["node"]="#8cc84b"
    icon["psql"]="";      color["psql"]="#336791"
    icon["redis-cli"]=""; color["redis-cli"]="#d82c20"
    icon["rq"]="";        color["rq"]="#d82c20"
    icon["ssh"]="󰣀";       color["ssh"]="#c4a7e7"
    icon["lazygit"]="";   color["lazygit"]="#f05133"
    icon["docker"]="󰡨";    color["docker"]="#2496ed"
  }
  {
    id=$1; sess=$2; win=$3; cmd=$4; ptitle=$5
    g = (cmd in icon)  ? icon[cmd]  : defIcon
    c = (cmd in color) ? color[cmd] : defColor
    sc = (id == cur) ? "⦿" : ""
    title  = jesc(sess " ▸ " win " · " cmd)
    desc   = jesc(ptitle)
    action = jesc(home "/.config/tmux/scripts/peek-pane.sh " id)
    printf "%s{\"icon\":\"%s\",\"iconColor\":\"%s\",\"title\":\"%s\",\"description\":\"%s\",\"shortcut\":\"%s\",\"action\":{\"popup\":\"%s\"}}", sep, g, c, title, desc, sc, action
    sep = ","
  }
  END { printf "]" }
'
