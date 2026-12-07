setup() {
  load ../../tests/test-helpers
  dot_test_setup
  FAKE_BIN="${BATS_TEST_TMPDIR}/bin"
  mkdir -p "$FAKE_BIN"
  export PATH="${FAKE_BIN}:/usr/bin:/bin"
  RUST_CARGO_HOME="${BATS_TEST_TMPDIR}/cargo"
}

fake_tool() {
  printf '#!/bin/sh\n%s\n' "${2:-exit 0}" >"${FAKE_BIN}/$1"
  chmod +x "${FAKE_BIN}/$1"
}

@test "rust installs before homebrew so Brewfile cargo entries have cargo" {
  local order=" ${DOT_COMPONENT_ORDER[*]} "
  [[ "$order" == *" rust homebrew "* ]]
}

@test "rust check warns with an init hint when rustup is missing" {
  run component_rust_check
  [ "$status" -eq 0 ]
  [[ "$output" == *"⚠"*"rustup"* ]]
  [[ "$output" == *"init --only rust"* ]]
  [[ "$output" != *"rust-analyzer"* ]]
}

@test "rust check runs each tool, so a broken rust-analyzer is reported" {
  fake_tool rustup
  fake_tool cargo
  fake_tool rust-analyzer "exit 1"
  run component_rust_check
  [[ "$output" == *"✓"*"rustup"* ]]
  [[ "$output" == *"✓"*"cargo"* ]]
  [[ "$output" == *"⚠"*"rust-analyzer"* ]]
  [[ "$output" == *"✓"*"clippy"* ]]
}

@test "rust install skips the installer when rustup exists and adds components" {
  fake_tool rustup 'echo "$@" >>"$HOME/rustup.log"'
  run component_rust_install
  [ "$status" -eq 0 ]
  [[ "$output" == *"rustup already installed"* ]]
  grep -q "component add rust-analyzer rust-src clippy rustfmt" "$HOME/rustup.log"
}

@test "rust components drop rust-docs when it is installed" {
  fake_tool rustup 'echo "$@" >>"$HOME/rustup.log"; [ "$1 $2" = "component list" ] && echo "rust-docs-aarch64-apple-darwin"; exit 0'
  run __rust_add_components
  [ "$status" -eq 0 ]
  grep -q "component remove rust-docs" "$HOME/rustup.log"
}
