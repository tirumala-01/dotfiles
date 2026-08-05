# Personal Zsh configuration file. It is strongly recommended to keep all
# shell customization and configuration (including exported environment
# variables such as PATH) in this file or in files sourced from it.
#
# Documentation: https://github.com/romkatv/zsh4humans/blob/v5/README.md.

# Periodic auto-update on Zsh startup: 'ask' or 'no'.
# You can manually run `z4h update` to update everything.
zstyle ':z4h:' auto-update      'yes'
# Ask whether to auto-update this often; has no effect if auto-update is 'no'.
zstyle ':z4h:' auto-update-days '28'

# Keyboard type: 'mac' or 'pc'.
zstyle ':z4h:bindkey' keyboard  'mac'

# Start tmux automatically.
zstyle ':z4h:' start-tmux       no

# Mark up shell's output with semantic information.
zstyle ':z4h:' term-shell-integration 'yes'

# Right-arrow key accepts one character ('partial-accept') from
# command autosuggestions or the whole thing ('accept')?
zstyle ':z4h:autosuggestions' forward-char 'partial-accept'

# Recursively traverse directories when TAB-completing files.
zstyle ':z4h:fzf-complete' recurse-dirs 'false'
zstyle ':z4h:fzf-dir-history' height '60%'

# Enable direnv to automatically source .envrc files.
zstyle ':z4h:direnv'         enable 'yes'
# Show "loading" and "unloading" notifications from direnv.
zstyle ':z4h:direnv:success' notify 'no'

# Enable ('yes') or disable ('no') automatic teleportation of z4h over
# SSH when connecting to these hosts.
# zstyle ':z4h:ssh:example-hostname1'   enable 'yes'
# zstyle ':z4h:ssh:*.example-hostname2' enable 'no'

# Send these files over to the remote host when connecting over SSH to the
# enabled hosts.
# zstyle ':z4h:ssh:*' send-extra-files '~/.nanorc' '~/.env.zsh'
# The default value if none of the overrides above match the hostname.
zstyle ':z4h:ssh:*'                   enable 'yes'

# Clone additional Git repositories from GitHub.
z4h install ohmyzsh/ohmyzsh || return


# Install or update core components (fzf, zsh-autosuggestions, etc.) and
# initialize Zsh. After this point console I/O is unavailable until Zsh
# is fully initialized. Everything that requires user interaction or can
# perform network I/O must be done above. Everything else is best done below.
z4h init || return

# ----------------------------
# PATH (consolidated)
# ----------------------------
export PYENV_ROOT="$HOME/.pyenv"
export PNPM_HOME="$HOME/Library/pnpm"
path=(
  ~/bin
  /opt/homebrew/opt/postgresql@15/bin
  $PYENV_ROOT/shims(N)
  $PYENV_ROOT/bin(N)
  $PNPM_HOME
  "/Applications/Sublime Text.app/Contents/SharedSupport/bin"
  "/Applications/iTerm.app/Contents/Resources/utilities"
  $path
)
fpath=($HOME/.docker/completions $fpath)
fpath=(~/.stripe $fpath)

# ----------------------------
# Version managers & language tools
# (these prepend the active version to PATH, so they live right after the array above)
# ----------------------------
# pyenv — shims are already on PATH via the array above (no `pyenv init --path`
# needed); this only wires up the pyenv shell functions + completions. Guarded.
command -v pyenv >/dev/null && eval "$(pyenv init - zsh)"

# fnm — fast Node version manager (replaces nvm); auto-honors .nvmrc per-project
# on cd. The static default-version dir goes on PATH FIRST as a stable fallback so
# node + global CLIs stay available to non-interactive tools (Claude Code, scripts);
# `fnm env` (after) prepends the active version in interactive shells, so per-project
# switching still wins. Guarded so a machine without fnm degrades gracefully.
if command -v fnm >/dev/null; then
  path=("$HOME/.local/share/fnm/aliases/default/bin" $path)
  eval "$(fnm env --use-on-cd)"
fi

# bun — JS runtime. Required at runtime by the tmux-palette plugin (`bun cli.ts`);
# bun-installed global CLIs also land in $BUN_INSTALL/bin.
export BUN_INSTALL="$HOME/.bun"
path=("$BUN_INSTALL/bin" $path)
[[ -s "$BUN_INSTALL/_bun" ]] && source "$BUN_INSTALL/_bun"   # completions

# ----------------------------
# Environment variables
# ----------------------------
export HOMEBREW_NO_AUTO_UPDATE=1
export HISTSIZE=500000
export SAVEHIST=500000
export DISABLE_OPENCOLLECTIVE=true
export EDITOR='code'
export VISUAL="$EDITOR"
# TERM is owned by the terminal: iTerm2 sets xterm-256color outside tmux,
# tmux sets tmux-256color inside. Never force it here — it breaks terminfo
# for pane programs (undercurl, extended keys).
export COLORTERM=truecolor
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
[[ -t 0 ]] && export GPG_TTY=$(tty)
export PINENTRY_USER_DATA="USE_CURSES=1"

