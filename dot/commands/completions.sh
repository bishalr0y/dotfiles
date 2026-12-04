# shellcheck shell=bash
cmd_completions() {
  __require_no_args completions "$@" || return 1
  __print_header "Zsh completions"
  local completions_dir="${HOME_DIR}/.config/zsh/completions"
  local completions_file="${completions_dir}/_dot"
  if [[ ! -f "$completions_file" ]]; then
    __print_error "Missing ${completions_file}"
    __print_info "Run: ${SCRIPT_NAME} stow  (installs home/.config/zsh/completions/_dot)"
    return 1
  fi
  __print_success "Completions: ${completions_file}"
  __print_info "Reload: exec zsh   or   rm -f ~/.zcompdump* && compinit -i"
  if __command_exists zsh; then
    if zsh -fc 'autoload -Uz compinit; compinit -C; exit 0' 2>/dev/null; then
      __print_success "zsh compinit OK"
    else
      __print_warning "Could not probe zsh; open a new terminal after stow"
    fi
  fi
}
