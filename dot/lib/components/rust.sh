# shellcheck shell=bash
# Rust toolchain via rustup, plus the components Neovim uses (rust-analyzer, clippy).
# Minimal profile: no rust-docs, which is most of the download and install time.
RUST_CARGO_HOME="${CARGO_HOME:-${HOME}/.cargo}"
RUST_COMPONENTS=(rust-analyzer rust-src clippy rustfmt)
__define_component rust all optional "Rust toolchain (rustup)"

__rust_ensure_path() {
  export PATH="${RUST_CARGO_HOME}/bin:${PATH}"
}

__rust_add_components() {
  if ! rustup component add "${RUST_COMPONENTS[@]}" >/dev/null 2>&1; then
    __print_error "rustup component add failed"
    return 1
  fi
  if rustup component list --installed 2>/dev/null | grep -q '^rust-docs'; then
    rustup component remove rust-docs >/dev/null 2>&1 || true
  fi
  __print_success "Rust components: ${RUST_COMPONENTS[*]}"
}

__install_rust() {
  __rust_ensure_path
  if __command_exists rustup; then
    __print_success "rustup already installed"
    return 0
  fi
  __print_info "Installing rustup..."
  # --no-modify-path: PATH comes from stowed home/.config/zsh/conf.d/rust.zsh
  if __run_remote_installer https://sh.rustup.rs sh -s -- -y --no-modify-path --profile minimal; then
    __rust_ensure_path
    if __command_exists rustup; then
      __print_success "rustup installed"
      return 0
    fi
    __print_error "rustup install finished but rustup is not on PATH"
    return 1
  fi
  __print_error "rustup install failed"
  return 1
}

component_rust_install() {
  __install_rust || return 1
  __rust_add_components
}

component_rust_update() {
  __rust_ensure_path
  if ! __command_exists rustup; then
    __print_error "rustup not found; run: ${SCRIPT_NAME} init --only rust"
    return 1
  fi
  __print_info "Updating Rust toolchain..."
  if rustup update stable --no-self-update >/dev/null; then
    __print_success "Rust toolchain up to date"
  else
    __print_error "rustup update failed"
    return 1
  fi
  __rust_add_components
}

component_rust_check() {
  __rust_ensure_path
  local hint="run: ${SCRIPT_NAME} init --only rust"
  __doctor_check --warn --hint "$hint" "rustup" __command_exists rustup || return 0
  __doctor_check --warn --hint "$hint" "cargo" cargo --version
  __doctor_check --warn --hint "$hint" "rust-analyzer" rust-analyzer --version
  __doctor_check --warn --hint "$hint" "clippy" cargo clippy --version
}
