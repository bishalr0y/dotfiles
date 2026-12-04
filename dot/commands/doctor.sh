# shellcheck shell=bash

cmd_doctor() {
  local rc
  DOT_ONLY="" DOT_SKIP="" DOT_DRY_RUN=false DOT_DOCTOR_ALL=false
  DOT_DOCTOR_OK=0 DOT_DOCTOR_WARN=0 DOT_DOCTOR_FAIL=0
  while [[ $# -gt 0 ]]; do
    if __selection_option "$@"; then
      shift "$DOT_OPT_SHIFT"
      continue
    else
      rc=$?
      ((rc == 2)) && return 1
    fi
    case "$1" in
      --all) DOT_DOCTOR_ALL=true ;;
      -h | --help | help)
        cat <<EOF
${SCRIPT_NAME} doctor — check every component; exits 1 when a required one fails

Options:
  --only a,b    Only these components
  --skip a,b    Everything except these components
  --all         Also list broken symlinks outside dotfiles
EOF
        return 0
        ;;
      *)
        __print_error "Unknown option: $1"
        __print_info "Run: ${SCRIPT_NAME} doctor --help"
        return 1
        ;;
    esac
    shift
  done
  __print_header "Doctor"
  __run_component_checks
}
