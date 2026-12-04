# shellcheck shell=bash
# Global options and command dispatch.

DOT_COMMANDS=(init update doctor components package stow rex gen-ssh-key link unlink edit completions help)

dot_main() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h | --help)
        cmd_help
        return 0
        ;;
      --version)
        echo "${SCRIPT_NAME} ${VERSION}"
        return 0
        ;;
      *)
        break
        ;;
    esac
    shift
  done

  local cmd="${1:-help}"
  shift || true

  case "$cmd" in
    check-packages | retry-failed)
      __print_error "'${SCRIPT_NAME} ${cmd}' was removed; use '${SCRIPT_NAME} package' or '${SCRIPT_NAME} package sync'"
      return 1
      ;;
  esac

  local known
  for known in "${DOT_COMMANDS[@]}"; do
    if [[ "$known" == "$cmd" ]]; then
      "cmd_${cmd//-/_}" "$@"
      return
    fi
  done
  __print_error "Unknown command: ${cmd}"
  cmd_help
  return 1
}
