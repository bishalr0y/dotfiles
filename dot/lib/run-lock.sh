# shellcheck shell=bash
# One `dot init`/`dot update` at a time: a first-boot run and a manual update
# must not run stow or brew together. The lock is a directory holding the
# owner's pid; a dead owner's lock is taken over.

__run_lock_dir() {
  printf '%s\n' "${DOT_LOCK_DIR:-${XDG_STATE_HOME:-${HOME}/.local/state}/dot/run.lock}"
}

DOT_LOCK_HELD=""

__acquire_run_lock() {
  local lock pid
  lock="$(__run_lock_dir)"
  mkdir -p "$(dirname "$lock")" || return 1
  if ! mkdir "$lock" 2>/dev/null; then
    pid="$(cat "${lock}/pid" 2>/dev/null || true)"
    if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
      __print_error "Another dot run holds the lock (pid ${pid}): ${lock}"
      return 1
    fi
    rm -rf "$lock"
    mkdir "$lock" 2>/dev/null || {
      __print_error "Could not take the run lock: ${lock}"
      return 1
    }
  fi
  printf '%s\n' "$$" >"${lock}/pid"
  DOT_LOCK_HELD="$lock"
  trap '__release_run_lock' EXIT
}

__release_run_lock() {
  [[ -n "$DOT_LOCK_HELD" ]] || return 0
  if [[ "$(cat "${DOT_LOCK_HELD}/pid" 2>/dev/null || true)" == "$$" ]]; then
    rm -rf "$DOT_LOCK_HELD"
  fi
  DOT_LOCK_HELD=""
}
