# shellcheck shell=bash
# Cloudflare CLI (cf). The binary comes from the Brewfile (npm "cf"), so this
# runs after homebrew; it sets up zsh completions and keeps cf current.
# home/.zshrc sources CF_COMPLETION_FILE when it exists.
CF_COMPLETION_FILE="${HOME}/Library/Preferences/cloudflare/completions/cf.zsh"
__define_component cloudflare darwin optional "Cloudflare CLI (cf) completions and updates"

# cf was installed by Homebrew's npm; with another npm first on PATH (Vite+),
# `cf self-update` can't tell which package manager owns it.
__cf_run() {
  local prefix
  prefix="$(brew --prefix)"
  PATH="${prefix}/bin:${PATH}" cf "$@"
}

__cf_require() {
  __brew_ensure_path
  if __command_exists brew && __command_exists cf; then
    return 0
  fi
  __print_error "cf not found; run: ${SCRIPT_NAME} package sync (Brewfile npm \"cf\")"
  return 1
}

# The completion script is a static snapshot of cf's commands, so it is
# rewritten on every install and after every update.
__cf_install_completions() {
  if __cf_run complete zsh --install >/dev/null 2>&1 && [[ -f "$CF_COMPLETION_FILE" ]]; then
    __print_success "cf zsh completions"
    return 0
  fi
  __print_error "cf complete zsh --install failed"
  return 1
}

component_cloudflare_install() {
  __cf_require || return 1
  __cf_install_completions
}

component_cloudflare_update() {
  __cf_require || return 1
  __print_info "Updating cf..."
  if __cf_run self-update >/dev/null 2>&1; then
    __print_success "cf $(__cf_run --version 2>/dev/null)"
  else
    __print_warning "cf self-update failed (continuing)"
  fi
  __cf_install_completions
}

component_cloudflare_check() {
  __brew_ensure_path
  __doctor_check --warn --hint "run: ${SCRIPT_NAME} package sync" "cf" cf --version || return 0
  __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only cloudflare" "cf zsh completions" \
    test -f "$CF_COMPLETION_FILE"
  return 0
}
