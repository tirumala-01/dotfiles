#!/usr/bin/env bash
# Session picker: switch to existing sessions or create new ones from project dirs.
# Project list comes from the single source of truth shared with ts() in ~/.zshrc:
#   ~/.config/tmux/scripts/list-projects.sh  (which reads ~/.config/tmux/projects.local)
# Edit projects there, not here.

# -- Project directories to always offer (single source) ----------------
PROJECTS=()
while IFS= read -r _line; do
  [ -n "$_line" ] && PROJECTS+=("$_line")
done < <("$(dirname "$0")/list-projects.sh")

# -- Build fzf list -----------------------------------------------------
entries=()

# Attached sessions get an amber ► highlight; create-entries (◦) are dimmed.
# fzf --ansi strips these codes from the selection, so the marker-based parsing
# below (sed strip / ◦ detection) still operates on clean text.
AMBER=$'\033[38;2;249;156;0m'   # #f99c00
DIM=$'\033[38;2;161;161;161m'   # #a1a1a1 (muted)
RESET=$'\033[0m'

# Existing sessions — also collect their start directories for dedup
covered_dirs=""
while IFS=$'\t' read -r attached name session_path; do
  if [[ "$attached" == "1" ]]; then
    entries+=("${AMBER}► ${name}${RESET}")
  else
    entries+=("  ${name}")
  fi
  [[ -n "$session_path" ]] && covered_dirs+="${session_path}"$'\n'
done < <(tmux list-sessions -F '#{session_attached}'$'\t''#{session_name}'$'\t''#{session_path}' 2>/dev/null)

# Project dirs that don't already have a session pointing at them
for entry in "${PROJECTS[@]}"; do
  name="${entry%%:*}"
  dir="${entry##*:}"
  resolved=$(cd "$dir" 2>/dev/null && pwd -P)
  [[ -z "$resolved" ]] && continue   # dir missing; skip explicitly

  if ! tmux has-session -t "=$name" 2>/dev/null \
  && ! echo "$covered_dirs" | grep -qxF "$dir" \
  && ! echo "$covered_dirs" | grep -qxF "$resolved"; then
    entries+=("${DIM}◦ $name${RESET}")
    # entries+=("◦ $name")
  fi
done

# -- Pick ----------------------------------------------------------------
choice=$(printf '%s\n' "${entries[@]}" | \
fzf --ansi --bind one:accept \
  --border=rounded --border-label=" Switch / Create Session " \
  --border-label-pos=3 --list-label=' Sessions ')
[ -z "$choice" ] && exit 0

# Strip prefix markers
clean=$(echo "$choice" | sed 's/^[►◦ ]*//')

# -- Create session if it was a "◦" entry --------------------------------
if [[ "$choice" == "◦"* ]]; then
  for entry in "${PROJECTS[@]}"; do
    name="${entry%%:*}"
    dir="${entry##*:}"
    if [[ "$name" == "$clean" ]]; then
      tmux new-session -d -s "$clean" -c "$dir"
      break
    fi
  done
fi

tmux switch-client -t "$clean"
