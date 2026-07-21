#!/usr/bin/env bash
# Emits a tmux-palette JSON array — one item per project (via list-projects.sh),
# annotated with LIVE git state so the colored dot is the answer at a glance:
#   green  = clean and in sync          amber = uncommitted changes
#   purple = ahead/behind upstream      grey  = not a git repo
# The description carries branch + a one-line summary ("main · 3 changed · ↑2").
# Selecting a repo opens lazygit scoped to it in a popup, so you act on the dirty
# state without leaving your current session. Use it as a "did I leave anything
# uncommitted across all six repos?" audit before you context-switch or stop.
# Wired by ~/.config/tmux-palette/palettes/repo-status.json.
set -euo pipefail

items=()
while IFS=: read -r name path; do
  [ -z "$name" ] && continue
  path="${path/#\~/$HOME}"

  if [ ! -d "$path/.git" ]; then
    icon=""; color="#ff6568"; desc="not a git repo"
  else
    branch=$(git -C "$path" rev-parse --abbrev-ref HEAD 2>/dev/null || echo '?')
    dirty=$(git -C "$path" status --porcelain 2>/dev/null | grep -c . || true)
    ahead=0; behind=0
    if git -C "$path" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
      counts=$(git -C "$path" rev-list --left-right --count '@{u}...HEAD' 2>/dev/null || printf '0\t0')
      behind=$(printf '%s' "$counts" | cut -f1)
      ahead=$(printf '%s' "$counts" | cut -f2)
    fi

    sync=""
    if [ "$ahead" -gt 0 ] || [ "$behind" -gt 0 ]; then sync=" · ↑$ahead ↓$behind"; fi

    if [ "$dirty" -gt 0 ]; then
      icon=""; color="#7ddce4"; desc="$branch · $dirty changed$sync"
    elif [ -n "$sync" ]; then
      icon=""; color="#c4a7e7"; desc="$branch · clean$sync"
    else
      icon=""; color="#7ebe63"; desc="$branch · clean"
    fi
  fi

  items+=("$(jq -nc \
    --arg icon "$icon" --arg color "$color" --arg title "$name" \
    --arg desc "$desc" --arg path "$path" \
    '{icon:$icon, iconColor:$color, title:$title, description:$desc,
      action:{popup:("lazygit --path " + ($path|@sh))}}')")
done < <("$HOME/.config/tmux/scripts/list-projects.sh")

printf '%s\n' "${items[@]}" | jq -sc '.'
