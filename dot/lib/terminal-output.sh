# shellcheck shell=bash
# Printing, prompts, and doctor-check helpers.

__print_header() { printf '\n\033[1m==>\033[0m \033[1m%s\033[0m\n' "$1"; }

__print_success() { printf '\033[32m✓\033[0m %s\n' "$1"; }

__print_error() { printf '\033[31m✗\033[0m %s\n' "$1" >&2; }

__print_warning() { printf '\033[33m⚠\033[0m %s\n' "$1"; }

__print_info() { printf '\033[36mℹ\033[0m %s\n' "$1"; }

__command_exists() { command -v "$1" >/dev/null 2>&1; }

DOT_HEADLESS="${DOT_HEADLESS:-false}"

__confirm() {
  local prompt="${1:-Continue?}" default="${2:-n}" response=""
  if [[ "$DOT_HEADLESS" == true || ! -t 0 ]]; then
    __print_info "${prompt} [${default}] (non-interactive)"
    [[ "$default" == y ]]
    return
  fi
  if [[ "$default" == y ]]; then
    read -r -p "${prompt} [Y/n]: " response
    response="${response:-y}"
  else
    read -r -p "${prompt} [y/N]: " response
    response="${response:-n}"
  fi
  [[ "${response,,}" == y || "${response,,}" == yes ]]
}

__require_no_args() {
  local cmd="$1"
  shift
  if (($# > 0)); then
    __print_error "${cmd}: unexpected argument(s): $*"
    return 1
  fi
}

# Run a sub-step; warn when it fails and return its status.
#   __try "description" CMD... || status=1
__try() {
  local description="$1" status=0
  shift
  "$@" || status=$?
  if ((status != 0)); then
    __print_warning "${description} failed"
  fi
  return "$status"
}

# Doctor counters. Components record results with __doctor_ok/_warn/_fail (or
# __doctor_check); the runner reads the deltas to build the summary table.
DOT_DOCTOR_OK=0
DOT_DOCTOR_WARN=0
DOT_DOCTOR_FAIL=0

__doctor_ok() {
  __print_success "$1"
  DOT_DOCTOR_OK=$((DOT_DOCTOR_OK + 1))
}

# __doctor_warn MESSAGE [HINT]
__doctor_warn() {
  __print_warning "$1"
  [[ -z "${2:-}" ]] || printf '    %s\n' "$2"
  DOT_DOCTOR_WARN=$((DOT_DOCTOR_WARN + 1))
}

# __doctor_fail MESSAGE [HINT]
__doctor_fail() {
  __print_error "$1"
  [[ -z "${2:-}" ]] || printf '    %s\n' "$2" >&2
  DOT_DOCTOR_FAIL=$((DOT_DOCTOR_FAIL + 1))
}

# One doctor line: ✓ when CMD succeeds, otherwise ⚠ (--warn) or ✗.
#   __doctor_check [--warn] [--hint TEXT] LABEL CMD...
__doctor_check() {
  local level=fail hint=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --warn) level=warn; shift ;;
      --hint) hint="${2:-}"; shift 2 ;;
      *) break ;;
    esac
  done
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    __doctor_ok "$label"
    return 0
  fi
  if [[ "$level" == warn ]]; then
    __doctor_warn "$label" "$hint"
  else
    __doctor_fail "$label" "$hint"
  fi
  return 1
}
