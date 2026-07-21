#!/usr/bin/env bash
# A curated map of THIS config's keybindings + features — the stuff that's easy
# to forget. Bound to `C-a ?` (display-popup) and available as "Tmux Cheatsheet"
# in the command palette. Self-pages through less when stdout is a tty (so it
# scrolls in the popup); prints plain when piped.
#
# Keep in sync with tmux.conf by hand — this is a hand-picked reference, not a
# dump of `tmux list-keys`. Key color encodes how to press it:
#   green  = no prefix (press directly)      amber = after the C-a prefix
#   cyan   = typed in the shell, not a key
#
# Glyphs are Nerd Font (PUA), built with printf from explicit UTF-8 bytes so they
# survive edits regardless of this file's encoding.
set -euo pipefail

R=$(printf   '\x1b[0m')
B=$(printf   '\x1b[1m')
HEAD=$(printf '\x1b[1m\x1b[38;2;249;156;0m')   # bold amber
AMB=$(printf  '\x1b[38;2;252;187;0m')          # prefix keys
GRN=$(printf  '\x1b[38;2;126;190;99m')         # no-prefix keys
MUT=$(printf  '\x1b[38;2;161;161;161m')        # descriptions
DIM=$(printf  '\x1b[38;2;110;110;110m')        # sub-notes
CYN=$(printf  '\x1b[38;2;125;220;228m')        # shell commands

I_BOLT=$(printf  '\xef\x83\xa7')   # U+F0E7  palettes
I_GRID=$(printf  '\xef\x80\x89')   # U+F009  sessions
I_WIN=$(printf   '\xef\x8b\x90')   # U+F2D0  windows
I_COLS=$(printf  '\xef\x83\x9b')   # U+F0DB  panes
I_FIND=$(printf  '\xef\x80\x82')   # U+F002  find / copy mode
I_COPY=$(printf  '\xef\x83\x85')   # U+F0C5  capture
I_COG=$(printf   '\xef\x80\x93')   # U+F013  tools
I_PLUG=$(printf  '\xef\x87\xa6')   # U+F1E6  logging
I_MOUSE=$(printf '\xef\x89\x85')   # U+F245  mouse
I_INFO=$(printf  '\xef\x81\x9a')   # U+F05A  status legend
I_GEARS=$(printf '\xef\x82\x85')   # U+F085  under the hood
I_STAR=$(printf  '\xef\x80\x85')   # U+F005  header
I_MENU=$(printf  '\xef\x83\x89')   # U+F0C9  status-left button (matches status bar)

sec()  { printf '\n %s%s  %s%s\n' "$HEAD" "$1" "$2" "$R"; }         # glyph, title
np()   { printf '   %s%-13s%s %s%b%s\n' "$GRN" "$1" "$R" "$MUT" "$2" "$R"; }
pk()   { printf '   %s%-13s%s %s%b%s\n' "$AMB" "$1" "$R" "$MUT" "$2" "$R"; }
sh_()  { printf '   %s%-13s%s %s%b%s\n' "$CYN" "$1" "$R" "$MUT" "$2" "$R"; }
note() { printf '   %s%b%s\n' "$DIM" "$1" "$R"; }

