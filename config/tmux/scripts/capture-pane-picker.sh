#!/bin/bash
# Capture pane content via fzf picker — see a preview before capturing
# Bound to: C-a C-y
# Skips the active pane; if only one other pane exists, captures it directly

current=$(tmux display-message -p '#{pane_id}')

others=$(tmux list-panes -F '#{pane_id}|#{pane_index}|#{pane_title}|#{pane_current_command}' \
  | grep -v "^${current}|")

count=$(echo "$others" | grep -c '.')

if [ "$count" -eq 0 ]; then
  tmux display-message " No other pane to capture"
  exit 1
fi

# Single other pane — skip the picker, just capture it
if [ "$count" -eq 1 ]; then
  pane_id=$(echo "$others" | cut -d'|' -f1)
  label=$(echo "$others" | awk -F'|' '{printf "%s (%s)", $3, $4}')
  tmux capture-pane -t "$pane_id" -p | pbcopy
  tmux display-message " Captured: $label"
  exit 0
fi

# Multiple panes — show fzf picker with live preview
selected=$(echo "$others" \
  | awk -F'|' '{printf "%s  %s  %s  [%s]\n", $1, $2, $3, $4}' \
  | fzf --header='Capture which pane? (preview on right)' \
        --preview 'tmux capture-pane -t $(echo {} | awk "{print \$1}") -p | tail -40' \
        --preview-window=right:55%)

[ -z "$selected" ] && exit 0

pane_id=$(echo "$selected" | awk '{print $1}')
label=$(echo "$selected" | awk '{$1=$2=""; sub(/^[ \t]+/, ""); print}')
tmux capture-pane -t "$pane_id" -p | pbcopy
tmux display-message " Captured: $label"
