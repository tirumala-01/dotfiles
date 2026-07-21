# Brewfile — Homebrew packages the zsh + tmux setup depends on.
# Install with:  brew bundle --file=Brewfile   (install.sh does this for you)
#
# Scope is deliberately the shell/tmux toolchain, NOT the full dev environment.
# Uncomment the optional sections if you want the project tooling too.

# --- Prompt, navigation, shell startup ---
brew "fzf"              # fuzzy finder: z4h Ctrl-R, ts(), tmux pickers, FZF_DEFAULT_OPTS
brew "zoxide"           # smarter cd; `zoxide init` runs at every shell startup
brew "eza"              # modern ls; backs the ls / ll / lt aliases
brew "direnv"           # per-directory env; enabled via z4h `:z4h:direnv` (was missing on the source machine)

# --- Language version managers (run at shell startup) ---
brew "pyenv"            # `pyenv init` runs at startup (guarded, but install it)
brew "pyenv-virtualenv" # pyenv plugin present on the source machine
brew "uv"               # `uv generate-shell-completion` runs at startup
brew "fnm"              # node version manager (replaced nvm); .zshrc evals `fnm env --use-on-cd`
# Node itself isn't a brew formula — install.sh installs it via fnm:
#     fnm install 22.16.0 && fnm default 22.16.0   (fnm then honors each repo's .nvmrc on cd)

# --- tmux ---
brew "tmux"
brew "lazygit"          # C-a g popup inside tmux + the tmux-palette "Lazygit" command
# tmux-palette (the M-r / M-w / C-Space command palettes) is a TPM plugin — see
# .tmux.conf — but it needs the `bun` JS runtime at runtime. bun isn't a brew formula;
# install.sh runs bun's official installer (lands in ~/.bun, which .zshrc puts on PATH).

# --- CLI helpers (dependencies of the ~/bin scripts) ---
brew "glab"             # GitLab CLI — backs ~/bin/mr. (Repos use glab, never gh.)
brew "postgresql@15"    # psql client — backs ~/bin/db; also added to PATH by .zshrc

# --- Optional: project tooling referenced by ~/.zshrc.local or PATH ---
# brew "pnpm"                       # PNPM_HOME on PATH
# brew "stripe/stripe-cli/stripe"   # stripe completions (fpath ~/.stripe)
# brew "tofuenv"                    # OpenTofu manager; tpl/tva/tapp aliases live in .zshrc.local

# --- Optional: CLI tools referenced in the repos' CLAUDE.md "Shell tools" sections ---
# brew "git-delta"                  # nicer git diffs (the `delta` pager)
# brew "jq"                         # JSON wrangling
# brew "httpie"                     # human-friendly HTTP client
# brew "ast-grep"                   # structural code search (`sg`)

# --- Optional: GUI apps referenced in PATH / EDITOR ---
# cask "iterm2"                     # terminal + .iterm2_shell_integration.zsh
# cask "sublime-text"               # on PATH
# cask "visual-studio-code"         # EDITOR=code / VISUAL
