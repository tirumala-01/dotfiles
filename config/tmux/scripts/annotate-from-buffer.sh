#!/usr/bin/env bash
# Annotate the most recent tmux buffer (i.e. whatever a mouse drag just
# copied) instead of a live copy-mode selection. Sidesteps iTerm2, which
# refuses to forward modifier+drag gestures to tmux.
#
# Bound to M-i. Companion to the plugin's copy-mode `i` (live selection).
set -u

ANNOT="$HOME/.config/tmux/annotations/scripts"
# shellcheck source=/dev/null
. "$ANNOT/helpers.sh"   # provides STAGE, open_popup, @annotations-* opts

if ! tmux show-buffer > "$STAGE" 2>/dev/null || [ ! -s "$STAGE" ]; then
  tmux display-message 'annotations: nothing selected — drag to select text first, then M-i'
  exit 0
fi

wh="$(tmux display-message -p '#{client_width} #{client_height}')"
open_popup 66 12 ' New Annotation ' "'$ANNOT/add.sh'" "${wh%% *}" "${wh##* }"
