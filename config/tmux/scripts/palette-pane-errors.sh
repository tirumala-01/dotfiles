#!/usr/bin/env bash
# Emits a tmux-palette JSON array of ONLY the panes currently showing an error
# in their visible output, across all sessions — triage by symptom, not by
# identity. The last matching line becomes each item's description, so you see
# WHAT broke before you jump. Selecting one switches to that exact pane. If
# nothing is bleeding you get an "all clear" empty state.
# Wired by ~/.config/tmux-palette/palettes/pane-errors.json.
#
# PATTERN is deliberately case-sensitive on all-caps tokens (ERROR/FAILED) plus
# a few colon-anchored forms (Error:/error:) so ordinary prose containing the
# word "error" doesn't trip it. Tune it to your stacks' log vocabulary.
set -euo pipefail

PATTERN='Traceback|Exception|ERROR|CRITICAL|FAILED|FAILURE|panic:|Error:|error:|✗|✖'

items=()
while IFS=$'\t' read -r id sess winidx win cmd; do
  match=$(tmux capture-pane -p -t "$id" -S -200 2>/dev/null \
          | grep -aE "$PATTERN" | tail -1 || true)
  [ -z "$match" ] && continue
  match=$(printf '%s' "$match" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//' | cut -c1-90)

  items+=("$(jq -nc \
    --arg title "$sess ▸ $win · $cmd" --arg desc "$match" \
    --arg sess "$sess" --arg tgt "$sess:$winidx" --arg id "$id" \
    '{icon:"", iconColor:"#cc3322", title:$title, description:$desc,
      action:{shell:("tmux switch-client -t " + ($sess|@sh)
                     + "; tmux select-window -t " + ($tgt|@sh)
                     + "; tmux select-pane -t " + ($id|@sh))}}')")
done < <(tmux list-panes -a -F '#{pane_id}'$'\t''#S'$'\t''#I'$'\t''#W'$'\t''#{pane_current_command}')

if [ ${#items[@]} -eq 0 ]; then
  echo '[]'
else
  printf '%s\n' "${items[@]}" | jq -sc '.'
fi
