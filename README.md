# dotfiles

Portable export of my zsh + tmux setup. One command on a fresh Mac.

```bash
git clone <this-repo-url> ~/dotfiles
~/dotfiles/install.sh
# then open a new terminal — zsh4humans bootstraps on first run
```

## What's here

```
dotfiles/
├── install.sh                     # idempotent bootstrap (brew → bun → fnm → copy configs → tpm)
├── Brewfile                       # Homebrew deps for the shell/tmux toolchain
├── bin/                           # PATH helpers (→ ~/bin): db, gclean, gco, gpl, mr, send-to-pane
├── zsh/
│   ├── .zshenv                    # zsh4humans bootstrap entry point
│   ├── .zshrc                     # portable shell config (z4h, PATH, fnm, bun, aliases, ts/h/md)
│   ├── .p10k.zsh                  # Powerlevel10k prompt theme
│   ├── .fzfrc                     # fzf colors/style (→ ~/.fzfrc via FZF_DEFAULT_OPTS_FILE)
│   └── .zshrc.local.example       # machine-specific config template (project aliases, env)
├── config/                        # things under ~/.config + the db-helper config
│   ├── tmux/                      # → ~/.config/tmux (XDG; tmux 3.1+ reads it natively)
│   │   ├── tmux.conf              # prefix C-a, amber theme, browser-like M-keys, TPM plugin list
│   │   ├── projects.local.example # machine-specific tmux session list template
│   │   ├── scripts/               # capture-pane, palettes (repos/git/window/…), cheatsheet …
│   │   └── annotations/           # tmux-annotations plugin, vendored (not via TPM)
│   ├── tmux-palette/              # tmux-palette theme + command palettes (→ ~/.config/tmux-palette)
│   ├── db.conf.example           # `db` helper targets template (→ ~/.config/db.conf)
│   └── pgpass.example             # libpq password-file template (→ ~/.pgpass)
└── claude/
    ├── CLAUDE.md                  # Claude Code global instructions (→ ~/.claude/CLAUDE.md)
    └── skills/                    # Claude Code skills, copied per-skill (→ ~/.claude/skills/<name>)
        ├── map-unknowns/          # four-quadrant unknowns map before starting unfamiliar work
        ├── prd/                   # code-grounded interview → PRD/spec markdown
        └── pane/                  # send input to tmux panes running TUIs (needs bin/send-to-pane)
```

