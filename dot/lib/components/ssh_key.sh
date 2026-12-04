# shellcheck shell=bash
# GitHub SSH key (~/.ssh/id_ed25519).
GITHUB_SSH_KEY="${HOME}/.ssh/id_ed25519"
__define_component ssh_key all optional "GitHub SSH key" install-only

__github_ssh_key() {
  if [[ -f "${GITHUB_SSH_KEY}" ]]; then
    echo "${GITHUB_SSH_KEY}"
    return 0
  fi
  if [[ -f "${HOME}/.ssh/id_rsa" ]]; then
    echo "${HOME}/.ssh/id_rsa"
    return 0
  fi
  return 1
}

__generate_ssh_key() {
  local email="${1:-}"
  if [[ -z "$email" ]]; then
    email="$(git -C "$DOTFILES_DIR" config user.email 2>/dev/null || true)"
  fi
  if key="$(__github_ssh_key)"; then
    __print_success "SSH key already exists: ${key}"
    return 0
  fi
  if [[ -z "$email" ]]; then
    __print_warning "No email for ssh-keygen (set git user.email in this repo)"
    return 0
  fi
  mkdir -p "${HOME}/.ssh"
  chmod 700 "${HOME}/.ssh"
  if ssh-keygen -t ed25519 -C "$email" -f "$GITHUB_SSH_KEY" -N ""; then
    __print_success "Created ${GITHUB_SSH_KEY}"
    __print_info "Add the public key: cat ${GITHUB_SSH_KEY}.pub"
  else
    __print_error "ssh-keygen failed"
    return 1
  fi
}

component_ssh_key_install() {
  __generate_ssh_key ""
}

component_ssh_key_check() {
  local key
  if key="$(__github_ssh_key)"; then
    __doctor_ok "SSH key: ${key}"
  else
    __doctor_warn "No SSH key (~/.ssh/id_ed25519)" "run: ${SCRIPT_NAME} gen-ssh-key"
  fi
}
