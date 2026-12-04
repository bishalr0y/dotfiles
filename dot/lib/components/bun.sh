# shellcheck shell=bash
# Bun.
BUN_INSTALL_DIR="${BUN_INSTALL:-${HOME}/.bun}"
__define_component bun all optional "Bun runtime"

__bun_ensure_path() {
  export BUN_INSTALL="${BUN_INSTALL_DIR}"
  export PATH="${BUN_INSTALL_DIR}/bin:${PATH}"
}

__install_bun() {
  __bun_ensure_path
  if __command_exists bun; then
    __print_success "Bun already installed"
    return 0
  fi
  __print_info "Installing Bun..."
  if __run_remote_installer https://bun.sh/install bash; then
    __bun_ensure_path
    if __command_exists bun; then
      __print_success "Bun installed"
      return 0
    fi
    __print_error "Bun install finished but bun is not on PATH"
    return 1
  fi
  __print_error "Bun install failed"
  return 1
}

component_bun_install() {
  __install_bun
}

component_bun_check() {
  __bun_ensure_path
  __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only bun" "bun" __command_exists bun
}
