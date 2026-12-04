# shellcheck shell=bash

cmd_components() {
  case "${1:-}" in
    "") ;;
    -h | --help | help)
      echo "${SCRIPT_NAME} components — list what dot manages, in run order"
      return 0
      ;;
    *)
      __print_error "components: unexpected argument(s): $*"
      return 1
      ;;
  esac
  local name update
  printf '%-16s %-8s %-9s %-8s %s\n' COMPONENT PLATFORM REQUIRED UPDATE DESCRIPTION
  for name in "${DOT_COMPONENT_ORDER[@]}"; do
    if [[ "$(__component_attr "$name" MODE)" == install-only ]]; then
      update="-"
    elif declare -F "component_${name}_update" >/dev/null; then
      update="own"
    else
      update="install"
    fi
    printf '%-16s %-8s %-9s %-8s %s\n' "$name" "$(__component_attr "$name" PLATFORM)" \
      "$(__component_attr "$name" REQUIRED)" "$update" "$(__component_attr "$name" DESCRIPTION)"
  done
}
