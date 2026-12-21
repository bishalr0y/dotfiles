# My dotfiles

Personal dotfiles managed with GNU Stow and the `dot` CLI in this repo.

## Requirements

- Git
- macOS: `dot init` installs [Homebrew](https://brew.sh/) if needed, then `brew bundle` (includes GNU Stow)

## Quick start

```bash
git clone git@github.com:bishalr0y/dotfiles.git ~/dotfiles
cd ~/dotfiles
./dot/bin/dot init
./dot/bin/dot link
```

## Commands

Run `dot help` or `dot package help` in the repo for the full CLI reference.

| Command | What it does |
|---------|----------------|
| `dot init` | Install every component (safe to rerun). `--headless`, `--skip-ssh`, `--skip-font` |
| `dot update` | `git pull`, then update every component (Homebrew upgrade and Brewfile gap-fill, stow, Rust toolchain, Vite+ Node, Rex incl. agent skill, agent skills, pi); **warns** if brew/cask is installed but not in Brewfile |
| `dot doctor` | Check every component; exits 1 only when a required one fails |
| `dot components` | List components: platform, required, update step |
| `dot stow` / `check` / `--adopt` | Stow `home/` → `~` |
| `dot gen-ssh-key [email]` | Create `~/.ssh/id_ed25519` |
| `dot rex apply` / `reload` | Local Rex UI or Lua only (see below) |
| `dot package …` | Keep this Mac and the Brewfile matching — see below |
| `dot link` / `unlink` | Symlink to `/usr/local/bin` or `~/.local/bin` |
| `dot completions` | Zsh tab completion (`home/.config/zsh/completions/_dot` via stow) |

`init`, `update` and `doctor` take `--only a,b` and `--skip a,b` (names from `dot components`); `init` and `update` take `--dry-run`.

```bash
dot update --only rex,pi    # update two components
dot update --dry-run        # show what would run
dot init --only font        # install one thing later
```

### How dot is built

`dot` is Bash split into small files under `dot/`:

```text
dot/
├── bin/dot               # entry point; sourcing it defines everything and runs nothing
├── lib/                  # terminal-output, remote-download, run-lock, brewfile, registry, runner
│   └── components/<name>.sh   # one per component
├── commands/<command>.sh # cmd_<command>
└── tests/run-tests       # shellcheck + bats (*.bats sit next to the code)
```

Everything `dot` installs is a **component**: one file in `dot/lib/components/` with an install step (`dot init`), an optional update step (`dot update`; without it update reruns install), and a check step (`dot doctor`). `init`, `update` and `doctor` walk the same ordered list (`DOT_COMPONENT_ORDER` in `dot/lib/component-registry.sh`), so a tool can't be installed by init and forgotten by update or doctor. A component is `required` (failure stops the run) or `optional` (warn and continue).

Add one: create `dot/lib/components/<name>.sh` with `__define_component <name> <all|darwin|linux> <required|optional> "<description>"` and `component_<name>_install` / `_check` (and `_update` if it differs), add the name to `DOT_COMPONENT_ORDER`, then `dot/tests/run-tests` (the registry tests fail if a step is missing). A plain Homebrew package is not a component: `dot package add <name>`.

`init` and `update` take a run lock (`~/.local/state/dot/run.lock`) so two runs can't overlap; if no `dot` is running, delete that directory. Remote installers (Homebrew, Bun, Vite+) are downloaded in full, with retries, before they run. When `git pull` changes `dot/`, `dot update` restarts itself on the new code.

Tests: `dot/tests/run-tests` (needs `shellcheck` and `bats-core`, both in the Brewfile).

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

`npm "…"` entries (e.g. `pnpm`, `typescript`, Cloudflare's `cf`) install with Homebrew's npm, so the Brewfile lists `brew "node"` itself. Without it, Node is only some formula's dependency and uninstalling that formula autoremoves it; `dot package` and `dot doctor` warn when it is missing. `go`/`cargo`/`npm` entries are edited by hand.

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

Shared skills: `home/.agents/skills/` (pi reads them). The `rex` skill is written there by `rex skill setup --agent pi` (run by `dot init` and `dot update`); it is a stub that defers to the installed Rex CLI, so it needs no manual syncing.

First run: `claude auth login` (check with `claude auth status`). `dot doctor` checks the cask, `claude` on PATH, minimum Claude Code version, and subscription login; `dot update` reinstalls the cask when Homebrew reports it installed but the binary is missing.

**In pi:** [pi-claude-code](https://github.com/earendil-works/pi-claude-code) (from pi's own org) is listed in `home/.pi/agent/settings.json`, so pi installs it on first start (or run `pi install git:github.com/earendil-works/pi-claude-code`). It routes requests through `claude -p` with the Claude login above. `settings.json` defaults to provider `claude-code`, model `claude-opus-5-5`; pick others with `/model`, and check the login with `/claude-code-status`. Homebrew owns Claude Code updates (`dot update`), not `claude update`.

**Pi web search:** [pi-web-tools](https://github.com/dmmulroy/pi-web-tools) is in `settings.json`. Put `export EXA_API_KEY="…"` in untracked `~/.zshrc.local` (create it yourself; `dot init` warns if it's missing). `home/.zshrc` sources it and builds `PI_WEB_TOOLS_EXA_ENDPOINT` from the key. Start pi from a new shell after setting it (`/reload` doesn't pick up env vars).

**Pi plan limits:** [pi-plan-limits](https://github.com/bishalr0y/pi-plan-limits) is in `settings.json` (or run `pi install npm:pi-plan-limits`). It shows Claude, Cursor and Codex plan usage and reset times in the footer, and `/plan-limits` lists them all. It reuses the existing logins (Claude Code, cursor-agent, pi's `openai-codex`); nothing to configure.

### Cloudflare CLI (cf)

`npm "cf"` in the Brewfile (Cloudflare's CLI; not Homebrew's unrelated `cf` formula). The `cloudflare` component runs after `homebrew`: `dot init` writes zsh completions (`cf complete zsh --install`, sourced by `home/.zshrc`), `dot update` runs `cf self-update` and regenerates them, `dot doctor` checks both.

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