setup() {
  load ../../tests/test-helpers
  dot_test_setup
  FAKE_BIN="${BATS_TEST_TMPDIR}/bin"
  mkdir -p "$FAKE_BIN"
  export PATH="${FAKE_BIN}:/usr/bin:/bin"
  export CF_LOG="${BATS_TEST_TMPDIR}/cf.log"
  export CF_COMPLETION_FILE="${BATS_TEST_TMPDIR}/completions/cf.zsh"
  DOT_OS=darwin
}

fake_tool() {
  printf '#!/bin/sh\n%s\n' "${2:-exit 0}" >"${FAKE_BIN}/$1"
  chmod +x "${FAKE_BIN}/$1"
}

# cf that logs its args and writes the completion file like the real one.
fake_cf() {
  fake_tool brew "echo '${BATS_TEST_TMPDIR}/homebrew'"
  fake_tool cf 'echo "$@" >>"$CF_LOG"
[ "$1" = complete ] && mkdir -p "$(dirname "$CF_COMPLETION_FILE")" && : >"$CF_COMPLETION_FILE"
'"${1:-exit 0}"
}

@test "cloudflare runs after homebrew, which installs cf from the Brewfile" {
  local order=" ${DOT_COMPONENT_ORDER[*]} "
  [[ "$order" == *" homebrew cloudflare "* ]]
}

@test "init installs zsh completions" {
  fake_cf
  run component_cloudflare_install
  [ "$status" -eq 0 ]
  grep -qx 'complete zsh --install' "$CF_LOG"
  [ -f "$CF_COMPLETION_FILE" ]
}

@test "init fails with a package sync hint when cf is missing" {
  fake_tool brew
  run component_cloudflare_install
  [ "$status" -eq 1 ]
  [[ "$output" == *"package sync"* ]]
}

@test "update self-updates cf, then regenerates completions" {
  fake_cf
  run component_cloudflare_update
  [ "$status" -eq 0 ]
  [ "$(head -1 "$CF_LOG")" = "self-update" ]
  grep -qx 'complete zsh --install' "$CF_LOG"
}

@test "update still regenerates completions when self-update fails" {
  fake_cf '[ "$1" = self-update ] && exit 1; exit 0'
  run component_cloudflare_update
  [ "$status" -eq 0 ]
  [[ "$output" == *"self-update failed"* ]]
  grep -qx 'complete zsh --install' "$CF_LOG"
}

@test "check warns about missing completions with an init hint" {
  fake_cf
  run component_cloudflare_check
  [ "$status" -eq 0 ]
  [[ "$output" == *"✓"*"cf"* ]]
  [[ "$output" == *"⚠"*"completions"* ]]
  [[ "$output" == *"init --only cloudflare"* ]]
}
