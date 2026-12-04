# shellcheck shell=bash
cmd_stow() {
  local adopt=false
  if [[ "${1:-}" == check ]]; then
    shift
    __require_no_args stow "$@" || return 1
    __print_header "Stow check"
    __stow_dry_run
    return
  fi
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --adopt) adopt=true; shift ;;
      -h | --help | help)
        cat <<EOF
${SCRIPT_NAME} stow — link home/ into ~

  dot stow           stow -R home → ~
  dot stow check     dry run; list conflicts
  dot stow --adopt   move conflicting files into home/, then stow

When stow says "cannot stow over existing target", the path in ~ is a real
file, not a symlink. Back it up and remove it, or use --adopt once.
EOF
        return 0
        ;;
      *)
        __print_error "Unknown stow option: $1"
        __print_info "Run: ${SCRIPT_NAME} stow help"
        return 1
        ;;
    esac
  done
  __print_header "Stow"
  if [[ "$adopt" == true ]]; then
    __stow_dotfiles true
  else
    __stow_dotfiles false
  fi
}
