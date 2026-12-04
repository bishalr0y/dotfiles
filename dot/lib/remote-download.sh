# shellcheck shell=bash
# Downloads with retries, and remote installers that are fetched in full
# before they run (no `curl | bash`: a dropped connection can't run half a script).

# __download_url URL [FILE]   (FILE "-" or omitted: stdout)
# DOT_DOWNLOAD_PROGRESS=true shows a progress bar instead of staying quiet.
__download_url() {
  local url="$1" out="${2:--}" quiet=(--silent --show-error)
  [[ "${DOT_DOWNLOAD_PROGRESS:-false}" == true ]] && quiet=(--progress-bar)
  local args=(-fL "${quiet[@]}" --retry 3 --retry-delay 2 --retry-connrefused --connect-timeout 15)
  if [[ "$out" == - ]]; then
    curl "${args[@]}" "$url"
  else
    curl "${args[@]}" -o "$out" "$url"
  fi
}

# __run_remote_installer URL INTERPRETER [ARGS...]
# Environment prefixes pass through: VAR=1 __run_remote_installer URL bash
__run_remote_installer() {
  local url="$1" interpreter="$2" dir script status=0
  shift 2
  dir="$(mktemp -d)" || return 1
  script="${dir}/installer"
  if __download_url "$url" "$script"; then
    "$interpreter" "$script" "$@" || status=$?
  else
    __print_error "Could not download ${url}"
    status=1
  fi
  rm -rf "$dir"
  return "$status"
}
