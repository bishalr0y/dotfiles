setup() {
  load ../tests/test-helpers
  dot_test_setup
  DOT_OS=darwin
  DOT_ONLY="" DOT_SKIP="" DOT_DRY_RUN=false
  CALLS="${BATS_TEST_TMPDIR}/calls"
  : >"$CALLS"
  DOT_COMPONENT_ORDER=(alpha beta gamma)
  __define_component alpha all required "first"
  __define_component beta all optional "second"
  __define_component gamma all required "third" install-only
  component_alpha_install() { echo "alpha install" >>"$CALLS"; }
  component_beta_install() { echo "beta install" >>"$CALLS"; }
  component_gamma_install() { echo "gamma install" >>"$CALLS"; }
  component_beta_update() { echo "beta update" >>"$CALLS"; }
}

@test "install runs components in order" {
  __run_component_phase install
  [ "$(cat "$CALLS")" = $'alpha install\nbeta install\ngamma install' ]
}

@test "update uses the update step, falls back to install, and skips install-only" {
  __run_component_phase update
  [ "$(cat "$CALLS")" = $'alpha install\nbeta update' ]
}

@test "--only and --skip limit the run" {
  DOT_ONLY="beta,gamma"
  __run_component_phase install
  [ "$(cat "$CALLS")" = $'beta install\ngamma install' ]
  : >"$CALLS"
  DOT_ONLY="" DOT_SKIP="beta"
  __run_component_phase install
  [ "$(cat "$CALLS")" = $'alpha install\ngamma install' ]
}

@test "--dry-run prints the plan and runs nothing" {
  DOT_DRY_RUN=true
  run __run_component_phase install
  [ "$status" -eq 0 ]
  [[ "$output" == *"would install alpha (required)"* ]]
  [[ "$output" == *"would install beta (optional)"* ]]
  [ ! -s "$CALLS" ]
}

@test "an optional failure warns and continues" {
  component_beta_install() { return 1; }
  run __run_component_phase install
  [ "$status" -eq 0 ]
  [[ "$output" == *"beta had issues"* ]]
  [[ "$output" == *"Finished with issues in: beta"* ]]
}

@test "a required failure stops the run" {
  component_alpha_install() { return 1; }
  run __run_component_phase install
  [ "$status" -eq 1 ]
  [[ "$output" == *"alpha failed (required)"* ]]
  [ ! -s "$CALLS" ]
}

@test "checks: a required ✗ exits 1, a ⚠ does not" {
  component_alpha_check() { __doctor_ok "fine"; }
  component_beta_check() { __doctor_warn "meh" "do a thing"; }
  component_gamma_check() { __doctor_ok "fine"; }
  run __run_component_checks
  [ "$status" -eq 0 ]
  [[ "$output" == *"⚠ beta"* ]]
  [[ "$output" == *"do a thing"* ]]

  component_alpha_check() { __doctor_fail "broken" "fix it"; }
  run __run_component_checks
  [ "$status" -eq 1 ]
  [[ "$output" == *"✗ alpha"* ]]
}

@test "__doctor_check prints ✓ on success and ⚠ with --warn on failure" {
  run __doctor_check "it works" true
  [[ "$output" == *"✓"*"it works"* ]]
  run __doctor_check --warn --hint "try this" "it fails" false
  [ "$status" -eq 1 ]
  [[ "$output" == *"⚠"*"it fails"* ]]
  [[ "$output" == *"try this"* ]]
}
