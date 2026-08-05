#!/usr/bin/env bash
# Fuzzy directory picker behind the "New session…" row of the M-r repos
# palette (palette-repos.sh). Runs inside a tmux display-popup, so it can be
# fully interactive — the palette itself can't act on typed queries (its
# search box only filters emitted items), which is why this lives in a
# second popup instead of the palette proper.
#
# Candidates: zoxide's frecency-ranked dirs first, then the dirs directly
# under ~ and ~/Developer (depth 1), deduped. Enter on a match opens it; a query that
# matches nothing is treated as a literal path (~ ok), so a brand-new
# directory can be typed in full. Hands off to session-switch.sh so the
# session lands exactly where the palette's normal rows would put it.
#
# fzf options are inline because display-popup runs a non-login shell —
# FZF_DEFAULT_OPTS from zshrc isn't in scope here.
set -euo pipefail

switcher="$HOME/.config/tmux/scripts/session-switch.sh"

candidates() {
  zoxide query -l 2>/dev/null || true
  list_children "$HOME"
  list_children "$HOME/Developer"
}

list_children() {
  if command -v fd >/dev/null 2>&1; then
    fd --type d --max-depth 1 . "$1" 2>/dev/null || true
  else
    find "$1" -mindepth 1 -maxdepth 1 -type d 2>/dev/null || true
  fi
}

emit() { sed -e 's|/$||' -e "s|^$HOME|~|" | awk '!seen[$0]++'; }

# Reload source for fzf's change binding: once the query is an explicit path
# (~ or /), browse that directory's children instead of the frecency list, so
# tab-descend + typing '/' behaves like shell completion.
if [ "${1:-}" = "--list" ]; then
  q="${2-}"
  q="${q/#\~/$HOME}"
  if [[ $q == /* ]]; then
    base=$q
    [ -d "$base" ] || base=$(dirname "$q")
    if [ -d "$base" ]; then
      list_children "$base" | emit
      exit 0
    fi
  fi
  candidates | emit
  exit 0
fi

# fzf exit codes: 0 = match accepted, 1 = no match (query is the intent),
# 130 = aborted. --print-query emits the query even on abort, so we must
# branch on the exit code or ESC-with-text would open the typed path.
set +e
out=$(candidates | emit \
  | fzf --print-query --scheme=path --layout=reverse --no-info \
        --prompt='dir> ' \
        --bind "change:reload($0 --list {q})" \
        --bind 'tab:transform-query(echo {}/)' \
        --header='tab descends · enter opens as session · no match? path taken literally')
status=$?
set -e
[ "$status" -ne 0 ] && [ "$status" -ne 1 ] && exit 0

query=$(sed -n 1p <<<"$out")
choice=$(sed -n 2p <<<"$out")
dir=${choice:-$query}
[ -z "$dir" ] && exit 0
dir="${dir/#\~/$HOME}"

if [ ! -d "$dir" ]; then
  tmux display-message "no such directory: $dir"
  exit 0
fi

# tmux rejects '.' and ':' in session names (they're target separators).
name=$(basename "$dir" | tr '.:' '__')
exec "$switcher" "$name" "$dir"
