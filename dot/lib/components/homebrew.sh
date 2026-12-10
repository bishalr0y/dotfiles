# shellcheck shell=bash
# Homebrew and the Brewfile (macOS).
__define_component homebrew darwin required "Homebrew and Brewfile packages"

__install_homebrew() {
  if [[ "$DOT_OS" != "darwin" ]]; then
    return 0
  fi
  __brew_ensure_path
  if __command_exists brew; then
    __print_success "Homebrew already installed"
    return 0
  fi
  __print_header "Install Homebrew"
  if [[ "$DOT_HEADLESS" == true ]]; then
    export NONINTERACTIVE=1
  fi
  if ! __confirm "Install Homebrew via brew.sh install script?" y; then
    __print_error "Homebrew is required for dot init"
    return 1
  fi
  local install_url="https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh"
  if /bin/bash -c "$(curl -fsSL "$install_url")"; then
    __brew_ensure_path
    if __command_exists brew; then
      __print_success "Homebrew installed"
      return 0
    fi
    __print_error "Homebrew install finished but brew is not on PATH"
    __print_info "Run: eval \"\$(/opt/homebrew/bin/brew shellenv)\"  (Apple Silicon) or open a new terminal"
    return 1
  fi
  __print_error "Homebrew install failed"
  return 1
}

__brew_bundle_install() {
  if [[ "$DOT_OS" != "darwin" ]] || [[ ! -f "$BREWFILE" ]]; then
    return 0
  fi
  __brew_ensure_path
  if ! __command_exists brew; then
    __print_warning "Homebrew not found; skipping Brewfile"
    return 0
  fi
  __print_info "Installing from Brewfile..."
  if __brew_bundle install; then
    __print_success "Brewfile installed"
  else
    __print_error "brew bundle install failed; run ${SCRIPT_NAME} package sync to retry"
    return 1
  fi
}

__update_homebrew_packages() {
  if [[ "$DOT_OS" != "darwin" ]]; then
    return 0
  fi
  __brew_ensure_path
  if ! __command_exists brew; then
    return 0
  fi
  __print_info "Updating Homebrew..."
  if ! brew update; then
    __print_error "brew update failed"
    return 1
  fi
  local outdated
  if ! outdated="$(brew outdated)"; then
    __print_error "brew outdated failed"
    return 1
  fi
  if [[ -z "$outdated" ]]; then
    __print_success "Homebrew packages up to date"
  else
    __print_info "Upgrading:"
    echo "$outdated"
    if brew upgrade --yes; then
      __print_success "Homebrew upgraded"
    else
      __print_error "brew upgrade failed"
      return 1
    fi
  fi
  if ! __brew_bundle check >/dev/null 2>&1; then
    __print_info "Installing missing Brewfile entries..."
    if __brew_bundle install; then
      __print_success "Brewfile gap fill OK"
    else
      __print_warning "Some Brewfile packages failed to install; run ${SCRIPT_NAME} package sync to retry"
    fi
  fi
  __print_info "Pruning Homebrew..."
  if brew cleanup --prune=all; then
    __print_success "Homebrew cleanup done"
  else
    __print_warning "brew cleanup had errors (continuing)"
  fi
  __report_brewfile_extras
}

component_homebrew_install() {
  __install_homebrew || return 1
  __brew_bundle_install || return 1
}

# Homebrew trouble should not stop an update; stow and the rest still run.
component_homebrew_update() {
  __update_homebrew_packages || __print_warning "Homebrew step had issues"
  return 0
}

__brewfile_node_ok() {
  ! __brewfile_npm_without_node
}

component_homebrew_check() {
  __brew_ensure_path
  __doctor_check --hint "run: ${SCRIPT_NAME} init --only homebrew" "brew" __command_exists brew || return 0
  [[ -f "$BREWFILE" ]] || return 0
  __doctor_check --warn --hint "run: ${SCRIPT_NAME} package add node" "Brewfile declares node for its npm entries" \
    __brewfile_node_ok
  __doctor_check --warn --hint "run: ${SCRIPT_NAME} package sync" "Brewfile packages satisfied" __brew_bundle check
}