The shell uses [zsh4humans](https://github.com/romkatv/zsh4humans); tmux uses
[TPM](https://github.com/tmux-plugins/tpm). Neither is vendored — they bootstrap
themselves (z4h on first shell start from `.zshenv`/`.zshrc`; TPM via `install.sh`),
so this repo stays small and never goes stale against upstream.

## How install works

`install.sh` is safe to re-run:

1. **Homebrew** — installs it if missing, then `brew bundle` from the `Brewfile`.
2. **bun + Node** — installs `bun` via its official installer (the tmux-palette
   plugin needs it at runtime) and Node `v22.16.0` via `fnm` (the repos' `.nvmrc` pin).
3. **Copies** — `~/.zshrc`, `~/.zshenv`, `~/.p10k.zsh`, `~/.fzfrc`,
   `~/.config/tmux/tmux.conf`, `~/.config/tmux/scripts`,
   `~/.config/tmux/annotations`, `~/bin`,
   `~/.config/tmux-palette`, `~/.claude/CLAUDE.md`, and each skill under
   `~/.claude/skills/` are copied from this repo as plain files (no symlinks —
   the installed configs are independent of the repo and free to drift; re-run
   `install.sh` to refresh). A target that already matches is left alone;
   anything different is moved aside to `*.bak.<timestamp>` first, and leftover
   symlinks from an older install are replaced. Skills are copied individually
   rather than as one `skills/` directory, so skills that exist only on the
   live machine are left alone.
4. **Machine-local files** — copies the `*.example` templates to `~/.zshrc.local`,
   `~/.config/tmux/projects.local`, `~/.config/db.conf`, and `~/.pgpass` (chmod 600)
   only if they don't already exist (never clobbers).
5. **tmux plugins** — clones TPM and runs `install_plugins`.

## Helper scripts (`bin/` → `~/bin`)

`~/bin` is on PATH for both interactive zsh and non-interactive shells (scripts,
Claude Code) — unlike `.zshrc` functions, which z4h skips for non-interactive
shells — so these work everywhere.

| Script | What it does |
|--------|--------------|
| `gco`    | Fuzzy git branch switch. `gco` = fzf picker; `gco <branch>` = direct `git switch`. |
| `gclean` | Prune local branches whose upstream is `[gone]`. Dry-run by default; `-f` deletes; never the current branch. |
| `mr`     | `glab` MR helper for the current branch (open / create `--fill` / passthrough to `glab mr`). |
| `db`     | Secret-free `psql`. `db <target> [args]`, `db --list`. Targets in `~/.config/db.conf`; password read by libpq from `~/.pgpass` — never on argv / in shell history. |

## tmux command palettes (tmux-palette)

[tmux-palette](https://github.com/eduwass/tmux-palette) (a TPM plugin; needs `bun`)
adds command palettes. The three keybind options live in `.tmux.conf`; everything
else is JSON in `config/tmux-palette/` (→ `~/.config/tmux-palette`, which survives
`prefix + U` plugin updates), backed by the `config/tmux/scripts/palette-*.sh` helpers.

| Key | Palette |
|-----|---------|
| `C-Space` | main palette (amber): Lazygit, peek-pane / where's-it-bleeding / repo-status sub-palettes, copy-pane, cheatsheet |
| `M-r` | **Repos** — switch to (or create) a project's session; converges with `ts()` and `M-s` on one session per repo |
| `M-w` | **Windows** — switch to any window across all sessions |

Prefix is **`C-a`**. The fzf pickers on `M-s` (sessions) and `M-e` (windows)
highlight the attached session / current window in amber.

## tmux annotations (vendored)

`config/tmux/annotations/` vendors the tmux-annotations plugin (not via TPM;
`tmux.conf` `run-shell`s it directly). Leave notes on copy-mode selections and
collect them as markdown — useful for handing context to agents. Annotation data
lives in `~/.local/share/tmux-annotations`, outside this repo.

| Key | Action |
|-----|--------|
| copy-mode `i` | annotate the current selection |
| `prefix + a` | toggle the annotations overlay (or click the ✎ status segment) |
| `prefix + A` | copy all annotations as markdown & clear |
| `M-i` | annotate the last-copied buffer (mouse flow: drag-select, then `M-i`) |

## Machine-specific config (not portable by design)

Anything tied to a machine's directories, accounts, or secrets lives in untracked
files, read only if present. `install.sh` seeds them from tracked `*.example`
templates **only if absent** (never clobbers):

| File | Used by | Holds |
|------|---------|-------|
| `~/.zshrc.local` | end of `.zshrc` | project `cd` aliases, env vars, tofu aliases, AWS SSM alias |
| `~/.config/tmux/projects.local` | `list-projects.sh` (→ `ts()`, `M-s`) | the `Name:/path` session list |
| `~/.config/db.conf` | `~/bin/db` | DB targets (`name\|host\|port\|db\|user`) — NON-SECRET |
| `~/.pgpass` | libpq / `~/bin/db` | DB passwords (chmod 600) — never committed |

The tracked `*.example` files keep local-dev targets generic and template every
secret (passwords, prod hostnames), and `claude/CLAUDE.md` carries only generic,
company-agnostic instructions — so the repo holds no credentials or private paths and
is safe to push. The committed `.zshrc` is fully portable: the startup `eval`s for
`pyenv`, `fnm`, `uv`, and `zoxide` are guarded with `command -v`, so a missing tool
degrades gracefully instead of breaking the shell.

## Node

Node comes via [`fnm`](https://github.com/Schniz/fnm) (Homebrew), not nvm.
`install.sh` installs `v22.16.0` and sets it default; `fnm env --use-on-cd` in
`.zshrc` then auto-honors each repo's `.nvmrc` on `cd`. The `fnm` default-version
directory is also put on PATH statically (first), so node and globally-installed
CLIs stay available to non-interactive tools (scripts, Claude Code).

## Updating this repo

This repo is a manual export, not the live source of truth (the live configs aren't
symlinked into it). To re-sync it from the live machine, follow
[`RESYNC-SOP.md`](RESYNC-SOP.md) — a step-by-step procedure written for an automated
assistant, capturing the standing decisions and the live→repo routing.
