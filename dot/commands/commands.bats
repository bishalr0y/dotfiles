setup() {
  load ../tests/test-helpers
  dot_test_setup
  DOT="${DOT_TEST_ROOT}/dot/bin/dot"
}

@test "dot --version and help" {
  run "$DOT" --version
  [ "$status" -eq 0 ]
  [[ "$output" == "dot "* ]]
  run "$DOT" help
  [ "$status" -eq 0 ]
  [[ "$output" == *"components"* ]]
}

@test "unknown command fails; removed commands point at package" {
  run "$DOT" nope
  [ "$status" -eq 1 ]
  run "$DOT" check-packages
  [ "$status" -eq 1 ]
  [[ "$output" == *"was removed"* ]]
}

@test "dot components lists every component in order" {
  run "$DOT" components
  [ "$status" -eq 0 ]
  local name
  for name in "${DOT_COMPONENT_ORDER[@]}"; do
    [[ "$output" == *"$name"* ]]
  done
}

@test "update --dry-run and init --dry-run change nothing and take no lock" {
  run "$DOT" update --dry-run --only stow,pi
  [ "$status" -eq 0 ]
  [[ "$output" == *"would git pull"* ]]
  [[ "$output" == *"would update stow"* ]]
  [[ "$output" != *"would update bun"* ]]
  run "$DOT" init --dry-run --headless
  [ "$status" -eq 0 ]
  [[ "$output" != *"ssh_key"* ]]
  [ ! -e "$DOT_LOCK_DIR" ]
}

@test "init keeps --skip-ssh and --skip-font" {
  run "$DOT" init --dry-run --skip-ssh --skip-font
  [[ "$output" != *"ssh_key"* ]]
  [[ "$output" != *"font"* ]]
}

@test "unknown components and options are rejected" {
  run "$DOT" update --only nope
  [ "$status" -eq 1 ]
  run "$DOT" update --bogus
  [ "$status" -eq 1 ]
  run "$DOT" init --bogus
  [ "$status" -eq 1 ]
}

@test "dot works when reached through a symlink" {
  ln -s "$DOT" "${BATS_TEST_TMPDIR}/dot-link"
  run "${BATS_TEST_TMPDIR}/dot-link" --version
  [ "$status" -eq 0 ]
}

@test "dot link and unlink manage a PATH symlink" {
  [ ! -w /usr/local/bin ] || skip "would touch the real /usr/local/bin"
  mkdir -p "${HOME}/.local/bin"
  run "$DOT" link
  [ "$status" -eq 0 ]
  { [ -L "${HOME}/.local/bin/dot" ] || [ -L /usr/local/bin/dot ]; }
  [ "$(readlink "${HOME}/.local/bin/dot" 2>/dev/null || readlink /usr/local/bin/dot)" = "${DOT_TEST_ROOT}/dot/bin/dot" ]
  run "$DOT" unlink
}
