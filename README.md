# My dotfiles

Personal dotfiles managed with GNU Stow and the `dot` CLI in this repo.

## Requirements

- Git
- macOS: `dot init` installs [Homebrew](https://brew.sh/) if needed, then `brew bundle` (includes GNU Stow)

## Quick start

```bash
git clone git@github.com:bishalr0y/dotfiles.git ~/dotfiles
cd ~/dotfiles
chmod +x dot
./dot init
./dot link
```

## Commands

Run `dot help` or `dot package help` in the repo for the full CLI reference.

| Command | What it does |
|---------|----------------|
| `dot init` | Homebrew, Brewfile, stow, Bun, Vite+, fonts, SSH, Rex, Scroll Reverser, pi |
| `dot init --skip-ssh` / `--skip-font` / `--headless` | Skip SSH, fonts, or both (headless) |
| `dot update` | `git pull`, Homebrew upgrade, Brewfile gap-fill, cleanup, stow, Vite+ Node, Rex (incl. agent skill), pi; **warns** if brew/cask is installed but not in Brewfile |
| `dot stow` / `check` / `--adopt` | Stow `home/` → `~` |
| `dot gen-ssh-key [email]` | Create `~/.ssh/id_ed25519` |
| `dot rex apply` / `reload` | Local Rex UI or Lua only (see below) |
| `dot package …` | Keep this Mac and the Brewfile matching — see below |
| `dot doctor` | Tools, bundle, Rex drift, symlinks |
| `dot link` / `unlink` | Symlink to `/usr/local/bin` or `~/.local/bin` |
| `dot completions` | Zsh tab completion (`home/.config/zsh/completions/_dot` via stow) |

### Zsh completions

After `dot stow`, `~/.config/zsh/completions/_dot` provides tab completion for `dot` and `dot package …`. `.zshrc` adds that directory to `fpath` and runs `compinit`. Reload with `exec zsh` or `dot completions` for hints.

### Homebrew & Brewfile

`Brewfile` in the repo lists what this Mac should have. `dot update` installs anything it adds; nothing writes to it unless you ask.

```bash
dot package                   # show what doesn't match
dot package sync              # install what's missing, then offer to add extras to the Brewfile
dot package add <name>        # install one and add it (brew or cask, detected)
dot package remove <name>     # uninstall one and drop it
```

After a plain `brew install`, `dot update` warns that the package is not in the Brewfile; run `dot package sync` and answer `y` to record it. `--yes` skips the question.

### Daily workflow

```text
Routine:     dot update
Brew drift:  dot package sync   (after update warns)
Rex UI/font: dot stow && dot rex apply   → Cmd+Q Rex
Rex Lua:     dot rex reload
```

### Rex font / UI settings

Edit `home/.config/rex/macos-defaults.conf`, then:

```bash
dot stow && dot rex apply
```

Quit Rex fully (Cmd+Q) and reopen. `rex config reload` does **not** apply font/UI prefs.

### Scroll Reverser

[Scroll Reverser](https://pilotmoon.com/scrollreverser/) is a separate macOS app (cask in Brewfile). `dot init` / `dot update` configure its prefs; grant Accessibility when prompted.

### Private fonts

Add one `git@github.com:…` URL per line in `fonts/sources.txt`. You need:

- SSH access to each private repo (same key as dotfiles / `dot gen-ssh-key`)
- Font files (`.otf` / `.ttf`) inside those repos

Skip with `dot init --skip-font` or `--headless`.

### Pi (Vite+ only)

`dot init` installs [Vite+](https://vite.plus), Node runtimes (`vp env install lts/latest`), and `vp install -g @earendil-works/pi-coding-agent`. Shell PATH comes from `home/.config/zsh/conf.d/vite-plus.zsh` (stowed, like Dillon’s `vite-plus.fish`).

Vite+ runtime files under `~/.config/vite-plus/` are gitignored (installer-owned). Do **not** install pi via Homebrew npm. `dot update` runs `pi update --all` when `pi` resolves under a `vite-plus` install dir.

**Migrating from brew pi:** `npm uninstall -g @earendil-works/pi-coding-agent`, then `dot stow && dot update`.

### Claude Code

`claude-code@latest` cask in Brewfile. Upgrades with `dot update`. Policy in `home/.claude/settings.json` (stowed); login and sessions stay local (`home/.claude.json` and most of `~/.claude/` are gitignored).

Shared skills: `home/.agents/skills/`. The `rex` skill is written by `rex skill setup` (run by `dot init` and `dot update`) into both `home/.agents/skills/rex` (tracked, used by pi) and `~/.claude/skills/rex` (untracked). It is a stub that defers to the installed Rex CLI, so it needs no manual syncing.

First run: `claude auth login` (check with `claude auth status`).

**In pi:** [pi-claude-cli](https://github.com/dmmulroy/pi-claude-cli) is listed in `home/.pi/agent/settings.json`, so pi installs it on first start (or run `pi install git:github.com/dmmulroy/pi-claude-cli`). It uses the Claude login above. In pi, pick a model under `pi-claude-cli` with `/model`, and check it with `/pi-claude-cli-status`. Don't accept its `claude update` prompt — Homebrew owns updates (`dot update`); `autoUpdatesChannel: stable` keeps its version check matched to the stable cask.

**Pi web search:** [pi-web-tools](https://github.com/dmmulroy/pi-web-tools) is in `settings.json`. Put `export EXA_API_KEY="…"` in untracked `~/.zshrc.local` (create it yourself; `dot init` warns if it's missing). `home/.zshrc` sources it and builds `PI_WEB_TOOLS_EXA_ENDPOINT` from the key. Start pi from a new shell after setting it (`/reload` doesn't pick up env vars).

## Stow layout

```bash
stow -R -d ~/dotfiles -t ~ home
```

Same as `dot stow`. Edit files under `home/` in the repo, not only under `~`.

### Stow conflicts

```bash
dot stow check
```

Back up and remove conflicting paths under `~`, or once: `dot stow --adopt`.