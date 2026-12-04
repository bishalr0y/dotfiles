# shellcheck shell=bash
# Runs a phase (install | update | check) over the selected components.

# __run_component_phase install|update
# Required component failure stops the run; optional ones warn and continue.
__run_component_phase() {
  local phase="$1" name fn required status
  DOT_PHASE_WARNINGS=()
  for name in "${DOT_COMPONENT_ORDER[@]}"; do
    __component_selected "$name" || continue
    required="$(__component_attr "$name" REQUIRED)"
    fn="component_${name}_${phase}"
    if [[ "$phase" == update ]]; then
      [[ "$(__component_attr "$name" MODE)" == install-only ]] && continue
      declare -F "$fn" >/dev/null || fn="component_${name}_install"
    fi
    if [[ "$DOT_DRY_RUN" == true ]]; then
      __print_info "would ${phase} ${name} (${required})"
      continue
    fi
    __print_header "${name}: $(__component_attr "$name" DESCRIPTION)"
    if "$fn"; then
      status=0
    else
      status=$?
    fi
    if ((status != 0)); then
      if [[ "$required" == required ]]; then
        __print_error "${name} failed (required); stopping"
        return 1
      fi
      __print_warning "${name} had issues; continuing"
      DOT_PHASE_WARNINGS+=("$name")
    fi
  done
  if ((${#DOT_PHASE_WARNINGS[@]} > 0)); then
    __print_warning "Finished with issues in: ${DOT_PHASE_WARNINGS[*]}"
  fi
  return 0
}

# Run every selected component's check, then print a summary table.
# Returns 1 when a required component reports a ✗.
__run_component_checks() {
  local name warn0 fail0 required mark detail status=0
  local -a names=() marks=() details=()
  for name in "${DOT_COMPONENT_ORDER[@]}"; do
    __component_selected "$name" || continue
    required="$(__component_attr "$name" REQUIRED)"
    if [[ "$DOT_DRY_RUN" == true ]]; then
      __print_info "would check ${name} (${required})"
      continue
    fi
    __print_header "${name}: $(__component_attr "$name" DESCRIPTION)"
    warn0=$DOT_DOCTOR_WARN fail0=$DOT_DOCTOR_FAIL
    "component_${name}_check" || true
    mark="✓" detail=""
    if ((DOT_DOCTOR_FAIL > fail0)); then
      mark="✗"
      detail="$((DOT_DOCTOR_FAIL - fail0)) failed"
      [[ "$required" == required ]] && status=1
    elif ((DOT_DOCTOR_WARN > warn0)); then
      mark="⚠"
      detail="$((DOT_DOCTOR_WARN - warn0)) warning(s)"
    fi
    names+=("$name") marks+=("$mark") details+=("$detail")
  done
  ((${#names[@]} > 0)) || return 0
  __print_header "Summary"
  local i
  for i in "${!names[@]}"; do
    printf '  %s %-16s %s\n' "${marks[$i]}" "${names[$i]}" "${details[$i]}"
  done
  printf '\n  ✓ %d ok · ⚠ %d warnings · ✗ %d failed\n' "$DOT_DOCTOR_OK" "$DOT_DOCTOR_WARN" "$DOT_DOCTOR_FAIL"
  return "$status"
}
