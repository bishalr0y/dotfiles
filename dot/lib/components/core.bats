setup() {
  load ../../tests/test-helpers
  dot_test_setup
}

@test "__normalize_path resolves . and .. lexically" {
  [ "$(__normalize_path /a/b/../c/./d)" = "/a/c/d" ]
  [ "$(__normalize_path /a/..)" = "/" ]
  [ "$(__normalize_path "")" = "/" ]
}

@test "nvim tool checks run the binary, so a broken one is reported" {
  local bin="${BATS_TEST_TMPDIR}/bin"
  mkdir -p "$bin"
  for t in rg fd lazygit; do printf '#!/bin/sh\nexit 0\n' >"$bin/$t"; chmod +x "$bin/$t"; done
  printf '#!/bin/sh\nexit 1\n' >"$bin/tree-sitter"
  chmod +x "$bin/tree-sitter"
  PATH="${bin}:/usr/bin:/bin" run __core_check_nvim_tools
  [[ "$output" == *"✓"*"ripgrep"* ]]
  [[ "$output" == *"✓"*"lazygit"* ]]
  [[ "$output" == *"⚠"*"tree-sitter"* ]]
  [[ "$output" == *"package sync"* ]]
}
