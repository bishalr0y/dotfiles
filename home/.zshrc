# Add Homebrew's executable directory to the front of the PATH
export PATH=/usr/local/bin:$PATH
export PATH="$HOME/.local/bin:$PATH"
[[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/conf.d/vite-plus.zsh" ]] && \
  source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/conf.d/vite-plus.zsh"
[[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/conf.d/rust.zsh" ]] && \
  source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/conf.d/rust.zsh"
export GOPATH=$HOME/go
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH=$PATH:/usr/local/go/bin:$GOPATH/bin

export EDITOR=nvim

# fzf: search box on top, results below
export FZF_DEFAULT_OPTS='--layout=reverse'

# shortcuts
alias vim="nvim"
alias v="nvim"
alias vi="nvim"
alias l="ls -la"
alias c="clear"
alias lg="lazygit"

# dotfiles management
# Re-stows the home package from anywhere (no cd needed) — uses -d for stow dir and -t for target
alias stowdot="stow -d ~/dotfiles -t ~ home"
# Installs/updates packages from the Brewfile
alias brewdot="brew bundle --file ~/dotfiles/Brewfile"
# Captures your current Homebrew state back into the Brewfile
# --no-vscode: otherwise brew probes `cursor --list-extensions`, and the cursor
# CLI shim errors out when only the agent (not the Cursor IDE) is installed.
alias brewdump="brew bundle dump --force --no-vscode --file ~/dotfiles/Brewfile"

# fzf shell integration (Ctrl+R, Ctrl+T, Alt+C)
eval "$(fzf --zsh)"

# prompt
eval "$(starship init zsh)"

# smarter cd with frecency
eval "$(zoxide init zsh)"

# auto-load .envrc files
eval "$(direnv hook zsh)"

# dot CLI (home/.config/zsh/completions/_dot via stow)
fpath=(${XDG_CONFIG_HOME:-$HOME/.config}/zsh/completions $fpath)
autoload -Uz compinit
compinit -i

# autocomplete suggestions as you type
source $(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh
# colorize valid command lines
source $(brew --prefix)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
# bun completions
[ -s "/Users/bishal/.bun/_bun" ] && source "/Users/bishal/.bun/_bun"
# cf (Cloudflare CLI) completions, written by `cf complete zsh --install`
[ -f "$HOME/Library/Preferences/cloudflare/completions/cf.zsh" ] && source "$HOME/Library/Preferences/cloudflare/completions/cf.zsh"

# pnpm
export PNPM_HOME="${PNPM_HOME:-$HOME/Library/pnpm}"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac

# local, untracked machine-specific vars and secrets (never committed)
[ -r "$HOME/.zshrc.local" ] && source "$HOME/.zshrc.local"
# pi-web-tools search endpoint, built from EXA_API_KEY in ~/.zshrc.local
if [ -n "$EXA_API_KEY" ]; then
  export PI_WEB_TOOLS_EXA_ENDPOINT="https://mcp.exa.ai/mcp?exaApiKey=$EXA_API_KEY"
fi
