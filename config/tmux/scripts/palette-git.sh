#!/usr/bin/env bash
# Emits a tmux-palette JSON array for the GIT palette (M-g): branch switching
# plus the ~/bin git helpers (gco / gpl / gclean), all scoped to the repo of
# the pane UNDER the palette (pane_current_path, resolved at open time —
# override with PALETTE_GIT_PATH for testing).
#
# Rows:
#   local branches (by recency)   → switch via gco; current branch leads with ✓
#   remote-only branches (dimmed) → gco creates the tracking branch
#   action rows                   → gpl / gpl -p / gclean inside a popup;
#     the popup bodies live in THIS script behind --run so the palette JSON
#     only ever quotes "<self> --run <mode> <path>" (one nesting level).
#
# Style follows palette-repos.sh: truecolor FG only (never emit a reset or bg
# code — it kills the row background), glyphs from explicit UTF-8 bytes,
# repo path stashed in category for fuzzy search.
set -euo pipefail

self="$HOME/.config/tmux/scripts/palette-git.sh"

# ---------- run mode: popup bodies for the action rows ----------
if [ "${1:-}" = "--run" ]; then
  mode=$2; dir=$3
  cd "$dir"
  case "$mode" in
    pull) "$HOME/bin/gpl" || true ;;
    ff)   "$HOME/bin/gpl" -p || true ;;
    clean)
      out=$("$HOME/bin/gclean" 2>&1) || true
      printf '%s\n' "$out"
      if ! printf '%s' "$out" | grep -q 'nothing to prune'; then
        printf '\nDelete these? [y/N] '
        read -r -n1 a || a=""
        echo
        if [ "$a" = "y" ]; then "$HOME/bin/gclean" -f || true; fi
      fi
      ;;
  esac
  printf '\n— press any key to close —'
  read -r -n1 -s || true
  exit 0
fi

path="${PALETTE_GIT_PATH:-$(tmux display-message -p '#{pane_current_path}')}"

G_BRANCH=$(printf '\xee\x82\xa0')   # U+E0A0  branch
G_CHECK=$(printf  '\xef\x80\x8c')   # U+F00C  check    (current branch)
G_CLOUD=$(printf  '\xef\x83\x82')   # U+F0C2  cloud    (remote-only branch)
G_PULL=$(printf   '\xef\x83\xad')   # U+F0ED  cloud-dl (pull)
G_FF=$(printf     '\xef\x81\x90')   # U+F050  fast-forward
G_TRASH=$(printf  '\xef\x87\xb8')   # U+F1F8  trash    (gclean)
G_WARN=$(printf   '\xef\x81\xb1')   # U+F071  warning

C_GREEN=$(printf  '\x1b[38;2;126;190;99m')
C_AMBER=$(printf  '\x1b[38;2;249;156;0m')
C_CYAN=$(printf   '\x1b[38;2;125;220;228m')
C_MUTED=$(printf  '\x1b[38;2;161;161;161m')
C_DIM=$(printf    '\x1b[38;2;110;110;110m')

if ! git -C "$path" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  jq -nc --arg icon "$G_WARN" --arg desc "${C_DIM}${path} is not a git repository${C_MUTED}" \
    '[{icon:$icon, iconColor:"#f99c00", title:"Not a git repo", description:$desc,
       action:{tmux:"display-message \"palette-git: not a git repo\""}}]'
  exit 0
fi

current=$(git -C "$path" symbolic-ref --short -q HEAD || true)
items=()

row() {  # $1=icon $2=iconColor $3=title $4=desc $5=shell-action
  items+=("$(jq -nc \
    --arg icon "$1" --arg color "$2" --arg title "$3" \
    --arg desc "$4" --arg cat "$path" --arg act "$5" \
    '{icon:$icon, iconColor:$color, title:$title, description:$desc,
      category:$cat, action:{shell:$act}}')")
}

# Local branches, current first, rest by recency. Switch via gco so the
# "create tracking branch if switch fails" fallback applies everywhere.
while IFS=$'\t' read -r br track date subj; do
  [ -z "$br" ] && continue
  subj=${subj:0:48}
  if [ "$br" = "$current" ]; then
    desc="${C_GREEN}${G_CHECK} current${C_MUTED}"
  else
    desc="${C_DIM}${date}${C_MUTED}"
  fi
  [ -n "$track" ] && desc="${desc}  ${C_AMBER}${track}${C_MUTED}"
  desc="${desc}  ${C_DIM}${subj}${C_MUTED}"
  act="cd $(printf '%q' "$path") && $HOME/bin/gco $(printf '%q' "$br") && tmux display-message $(printf '%q' " ${G_BRANCH} ${br}")"
  row "$G_BRANCH" "$([ "$br" = "$current" ] && echo '#7ebe63' || echo '#fcbb00')" "$br" "$desc" "$act"
done < <(git -C "$path" for-each-ref refs/heads \
  --sort=-committerdate \
  --format='%(refname:short)	%(upstream:track)	%(committerdate:relative)	%(contents:subject)' \
  | awk -F'\t' -v cur="$current" '$1==cur{print; next} {rest=rest $0 "\n"} END{printf "%s", rest}')

# Remote-only branches (no local counterpart) — dimmed; gco creates + tracks.
while IFS=$'\t' read -r br date subj; do
  [ -z "$br" ] && continue
  git -C "$path" show-ref --verify -q "refs/heads/$br" && continue
  desc="${C_DIM}remote only · ${date}  ${subj:0:44}${C_MUTED}"
  act="cd $(printf '%q' "$path") && $HOME/bin/gco $(printf '%q' "$br") && tmux display-message $(printf '%q' " ${G_BRANCH} ${br}")"
  row "$G_CLOUD" "#6e6e6e" "$br" "$desc" "$act"
done < <(git -C "$path" for-each-ref refs/remotes/origin \
  --sort=-committerdate \
  --format='%(refname:short)	%(committerdate:relative)	%(contents:subject)' \
  | sed 's#^origin/##' | awk -F'\t' '$1!="HEAD"' || true)

# Action rows — popups running this script's --run modes.
popup_act() {  # $1=mode -> tmux display-popup command string for the dispatcher
  printf 'tmux display-popup -E -w 80 -h 24 %q' "$self --run $1 $(printf '%q' "$path")"
}
items+=("$(jq -nc --arg icon "$G_PULL" --arg cat "$path" \
  --arg desc "${C_DIM}gpl — rebase + autostash${C_MUTED}" --arg act "$(popup_act pull)" \
  '{icon:$icon, iconColor:"#61dafb", title:"Pull current branch", description:$desc, category:$cat, action:{shell:$act}}')")
items+=("$(jq -nc --arg icon "$G_FF" --arg cat "$path" \
  --arg desc "${C_DIM}gpl -p — update stage/main without switching${C_MUTED}" --arg act "$(popup_act ff)" \
  '{icon:$icon, iconColor:"#61dafb", title:"Fast-forward a branch…", description:$desc, category:$cat, action:{shell:$act}}')")
items+=("$(jq -nc --arg icon "$G_TRASH" --arg cat "$path" \
  --arg desc "${C_DIM}gclean — dry-run first, y to delete${C_MUTED}" --arg act "$(popup_act clean)" \
  '{icon:$icon, iconColor:"#f99c00", title:"Clean merged branches", description:$desc, category:$cat, action:{shell:$act}}')")

printf '%s\n' "${items[@]}" | jq -sc '.'
