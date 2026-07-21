#!/usr/bin/env bash
# Setup menu — single source of truth, shared by `prefix d` and the
# status-left  menu-button click. $1/$2 = display-menu -x/-y (default C C).
tmux display-menu -T "#[align=centre]  Setup" -x "${1:-C}" -y "${2:-C}" \
  "  .zshrc"        z  "display-popup -E 'code ~/.zshrc'" \
  "  .tmux.conf"    t  "display-popup -E 'code ~/.config/tmux/tmux.conf'" \
  "  .tmux"        s  "display-popup -E 'code ~/.config/tmux'" \
  "  .claude"      c  "display-popup -E 'code ~/.claude'" \
  "  .config"      d  "display-popup -E 'code ~/.config'" \
  "  Exit"          q  ""
