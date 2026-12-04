# shellcheck shell=bash

# git pull. When the pull changed dot itself, restart so the rest of the run
# uses the new code (the lock is released first; the new process retakes it).
__update_pull_repo() {
  local before after
  before="$(git -C "$DOTFILES_DIR" rev-parse HEAD 2>/dev/null || true)"
  if ! git -C "$DOTFILES_DIR" pull; then
    __print_error "git pull failed"
    return 1
  fi
  __print_success "Git pull OK"
  after="$(git -C "$DOTFILES_DIR" rev-parse HEAD 2>/dev/null || true)"
  if [[ -n "$before" && "$before" != "$after" ]] \
    && git -C "$DOTFILES_DIR" diff --name-only "$before" "$after" -- dot | grep -q .; then
    __print_info "dot changed; restarting with the new version"
    __release_run_lock
    exec env DOT_SKIP_PULL=1 "$DOT_BIN" update "${DOT_UPDATE_ARGS[@]+"${DOT_UPDATE_ARGS[@]}"}"
  fi
}

cmd_update() {
  local rc
  DOT_ONLY="" DOT_SKIP="" DOT_DRY_RUN=false
  DOT_UPDATE_ARGS=("$@")
  while [[ $# -gt 0 ]]; do
    if __selection_option "$@"; then
      shift "$DOT_OPT_SHIFT"
      continue
    else
      rc=$?
      ((rc == 2)) && return 1
    fi
    case "$1" in
      -h | --help | help)
        cat <<EOF
${SCRIPT_NAME} update — git pull, then update every component

Options:
  --only a,b    Only these components
  --skip a,b    Everything except these components
  --dry-run     Print the plan; change nothing
EOF
        return 0
        ;;
      *)
        __print_error "Unknown option: $1"
        __print_info "Run: ${SCRIPT_NAME} update --help"
        return 1
        ;;
    esac
  done
  __print_header "Update dotfiles"
  if [[ "$DOT_DRY_RUN" == true ]]; then
    __print_info "would git pull"
  else
    __acquire_run_lock || return 1
    if [[ "${DOT_SKIP_PULL:-}" == 1 ]]; then
      __print_info "Skipping git pull (restarted after updating dot)"
    else
      __update_pull_repo || return 1
    fi
  fi
  __run_component_phase update || return 1
}
