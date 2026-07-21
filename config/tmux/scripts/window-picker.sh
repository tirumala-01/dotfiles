#!/usr/bin/env bash
# Window picker: switch to any window across all sessions via fzf.
# The active window of the attached session is highlighted amber.

AMBER=$'\033[38;2;249;156;0m'   # #f99c00
RESET=$'\033[0m'

# Build display lines as "target<TAB>window-name"; tab-separating the target
# token from the (possibly space-containing) name keeps `cut -f1` reliable.
# Active window of the attached session is wrapped in amber — fzf --ansi strips
# the codes from the selection, so cut -f1 still yields a clean target.
entries=()
while IFS=$'\t' read -r wactive sattached target wname; do
  line="$target"$'\t'"$wname"
  if [[ "$wactive" == "1" && "$sattached" == "1" ]]; then
    entries+=("${AMBER}► ${line}${RESET}")
  else
    entries+=("  $line")
  fi
done < <(tmux list-windows -a -F '#{window_active}'$'\t''#{session_attached}'$'\t''#S:#I'$'\t''#W' 2>/dev/null)

target=$(printf '%s\n' "${entries[@]}" \
  | fzf --ansi --bind one:accept \
  --border=rounded --border-label=" Switch Window " \
  --list-label=' Windows ' \
  --border-label-pos=3 \
  | cut -f1)
[ -z "$target" ] && exit 0

# target is now "Session Name:index"
tmux switch-client -t "${target%%:*}"
tmux select-window -t "$target"
´