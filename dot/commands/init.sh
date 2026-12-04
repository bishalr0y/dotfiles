# shellcheck shell=bash

cmd_init() {
  local skip_list="" rc
  DOT_ONLY="" DOT_SKIP="" DOT_DRY_RUN=false
  while [[ $# -gt 0 ]]; do
    if __selection_option "$@"; then
      shift "$DOT_OPT_SHIFT"
      continue
    else
      rc=$?
      ((rc == 2)) && return 1
    fi
    case "$1" in
      --skip-ssh) skip_list="${skip_list:+${skip_list},}ssh_key" ;;
      --skip-font) skip_list="${skip_list:+${skip_list},}font" ;;
      --headless)
        DOT_HEADLESS=true
        skip_list="${skip_list:+${skip_list},}ssh_key,font"
        ;;
      -h | --help | help)
        cat <<EOF
${SCRIPT_NAME} init — first-time setup; safe to rerun

  Installs every component (see: ${SCRIPT_NAME} components), in order.

Options:
  --only a,b    Only these components
  --skip a,b    Everything except these components
  --dry-run     Print the plan; change nothing
  --skip-ssh    Skip SSH key generation (same as --skip ssh_key)
  --skip-font   Skip private font clones (same as --skip font)
  --headless    Non-interactive; skips SSH and fonts
EOF
        return 0
        ;;
      *)
        __print_error "Unknown option: $1"
        __print_info "Run: ${SCRIPT_NAME} init --help"
        return 1
        ;;
    esac
    shift
  done
  DOT_SKIP="${DOT_SKIP:+${DOT_SKIP},}${skip_list}"
  __print_header "Initialize dotfiles"
  [[ "$DOT_DRY_RUN" == true ]] || __acquire_run_lock || return 1
  __run_component_phase install || return 1
  [[ "$DOT_DRY_RUN" == true ]] && return 0
  __print_header "Done"
  __print_info "Optional: ${SCRIPT_NAME} link  (add dot to PATH)"
}
