#!/bin/bash
# Capture pane content. Default sink is the clipboard — these are the
# C-a y / C-a Y / C-a S keybindings (tmux.conf). Pass --stdout to print
# instead, which is what makes the script usable from Claude: the clipboard
# is invisible to an agent, stdout is not.
#
# FOR CLAUDE: prefer capture-pane-by-title.sh when you can name the target pane
# (e.g. "server"); reach for this one for the current pane or a known pane_id.
# Always pass --stdout, or the output goes to the clipboard and you can't read
# it. Use list-panes.sh first to see what's running.
#
# Usage: capture-pane.sh [mode] [pane_id] [--stdout]
#   visible  - what's currently visible on screen (default)
#   last-cmd - output of the last command (between the last two prompts)
#   all      - entire scrollback
#
#   --stdout - print to stdout instead of the clipboard (also suppresses the
#              tmux status message). Flags may appear in any position.

mode=""
pane_id=""
to_stdout=false
for arg in "$@"; do
  case "$arg" in
    --stdout) to_stdout=true ;;
    *)
      if   [ -z "$mode"    ]; then mode="$arg"
      elif [ -z "$pane_id" ]; then pane_id="$arg"
      fi
      ;;
  esac
done
mode="${mode:-visible}"

case "$mode" in
  visible)
    output=$(tmux capture-pane ${pane_id:+-t "$pane_id"} -p)
    label="Visible pane content"
    ;;
  last-cmd)
    # Grab the output between the last two shell prompts.
    # p10k/z4h: ❯ at line start (bare prompt or "❯ cmd"), or mid-line when the
    # prompt has left segments (dir/git); oh-my-zsh: ➜; standard: $ # % >
    output=$(tmux capture-pane ${pane_id:+-t "$pane_id"} -p -S -500 | awk '
      /^❯ / || /^❯$/ || / ❯ / || / ❯$/ || / ➜ / || /^\$ / || /^[^ \t].*[\$#%>] $/ {
        if (buf != "") prev = buf
        buf = ""
        collecting = 1
        next
      }
      collecting { buf = buf $0 "\n" }
      END { printf "%s", (prev != "" ? prev : buf) }
    ')
    label="Last command output"
    ;;
  all)
    output=$(tmux capture-pane ${pane_id:+-t "$pane_id"} -p -S -)
    label="Full scrollback"
    ;;
  *)
    echo "Unknown mode: $mode (expected visible|last-cmd|all)" >&2
    exit 1
    ;;
esac

if $to_stdout; then
  printf '%s\n' "$output"
else
  printf '%s' "$output" | pbcopy
  tmux display-message " $label copied to clipboard"
fi
