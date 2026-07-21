#!/usr/bin/env bash
# Switch the current tmux client to the session named "$1", creating it detached
# at directory "$2" if it doesn't exist yet. Session naming matches
# session-picker.sh (sessions named verbatim after the projects.local "Name"),
# so this and `C-a s` / ts() all land on the same session per repo.
# Used by the M-r repos palette action (see palette-repos.sh).
set -euo pipefail

name=$1
dir=${2:-}

if ! tmux has-session -t "=$name" 2>/dev/null; then
  tmux new-session -d -s "$name" -c "$dir"
fi
tmux switch-client -t "=$name"
