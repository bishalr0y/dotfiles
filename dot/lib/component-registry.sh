# shellcheck shell=bash
# Component registry. Every tool dot installs is a component: one file in
# lib/components/<name>.sh. init, update and doctor all walk DOT_COMPONENT_ORDER,
# so a tool can't be installed by init and forgotten by update or doctor.
#
#   component_<name>_install   required; `dot init`; safe to rerun
#   component_<name>_update    optional; `dot update`; absent -> runs install
#   component_<name>_check     required; `dot doctor`; prints ✓/⚠/✗ via __doctor_*
#
# __define_component NAME PLATFORM REQUIRED DESCRIPTION [install-only]
#   PLATFORM  all | darwin | linux
#   REQUIRED  required (failure stops the run) | optional (warn and continue)
#   install-only: `dot update` skips it

DOT_COMPONENT_ORDER=(
  core
  rust
  homebrew
  cloudflare
  claude_code
  stow
  bun
  vite_plus
  ssh_key
  font
  rex
  scroll_reverser
  agent_skills
  pi
  local_env
)

DOT_ONLY=""
DOT_SKIP=""
DOT_DRY_RUN=false

__define_component() {
  local name="$1"
  printf -v "DOT_COMPONENT_${name}_PLATFORM" '%s' "$2"
  printf -v "DOT_COMPONENT_${name}_REQUIRED" '%s' "$3"
  printf -v "DOT_COMPONENT_${name}_DESCRIPTION" '%s' "$4"
  printf -v "DOT_COMPONENT_${name}_MODE" '%s' "${5:-}"
}

__component_attr() {
  local var="DOT_COMPONENT_${1}_${2}"
  printf '%s' "${!var-}"
}

__component_exists() {
  local name
  for name in "${DOT_COMPONENT_ORDER[@]}"; do
    [[ "$name" == "$1" ]] && return 0
  done
  return 1
}

__csv_contains() {
  case ",$1," in
    *",$2,"*) return 0 ;;
    *) return 1 ;;
  esac
}

# Abort on names that are not components (typos would silently do nothing).
__validate_component_names() {
  local flag="$1" list="$2" name
  local -a names=()
  IFS=',' read -r -a names <<<"$list"
  for name in "${names[@]}"; do
    [[ -z "$name" ]] && continue
    if ! __component_exists "$name"; then
      __print_error "${flag}: unknown component '${name}' (see: ${SCRIPT_NAME} components)"
      return 1
    fi
  done
}

# Is NAME on this platform and allowed by --only/--skip?
__component_selected() {
  local name="$1" platform
  platform="$(__component_attr "$name" PLATFORM)"
  [[ "$platform" == all || "$platform" == "$DOT_OS" ]] || return 1
  if [[ -n "$DOT_ONLY" ]] && ! __csv_contains "$DOT_ONLY" "$name"; then
    return 1
  fi
  if [[ -n "$DOT_SKIP" ]] && __csv_contains "$DOT_SKIP" "$name"; then
    return 1
  fi
  return 0
}

# Parse --only/--skip/--dry-run. Returns 0 and sets DOT_OPT_SHIFT when $1 was
# one of them, 1 when it was not, 2 on a bad value (error already printed).
DOT_OPT_SHIFT=1
__selection_option() {
  DOT_OPT_SHIFT=1
  local value
  case "$1" in
    --dry-run) DOT_DRY_RUN=true ;;
    --only | --skip)
      if (($# < 2)); then
        __print_error "$1 needs a comma-separated list of components"
        return 2
      fi
      value="$2"
      DOT_OPT_SHIFT=2
      __validate_component_names "$1" "$value" || return 2
      if [[ "$1" == --only ]]; then DOT_ONLY="${DOT_ONLY:+${DOT_ONLY},}${value}"; else DOT_SKIP="${DOT_SKIP:+${DOT_SKIP},}${value}"; fi
      ;;
    --only=* | --skip=*)
      value="${1#*=}"
      __validate_component_names "${1%%=*}" "$value" || return 2
      if [[ "$1" == --only=* ]]; then DOT_ONLY="${DOT_ONLY:+${DOT_ONLY},}${value}"; else DOT_SKIP="${DOT_SKIP:+${DOT_SKIP},}${value}"; fi
      ;;
    *) return 1 ;;
  esac
  return 0
}
