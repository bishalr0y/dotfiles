# shellcheck shell=bash
# Vite+ (vp) and its Node.js runtimes.
__define_component vite_plus all required "Vite+ and Node.js"

__vite_plus_bin_dir() {
  if [[ -d "${HOME}/.vite-plus/bin" ]]; then
    printf '%s\n' "${HOME}/.vite-plus/bin"
  else
    printf '%s\n' "${XDG_DATA_HOME:-${HOME}/.local/share}/vite-plus/bin"
  fi
}

__vite_plus_ensure_path() {
  # Always prepend: vp/pi must win over a Homebrew or npm pi earlier on PATH.
  export PATH="$(__vite_plus_bin_dir):${PATH}"
}

__update_vite_plus_node() {
  __vite_plus_ensure_path
  if ! __command_exists vp; then
    __print_error "vp not found; run: ${SCRIPT_NAME} init"
    return 1
  fi
  __print_info "Installing Node.js LTS and current (Vite+)..."
  if vp env install lts && vp env install latest && vp env default lts >/dev/null; then
    __print_success "Node runtimes up to date"
  else
    __print_error "Vite+ Node runtime update failed"
    return 1
  fi
}

__install_vite_plus() {
  __vite_plus_ensure_path
  if __command_exists vp; then
    __print_success "Vite+ already installed"
    return 0
  fi
  __print_info "Installing Vite+..."
  # Without VP_SELF_SETUP_NO_MODIFY_PATH the installer overwrites stowed
  # conf.d/vite-plus.zsh (writing into this repo) and edits ~/.zshrc.
  if VP_SELF_SETUP_NO_MODIFY_PATH=1 __run_remote_installer https://vite.plus bash; then
    __vite_plus_ensure_path
    if __command_exists vp; then
      __print_success "Vite+ installed"
      return 0
    fi
    __print_error "Vite+ install finished but vp is not on PATH"
    return 1
  fi
  __print_error "Vite+ install failed"
  return 1
}

component_vite_plus_install() {
  __install_vite_plus || return 1
  __update_vite_plus_node || __print_warning "Vite+ Node runtimes had issues"
  return 0
}

component_vite_plus_update() {
  __update_vite_plus_node || return 1
}

component_vite_plus_check() {
  __vite_plus_ensure_path
  if __command_exists vp; then
    __doctor_ok "vp ($(vp --version 2>/dev/null | head -n 1))"
  else
    __doctor_warn "vp not installed" "run: ${SCRIPT_NAME} init --only vite_plus"
  fi
}
