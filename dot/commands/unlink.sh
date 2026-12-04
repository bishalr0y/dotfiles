# shellcheck shell=bash
cmd_unlink() {
  __require_no_args unlink "$@" || return 1
  __print_header "Unlink dot"
  local paths=(
    "/usr/local/bin/${SCRIPT_NAME}"
    "${HOME}/.local/bin/${SCRIPT_NAME}"
    "/usr/local/bin/dotfiles"
    "${HOME}/.local/bin/dotfiles"
  )
  local found=false link_path
  for link_path in "${paths[@]}"; do
    if [[ -L "$link_path" ]]; then
      rm -f "$link_path" && __print_success "Removed ${link_path}" && found=true
    fi
  done
  [[ "$found" == false ]] && __print_warning "No dot symlink found"
}
