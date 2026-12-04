# Shared bats helpers. Sourcing bin/dot defines every function and runs nothing.
DOT_TEST_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
export DOT_TEST_ROOT

# Fresh HOME and lock dir per test so nothing touches the real machine.
dot_test_setup() {
  export HOME="${BATS_TEST_TMPDIR}/home"
  mkdir -p "$HOME"
  export DOT_LOCK_DIR="${BATS_TEST_TMPDIR}/run.lock"
  export NO_COLOR=1
  # shellcheck disable=SC1091
  source "${DOT_TEST_ROOT}/dot/bin/dot"
}
