# shellcheck shell=bash
# pi (coding agent), installed through Vite+.
__define_component pi all required "pi coding agent"

__pi_on_vite_plus() {
  local pi_path
  __vite_plus_ensure_path
  __command_exists pi || return 1
  pi_path="$(command -v pi)"
  [[ "$pi_path" == "${HOME}/.vite-plus/"* || "$pi_path" == *"/vite-plus/"* ]]
}

__install_pi() {
  __vite_plus_ensure_path
  if ! __command_exists vp; then
    __print_error "Vite+ (vp) not found; run: ${SCRIPT_NAME} init"
    return 1
  fi
  if __pi_on_vite_plus; then
    if pi --version >/dev/null 2>&1; then
      __print_success "pi via Vite+ ($(command -v pi))"
      return 0
    fi
    # The shim can survive a broken/missing vp runtime. Reinstall instead of
    # reporting a healthy pi just because the path looks right.
    __print_warning "pi at $(command -v pi) is not runnable; reinstalling via vp..."
  elif __command_exists pi; then
    __print_warning "pi at $(command -v pi) is not from Vite+; installing via vp..."
  else
    __print_info "Installing pi via Vite+..."
  fi
  if vp install -g @earendil-works/pi-coding-agent; then
    hash -r 2>/dev/null || true
    __vite_plus_ensure_path
    if __pi_on_vite_plus && pi --version >/dev/null 2>&1; then
      __print_success "pi installed ($(pi --version 2>/dev/null))"
      return 0
    fi
  fi
  __print_error "pi install failed"
  return 1
}

__pi_sync() {
  __vite_plus_ensure_path
  if ! __command_exists vp; then
    __print_error "vp not found; run: ${SCRIPT_NAME} init"
    return 1
  fi
  __install_pi || return 1
  if ! __pi_on_vite_plus; then
    __print_error "pi must come from Vite+ (~/.vite-plus/bin before Homebrew npm)"
    __print_info "brew uninstall @earendil-works/pi-coding-agent  # if installed via brew"
    return 1
  fi
  __print_info "Updating pi and configured packages..."
  # A deleted/private git package makes git prompt for credentials and hang.
  # Fail fast instead.
  if (cd "$DOTFILES_DIR" && GIT_TERMINAL_PROMPT=0 pi update --all); then
    __print_success "pi updated"
  else
    __print_error "pi update failed"
    return 1
  fi
}

component_pi_install() {
  __pi_sync || return 1
}

component_pi_check() {
  __vite_plus_ensure_path
  local pi_path pi_version
  if ! __command_exists vp; then
    __doctor_warn "pi: vp not installed" "run: ${SCRIPT_NAME} init --only vite_plus"
    return 0
  fi
  if ! __command_exists pi; then
    __doctor_warn "pi not installed" "run: vp install -g @earendil-works/pi-coding-agent"
    return 0
  fi
  pi_path="$(command -v pi)"
  if [[ "$pi_path" == "${HOME}/.vite-plus/"* || "$pi_path" == *"/vite-plus/"* ]]; then
    if pi_version="$(pi --version 2>/dev/null)"; then
      __doctor_ok "pi via Vite+ (${pi_version})"
    else
      __doctor_warn "pi binary at ${pi_path} is not runnable" "run: vp install -g @earendil-works/pi-coding-agent"
    fi
  else
    __doctor_warn "pi at ${pi_path} — expected Vite+" "brew uninstall @earendil-works/pi-coding-agent"
  fi
  if __command_exists npm && npm list -g @earendil-works/pi-coding-agent >/dev/null 2>&1; then
    __doctor_warn "Duplicate pi (Homebrew npm)" "npm uninstall -g @earendil-works/pi-coding-agent"
  fi
}
