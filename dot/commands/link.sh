# shellcheck shell=bash
cmd_link() {
  __require_no_args link "$@" || return 1
  __print_header "Link dot on PATH"
  local target_dir="/usr/local/bin" link_path
  link_path="${target_dir}/${SCRIPT_NAME}"
  if [[ ! -w "$target_dir" ]]; then
    __print_info "Using ~/.local/bin (no write access to /usr/local/bin)"
    target_dir="${HOME}/.local/bin"
    link_path="${target_dir}/${SCRIPT_NAME}"
    mkdir -p "$target_dir"
  fi
  [[ -L "$link_path" ]] && rm -f "$link_path"
  if ln -s "${DOT_CLI_DIR}/bin/dot" "$link_path"; then
    __print_success "Linked ${link_path}"
  else
    __print_error "Failed to create symlink"
    return 1
  fi
}