render() {
printf '\n %s%s TMUX CHEATSHEET%s   %sprefix %sC-a%s\n' "$B$HEAD" "$I_STAR" "$R" "$DIM" "$CYN" "$R"
printf ' %skeys: %sgreen%s = no prefix   %samber%s = after C-a   %scyan%s = shell%s\n' \
  "$DIM" "$GRN" "$DIM" "$AMB" "$DIM" "$CYN" "$DIM" "$R"

sec "$I_BOLT" "PALETTES   fuzzy launchers"
np  "C-Space"   "Command palette — everything, searchable"
np  "M-s"       "Repos — jump to / create a project session"
np  "M-e"       "Windows — any window, all sessions (grouped)"
np  "C-Right"   "Find Pane — jump to a pane by content"
np  "M-m"       "Move Pane — restitch panes across windows"
np  "M-g"       "Git — branches / pull / ff / cleanup  ${DIM}(pane's repo)${MUT}"

sec "$I_GRID" "SESSIONS"
np  "M-s"        "Repos palette — pick / create a session"
np  "M-n"        "New named session"
np  "M-q"        "Kill session  ${DIM}(drops into another — never detaches)${MUT}"
pk  "C-a \$"      "Rename session"
pk  "C-a L"      "Toggle last two sessions  ${DIM}(session-level M-\`)${MUT}"
sh_ "ts"         "Repos palette from the shell  ${DIM}(attaches if needed)${MUT}"
sh_ "trs"        "Kill the tmux server"
note "detach: run ${MUT}tmux detach${DIM}   (C-a d is the Setup menu)"

sec "$I_WIN" "WINDOWS   browser-tab style"
np  "M-t"        "New window  ${DIM}(keeps cwd — doubles as duplicate-tab)${MUT}"
np  "M-1..8"     "Jump to window N"
np  "M-9"        "Jump to last window"
np  "M-\`"        "Toggle last two windows  ${DIM}(Cmd+Tab-style)${MUT}"
np  "M-, / M-."  "Previous / next window"
np  "M-< / M->"  "Move window left / right"
np  "M-w"        "Kill window"
pk  "C-a c"      "New window  ${DIM}(prefix twin of M-t)${MUT}"
pk  "C-a ,"      "Rename window"
pk  "C-a '"      "Jump to window by typed index"
pk  "C-a f"      "Find window by name/content"
note "tabs auto-rename to the pane's cwd basename"
note "shadowed zsh widgets: ${AMB}C-a M-. , < > /${DIM} type the key literally"

sec "$I_COLS" "PANES"
np  "M-d / M-D"  "Split right / down  ${DIM}(keeps cwd)${MUT}"
pk  "C-a | / -"  "Split right / down  ${DIM}(prefix twins)${MUT}"
pk  "C-a h j k l" "Focus pane  ←  ↓  ↑  →"
np  "M-S-Arrows" "Focus pane ←↓↑→, no prefix"
np  "M-z"        "Zoom / unzoom (maximize)  ${DIM}(also C-a z)${MUT}"
np  "M-x"        "Kill pane"
np  "M-r"        "Respawn pane  ${DIM}(reload a stuck/dead command)${MUT}"
pk  "C-a q"      "Show pane numbers — press one to jump"
pk  "C-a { / }"  "Swap pane with previous / next"
pk  "C-a B"      "Break pane into its own window"
pk  "C-a M-j"    "Join a pane in from another window"
pk  "C-a ."      "Rename pane title"
note "active pane: amber border + bright text; others dimmed"

sec "$I_FIND" "FIND & COPY MODE   vi keys"
np  "M-/"        "Find in scrollback  ${DIM}(incremental, from anywhere)${MUT}"
pk  "C-a ["      "Enter copy mode  ${DIM}(scroll / select)${MUT}"
pk  "C-a ]"      "Paste tmux buffer"
np  "v"          "Begin selection"
np  "C-v"        "Rectangle-select toggle"
np  "y"          "Yank selection → clipboard"
np  "/  ?"       "Search forward / back  ${DIM}(n / N = next / prev)${MUT}"
np  "q"          "Exit copy mode"

sec "$I_COPY" "CAPTURE & COPY   → system clipboard"
pk  "C-a y"     "Copy visible pane"
pk  "C-a Y"     "Copy last command's output"
pk  "C-a C-y"   "Pane picker (fzf + preview), then copy"
pk  "C-a S"     "Copy full scrollback"

sec "$I_COG" "TOOLS & POPUPS"
pk  "C-a g"      "lazygit  ${DIM}(popup, at cwd)${MUT}"
pk  "C-a t"      "Terminal popup  ${DIM}(at cwd)${MUT}"
pk  "C-a d"      "Setup menu — edit zshrc/tmux/claude/config in code"
pk  "C-a /"      "Describe a key — press any chord, see its binding"
pk  "C-a M-p"    "Save full pane history to a file"

printf '\n'
}

if [ -t 1 ] && command -v less >/dev/null 2>&1; then
  # less ≥632 prints private-use-area chars as "<U+F005>" tags unless told
  # they're printable. Nerd Font glyphs live in the BMP PUA (E000–F8FF) and
  # plane-15 PUA-A (F0000+); :p marks both as printable, width 1.
  render | LESS=-R LESSUTFCHARDEF='E000-F8FF:p,F0000-FFFFD:p' less
else
  render
fi
