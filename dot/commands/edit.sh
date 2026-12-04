# shellcheck shell=bash
cmd_edit() {
  __require_no_args edit "$@" || return 1
  local editor="${EDITOR:-nvim}"
  if __command_exists "$editor"; then
    exec "$editor" "$DOTFILES_DIR"
  fi
  __print_error "Editor not found: ${editor}"
  return 1
}
