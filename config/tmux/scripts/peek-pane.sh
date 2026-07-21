#!/usr/bin/env bash
# Pages a tmux pane's recent scrollback in the current terminal. Used as the
# { popup } action of the Peek palette — palette-peek.sh emits
# `peek-pane.sh <pane_id>` as the action.
#
# WHY A SEPARATE SCRIPT (not an inline `capture | less`): tmux-palette
# interpolates a popup action RAW and UNQUOTED into an `eval`'d command line
# (bin/tmux-palette.sh: `eval "tmux display-popup -E … <action> …"`). A pipe
# written inline there is parsed by the OUTER shell, so the pager runs outside
# the popup (no TTY → exits instantly) and the popup only runs the capture and
# flashes shut. A bare command + arg — like the lazygit popup — lands wholly
# inside the popup, where the pipe and TTY work normally.
#
# LESS=-R, not the inherited $LESS: a global -F (quit-if-one-screen, in the
# user's $LESS) makes less exit the moment short output fits one screen —
# flashing the popup shut even after the pipe is fixed.
set -euo pipefail
pane="${1:?usage: peek-pane.sh <pane_id>}"
# +G opens at the end (newest output) — peeking is usually "what's it doing now";
# scroll up for history.
tmux capture-pane -peJ -t "$pane" -S -2000 | LESS=-R less +G
