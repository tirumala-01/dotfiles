#!/usr/bin/env bash
# Idempotent installer for this dotfiles repo. Safe to re-run.
#
#   git clone <repo-url> ~/dotfiles && ~/dotfiles/install.sh
#
# What it does:
#   1. Installs Homebrew (if missing) and the Brewfile packages.
#   2. Copies the tracked configs into $HOME (backing up anything in the way).
#   3. Creates machine-local files from the *.example templates (never overwrites).
#   4. Installs TPM and the tmux plugins.
# zsh4humans bootstraps itself on the first interactive zsh start (it fetches z4h
# and ohmyzsh), so just open a new terminal afterwards.

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

info() { printf '\033[34m==>\033[0m %s\n' "$*"; }

# --- 1. Homebrew + packages ------------------------------------------------
if ! command -v brew >/dev/null 2>&1; then
  info "Installing Homebrew…"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  for brew_path in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    [[ -x "$brew_path" ]] && eval "$("$brew_path" shellenv)" && break
  done
fi

info "Installing packages from Brewfile…"
brew bundle --file="$DOTFILES_DIR/Brewfile"

# bun — JS runtime needed by the tmux-palette plugin. Not a brew formula, so use
# the official installer (idempotent — skips if ~/.bun/bin/bun already exists).
if [[ ! -x "$HOME/.bun/bin/bun" ]]; then
  info "Installing bun (tmux-palette runtime dependency)…"
  curl -fsSL https://bun.sh/install | bash
fi

# Node via fnm (fnm itself comes from the Brewfile). Pin matches the repos' .nvmrc.
if command -v fnm >/dev/null 2>&1; then
  info "Installing Node v22.16.0 via fnm…"
  fnm install 22.16.0 || true
  fnm default 22.16.0 || true
fi

# --- 2. Copy configs ---------------------------------------------------------
# Copies (not symlinks): the installed files are plain, independent of this
# repo's location, and free to drift — re-run install.sh to refresh them.
copy() {
  local src="$1" dest="$2"
  if [[ -L "$dest" ]]; then
    rm "$dest"    # leftover from an older symlink-based install
    printf '    unlink %s\n' "$dest"
  elif [[ -e "$dest" ]]; then
    if diff -rq "$src" "$dest" >/dev/null 2>&1; then
      printf '    ok    %s\n' "$dest"; return
    fi
    local backup
    backup="$dest.bak.$(date +%Y%m%d%H%M%S)"
    mv "$dest" "$backup"
    printf '    moved %s -> %s\n' "$dest" "$backup"
  fi
  mkdir -p "$(dirname "$dest")"
  cp -Rp "$src" "$dest"
  printf '    copy  %s -> %s\n' "$src" "$dest"
}

info "Copying configs…"
copy "$DOTFILES_DIR/zsh/.zshenv"      "$HOME/.zshenv"
copy "$DOTFILES_DIR/zsh/.zshrc"       "$HOME/.zshrc"
copy "$DOTFILES_DIR/zsh/.p10k.zsh"    "$HOME/.p10k.zsh"
copy "$DOTFILES_DIR/zsh/.fzfrc"       "$HOME/.fzfrc"
# tmux is XDG-based: tmux 3.1+ reads ~/.config/tmux/tmux.conf natively.
copy "$DOTFILES_DIR/config/tmux/tmux.conf" "$HOME/.config/tmux/tmux.conf"
copy "$DOTFILES_DIR/config/tmux/scripts"   "$HOME/.config/tmux/scripts"
# tmux-annotations — vendored plugin (not via TPM), run-shell'd from tmux.conf.
# Its data lives in ~/.local/share/tmux-annotations, untouched by an install.
copy "$DOTFILES_DIR/config/tmux/annotations" "$HOME/.config/tmux/annotations"

copy "$DOTFILES_DIR/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
# Skills are copied one-by-one, not as a whole skills/ dir, so that skills which
# exist only on the live machine survive an install.
copy "$DOTFILES_DIR/claude/skills/map-unknowns" "$HOME/.claude/skills/map-unknowns"
copy "$DOTFILES_DIR/claude/skills/prd"          "$HOME/.claude/skills/prd"
copy "$DOTFILES_DIR/claude/skills/pane"         "$HOME/.claude/skills/pane"

# ~/bin helper scripts (db, gclean, gco, gpl, mr, send-to-pane). On PATH via .zshrc.
copy "$DOTFILES_DIR/bin"                 "$HOME/bin"
# tmux-palette config — survives the plugin's own `prefix + U` updates.
copy "$DOTFILES_DIR/config/tmux-palette" "$HOME/.config/tmux-palette"

# --- 3. Machine-local files (never overwrite) ------------------------------
info "Seeding machine-local files (edit these per machine)…"
seed() {
  local example="$1" dest="$2"
  if [[ -e "$dest" ]]; then
    printf '    keep  %s (already exists)\n' "$dest"
  else
    mkdir -p "$(dirname "$dest")"
    cp "$example" "$dest"
    printf '    new   %s (from %s)\n' "$dest" "$(basename "$example")"
  fi
}
seed "$DOTFILES_DIR/zsh/.zshrc.local.example"      "$HOME/.zshrc.local"
seed "$DOTFILES_DIR/config/tmux/projects.local.example" "$HOME/.config/tmux/projects.local"
seed "$DOTFILES_DIR/config/db.conf.example"  "$HOME/.config/db.conf"
seed "$DOTFILES_DIR/config/pgpass.example"         "$HOME/.pgpass"
chmod 600 "$HOME/.pgpass" 2>/dev/null || true      # libpq requires .pgpass be 0600

# --- 4. tmux plugin manager + plugins --------------------------------------
TPM_DIR="$HOME/.config/tmux/plugins/tpm"
if [[ ! -d "$TPM_DIR" ]]; then
  info "Cloning TPM…"
  git clone https://github.com/tmux-plugins/tpm "$TPM_DIR"
fi
info "Installing tmux plugins…"
"$TPM_DIR/bin/install_plugins" || printf '    (run prefix + I inside tmux if any plugin failed)\n'

cat <<'DONE'

Done.

Next steps:
  1. Open a NEW terminal — zsh4humans bootstraps on first run (fetches z4h and
     ohmyzsh; it may prompt you a few questions the first time).
  2. Node is already installed via fnm (v22.16.0). Reinstall the global CLIs you
     use:  npm i -g pyright typescript typescript-language-server wscat
  3. Edit your machine-local config:  ~/.zshrc.local, ~/.tmux/projects.local,
     ~/.config/db.conf — and add real passwords to ~/.pgpass (chmod 600).
  4. Inside tmux, press  C-a + I  to install tmux plugins (incl. tmux-palette,
     which needs `bun` on PATH — installed for you above).
DONE
