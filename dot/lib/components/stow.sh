# shellcheck shell=bash
# GNU Stow: links home/ into ~.
__define_component stow all required "link home/ into ~"

__stow_has_conflicts() {
  local output
  output="$(stow -n -v -d "${DOTFILES_DIR}" -t "${HOME}" home 2>&1)" || true
  if echo "$output" | grep -qE 'would cause conflicts|cannot stow'; then
    printf '%s\n' "$output"
    return 0
  fi
  return 1
}

__stow_dry_run() {
  if ! __command_exists stow; then
    __print_error "GNU Stow is not installed (brew install stow)"
    return 1
  fi
  __print_info "Dry run: stow home/ → ${HOME}"
  local output
  if output="$(__stow_has_conflicts)"; then
    __print_warning "Stow conflicts (fix before stowing):"
    echo "$output" | grep -E 'WARNING|cannot stow|^\s+\*' || echo "$output"
    __print_info "Back up and remove the path under ~, then dot stow"
    __print_info "Or adopt into the repo: dot stow --adopt (moves files into home/)"
    return 1
  fi
  __print_success "No stow conflicts"
  return 0
}

__stow_dotfiles() {
  local adopt="${1:-false}"
  if ! __command_exists stow; then
    __print_error "GNU Stow is not installed (brew install stow)"
    return 1
  fi

  if [[ "$adopt" != true ]]; then
    local conflict_out
    if conflict_out="$(__stow_has_conflicts)"; then
      __print_error "Stow aborted due to conflicts"
      echo "$conflict_out" | grep -E 'WARNING|cannot stow|^\s+\*' || echo "$conflict_out"
      __print_info "Run: dot stow check   dot stow --adopt"
      return 1
    fi
  else
    __print_warning "Adopt mode: conflicting files move into ${HOME_DIR}/"
  fi

  __print_info "Stowing home/ → ${HOME}"
  if stow -R -v -d "${DOTFILES_DIR}" -t "${HOME}" ${adopt:+--adopt} home; then
    __print_success "Dotfiles stowed"
  else
    __print_error "stow failed"
    if conflict_out="$(__stow_has_conflicts)"; then
      echo "$conflict_out" | grep -E 'WARNING|cannot stow|^\s+\*' || true
    fi
    return 1
  fi
}

component_stow_install() {
  __stow_dotfiles || return 1
}

component_stow_check() {
  __doctor_check --hint "brew install stow" "stow" __command_exists stow || return 0
  if __stow_has_conflicts >/dev/null; then
    __doctor_warn "Stow conflicts" "run: ${SCRIPT_NAME} stow check"
  else
    __doctor_ok "Stow dry run OK"
  fi
}
