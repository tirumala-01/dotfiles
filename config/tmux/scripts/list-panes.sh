#!/bin/bash
# List every tmux pane across ALL sessions and windows — for discovering a pane
# to inspect, then grabbing its output with capture-pane-by-title.sh / capture-pane.sh.
#
# FOR CLAUDE: run this (no args) to find any pane in any session/window. Output is
# one greppable line per pane. The ID column (`%N`) is a stable, globally-unique
# pane target: pass it to capture-pane.sh or to `--set-title`. The SESS:WIN.PANE
# column is the human-readable address (also valid as a -t target). Prints to
# stdout. (The fzf/clipboard capture scripts in this dir are interactive/human-only.)
#
# Columns:  <marker> SESS:WIN.PANE   ID    CMD           SIZE        TITLE
#   marker '*' marks the current client's active pane.
#
# Usage:
#   list-panes.sh                                list all panes (all sessions)
#   list-panes.sh --set-title <target> <title>  set a pane title; <target> is a
#                                                pane-id (e.g. %4) or sess:win.pane

if [ "$1" = "--set-title" ]; then
  target="$2"
  new_title="$3"
  if [ -z "$target" ] || [ -z "$new_title" ]; then
    echo "Usage: list-panes.sh --set-title <target> <title>   (target: pane-id like %4, or sess:win.pane)" >&2
    exit 1
  fi
  # select-pane -T is the only way to set a pane title, but it also activates the
  # target. Save the active pane of the target's window and restore it after, so
  # titling never moves focus.
  prev=$(tmux list-panes -t "$target" -f '#{pane_active}' -F '#{pane_id}')
  tmux select-pane -t "$target" -T "$new_title"
  if [ -n "$prev" ] && [ "$prev" != "$target" ]; then
    tmux select-pane -t "$prev"
  fi
  echo "Pane $target titled '$new_title'"
  exit 0
fi

echo "Panes across all sessions:"
echo ""
current=$(tmux display-message -p '#{pane_id}')
printf "  %-16s %-5s %-12s %-10s %s\n" "SESS:WIN.PANE" "ID" "CMD" "SIZE" "TITLE"
# Tab-delimited: pane titles can hold spaces and '|' (opencode uses "OC | ..."),
# but never tabs — so '\t' is collision-safe where '|' was not. Title comes last
# so a long title can't shove the fixed columns out of alignment.
tmux list-panes -a -F '#{pane_id}	#{session_name}:#{window_index}.#{pane_index}	#{pane_current_command}	#{pane_width}x#{pane_height}	#{pane_title}' | \
  while IFS=$'\t' read -r id loc cmd size title; do
    marker=" "
    [ "$id" = "$current" ] && marker="*"
    printf "%s %-16s %-5s %-12s %-10s %s\n" "$marker" "$loc" "$id" "$cmd" "$size" "$title"
  done
echo ""
echo "Set a title:  list-panes.sh --set-title <pane-id|sess:win.pane> <title>"
echo "Capture one:  capture-pane.sh ... (use the ID column, e.g. $current)"