# fzf — base options + a separate rc file (FZF_DEFAULT_OPTS_FILE, fzf >= 0.48)
export FZF_DEFAULT_OPTS="--history=$HOME/.fzf-history"
export FZF_DEFAULT_OPTS_FILE="$HOME/.fzfrc"

# ----------------------------
# History & shell options
# ----------------------------
setopt glob_dots     # no special treatment for file names with a leading dot
setopt no_auto_menu  # require an extra TAB press to open the completion menu
setopt EXTENDED_HISTORY
setopt SHARE_HISTORY
setopt HIST_VERIFY
setopt HIST_IGNORE_SPACE      # prefix command with space to exclude from history
setopt HIST_REDUCE_BLANKS     # trim extra whitespace
setopt HIST_IGNORE_ALL_DUPS   # remove older duplicate when new entry is added
setopt CORRECT
setopt AUTO_CD
setopt INTERACTIVE_COMMENTS
setopt HIST_FIND_NO_DUPS

# ----------------------------
# Key bindings
# ----------------------------
z4h bindkey undo Ctrl+/   Shift+Tab  # undo the last command line change
z4h bindkey redo Option+/            # redo the last undone command line change
z4h bindkey z4h-fzf-history Ctrl+R   # classic fzf history search over ^R

z4h bindkey z4h-cd-back    Shift+Left   # cd into the previous directory
z4h bindkey z4h-cd-forward Shift+Right  # cd into the next directory
z4h bindkey z4h-cd-up      Shift+Up     # cd into the parent directory
z4h bindkey z4h-cd-down    Shift+Down   # cd into a child directory

# ----------------------------
# Functions
# ----------------------------
autoload -Uz zmv
# autoload -Uz compinit
# compinit
# Note: z4h handles compinit internally via -z4h-compinit-impl
# Manual compinit call is unnecessary and overridden by z4h

function md() { [[ $# == 1 ]] && mkdir -p -- "$1" && cd -- "$1" }
compdef _directories md

function h() {
    # check if we passed any parameters
    if [ -z "$*" ]; then
        # if no parameters were passed print entire history
        history 1
    else
        # if words were passed use it as a search
        history 1 | egrep --color=auto "$@"
    fi
}

ts() {
  # Open the tmux Repos palette (same as M-s) — one picker UI everywhere,
  # instead of the old parallel fzf list this function used to build.
  # ~/.config/tmux-palette/palettes/repos.json -> scripts/palette-repos.sh.
  command -v tmux &>/dev/null || { echo "tmux not found"; return 1; }
  local palette="$HOME/.config/tmux/plugins/tmux-palette/bin/tmux-palette.sh"

  if [[ -n "$TMUX" ]]; then
    "$palette" repos
    return
  fi

  # Bare terminal (tmux startup): the palette is a display-popup, which needs
  # an attached client. Boot the server with a Home session if nothing is
  # running, attach to the most recently used session, and pop the palette
  # over it once the client is up (run-shell -b runs after attach completes).
  tmux has-session 2>/dev/null || tmux new-session -d -s "Home" -c "$HOME"
  tmux attach-session \; run-shell -b "$palette repos"
}

# ----------------------------
# Aliases
# ----------------------------
alias openshell="code $HOME/.zshrc"
alias cls='clear'
# alias ll="eza -alh"
# alias ls="eza"
alias lt="eza --tree --level=2"
alias tree='tree -a -I .git'

# docker / docker compose
alias dcl="docker compose logs -f"
alias dcd="docker compose down --remove-orphans; docker image prune -f"
alias drv="docker compose down --remove-orphans -v; docker image prune -f"
alias dcu="docker compose up -d"
alias dcb="docker compose build"
alias dni="docker network inspect"
alias dps="docker ps -a"
alias dbp="docker builder prune -a"

alias trs="tmux kill-server"

# ----------------------------
# Completions & shell integrations
# ----------------------------
command -v uv     >/dev/null && eval "$(uv generate-shell-completion zsh)"
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"
test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"
# source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ----------------------------
# Hooks
# ----------------------------
# When a virtualenv is active (direnv sets VIRTUAL_ENV), guarantee its bin beats pyenv shims on PATH.
autoload -Uz add-zsh-hook
_venv_bin_first() {
  [[ -n $VIRTUAL_ENV && -d $VIRTUAL_ENV/bin && $path[1] != $VIRTUAL_ENV/bin ]] || return
  path=("$VIRTUAL_ENV/bin" ${path:#$VIRTUAL_ENV/bin})
  rehash
}
add-zsh-hook precmd _venv_bin_first

# ----------------------------
# Machine-specific config (project aliases, env, tofu helpers, etc.)
# Not tracked in the dotfiles repo — see zsh/.zshrc.local.example. Sourced last
# so it can override anything above.
# ----------------------------
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
