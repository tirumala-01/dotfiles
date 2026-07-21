#!/usr/bin/env bash
# Single source of truth for tmux project sessions.
# Emits "SessionName:/abs/path" lines, consumed by:
#   - ~/.config/tmux/scripts/palette-repos.sh   (M-s / ts() repos palette)
#   - ~/.config/tmux/scripts/session-picker.sh  (legacy fzf picker, unbound)
# To change the project list, edit ONLY ~/.config/tmux/projects.local
# (one "Name:/abs/path" per line; blank lines and #comments ignored).
# "Home" is always appended last, so projects.local need not list it.

PROJECTS_FILE="${TMUX_PROJECTS_FILE:-$HOME/.config/tmux/projects.local}"

if [ -f "$PROJECTS_FILE" ]; then
  grep -vE '^[[:space:]]*(#|$)' "$PROJECTS_FILE" | grep -viE '^Home:'
fi
echo "Home:$HOME"
