#!/bin/bash
# Capture pane content by title (case-insensitive partial match)
#
# FOR CLAUDE: this is the primary way to read output from a process running in
# another tmux pane — dev server, test runner, ssh session, a sibling repo's
# app — instead of asking the user to paste. Prints to stdout (Bash-readable).
# Sibling tools: list-panes.sh (discover what's running), capture-pane.sh
# (current/given pane; needs --stdout). The fzf/clipboard scripts in this dir
# are interactive and human-only — don't call them.
#
# Usage:
#   capture-pane-by-title.sh <title> [mode] [--clip] [--all|-a]
#
# Modes:
#   visible  — what's on screen now (default)
#   last-cmd — output between the last two shell prompts
#   all      — full scrollback
#   tail-N   — last N lines of scrollback (e.g. tail-100)
#
# --clip:     also copy to clipboard (default: stdout only)
# --all / -a: search panes across ALL windows/sessions, not just the
#             current window (pane titles like "server" often live elsewhere)
#
# Title/command matching is case-insensitive partial (substring/regex) and
# works on multi-word titles. Ties are broken by specificity: exact title, then
# a match anchored at the title's start, then a hit anywhere — so `be` finds
# "be (fastapi)" rather than some pane with "…-BE-4" in its title. Flags may
# appear in any order.
#
# Examples:
#   capture-pane-by-title.sh server              # stdout, visible
#   capture-pane-by-title.sh server all --clip   # full scrollback + clipboard
#   capture-pane-by-title.sh tests tail-50       # last 50 lines of test pane
#   capture-pane-by-title.sh server all -a       # search every window

# Parse args positionally but tolerate flags in any order. (The old
# `mode="${2:-visible}"` broke on `<title> --clip` — it treated --clip as the
# mode and fell through to "unknown mode".)
title=""
mode=""
clip=false
all=false
for arg in "$@"; do
  case "$arg" in
    --clip)   clip=true ;;
    --all|-a) all=true ;;
    *)
      if   [ -z "$title" ]; then title="$arg"
      elif [ -z "$mode"  ]; then mode="$arg"
      fi
      ;;
  esac
done
mode="${mode:-visible}"

# Scope: current window by default, or every window/session with --all.
# pane_id (%N) is unique across the whole server, so capture-pane -t "%N"
# reaches a pane in any window once we've found it.
scope=""
$all && scope="-a"

# Human-readable pane listing for usage/error output (shows where each lives)
list_fmt='  #{session_name}:#{window_index}.#{pane_index} [#{pane_title}] (#{pane_current_command}) #{pane_id}'

if [ -z "$title" ]; then
  echo "Usage: capture-pane-by-title.sh <title> [visible|last-cmd|all|tail-N] [--clip] [--all|-a]" >&2
  echo "" >&2
  echo "Available panes:" >&2
  tmux list-panes $scope -F "$list_fmt" >&2
  exit 1
fi

# Match the FULL title (not just its first word) and use tolower() for portable
# case-insensitivity — BSD awk (macOS default) ignores IGNORECASE, so an earlier
# version was effectively case-sensitive and could only match single-word titles.
#
# Candidates are RANKED rather than first-hit-wins: plain substring order handed
# `be` a pane titled "Investigate Sentry issue PROJECT-BE-4" instead of
# the dev server's "be (fastapi)". Exact title beats a match anchored at the
# start of the title, which beats a substring/regex hit anywhere.
match_pane() {
  tmux list-panes $scope -F "#{pane_id}|$1" \
    | awk -F'|' -v t="$title" '
        BEGIN { lt = tolower(t) }
        {
          lc = tolower($2)
          if (lc == lt)                    { print "1|" $1; next }
          if (lc ~ "^" lt "([^a-z0-9]|$)") { print "2|" $1; next }
          if (lc ~ lt)                     { print "3|" $1 }
        }' \
    | sort -s -t'|' -k1,1n | head -1 | cut -d'|' -f2
}

target=$(match_pane '#{pane_title}')

# Fallback: match against current command if title didn't match
if [ -z "$target" ]; then
  target=$(match_pane '#{pane_current_command}')
fi

if [ -z "$target" ]; then
  echo "No pane matching '$title'. Available panes:" >&2
  tmux list-panes $scope -F "$list_fmt" >&2
  exit 1
fi

output=""
case "$mode" in
  visible)
    output=$(tmux capture-pane -t "$target" -p)
    ;;
  all)
    output=$(tmux capture-pane -t "$target" -p -S -)
    ;;
  tail-*)
    lines="${mode#tail-}"
    output=$(tmux capture-pane -t "$target" -p -S -"$lines")
    ;;
  last-cmd)
    output=$(tmux capture-pane -t "$target" -p -S -500 | awk '
      /^❯ / || /^❯$/ || / ❯ / || / ❯$/ || / ➜ / || /^\$ / || /^[^ \t].*[\$#%>] $/ {
        if (buf != "") prev = buf
        buf = ""
        collecting = 1
        next
      }
      collecting { buf = buf $0 "\n" }
      END { printf "%s", (prev != "" ? prev : buf) }
    ')
    ;;
  *)
    echo "Unknown mode: $mode" >&2
    exit 1
    ;;
esac

printf '%s\n' "$output"
$clip && printf '%s' "$output" | pbcopy
