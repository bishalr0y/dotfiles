setup() {
  load ../tests/test-helpers
  dot_test_setup
}

@test "every component in the order has a file with install and check" {
  local name
  for name in "${DOT_COMPONENT_ORDER[@]}"; do
    [ -f "${DOT_TEST_ROOT}/dot/lib/components/${name}.sh" ]
    declare -F "component_${name}_install" >/dev/null
    declare -F "component_${name}_check" >/dev/null
  done
}

@test "every file in lib/components/ is in the order" {
  local file name
  for file in "${DOT_TEST_ROOT}"/dot/lib/components/*.sh; do
    name="$(basename "$file" .sh)"
    __component_exists "$name"
  done
}

@test "every component declares platform, required and a description" {
  local name
  for name in "${DOT_COMPONENT_ORDER[@]}"; do
    [[ "$(__component_attr "$name" PLATFORM)" =~ ^(all|darwin|linux)$ ]]
    [[ "$(__component_attr "$name" REQUIRED)" =~ ^(required|optional)$ ]]
    [ -n "$(__component_attr "$name" DESCRIPTION)" ]
  done
}

@test "--only and --skip are validated against the registry" {
  run __validate_component_names --only "stow,pi"
  [ "$status" -eq 0 ]
  run __validate_component_names --only "stow,nope"
  [ "$status" -eq 1 ]
  [[ "$output" == *"unknown component 'nope'"* ]]
}

@test "__component_selected honours platform, --only and --skip" {
  DOT_OS=linux
  ! __component_selected homebrew
  __component_selected stow
  DOT_ONLY="pi"
  ! __component_selected stow
  __component_selected pi
  DOT_ONLY=""
  DOT_SKIP="stow"
  ! __component_selected stow
}

@test "__selection_option parses --only=, --skip and --dry-run" {
  DOT_ONLY="" DOT_SKIP="" DOT_DRY_RUN=false
  __selection_option --only=rex,pi
  [ "$DOT_ONLY" = "rex,pi" ]
  __selection_option --skip bun
  [ "$DOT_OPT_SHIFT" -eq 2 ]
  [ "$DOT_SKIP" = "bun" ]
  __selection_option --dry-run
  [ "$DOT_DRY_RUN" = true ]
  run __selection_option --unknown
  [ "$status" -eq 1 ]
  run __selection_option --only
  [ "$status" -eq 2 ]
}
