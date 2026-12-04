setup() {
  load ../tests/test-helpers
  dot_test_setup
}

@test "the lock is exclusive while its owner is alive" {
  mkdir -p "$DOT_LOCK_DIR"
  sleep 30 &
  local other=$!
  echo "$other" >"${DOT_LOCK_DIR}/pid"
  run __acquire_run_lock
  kill "$other"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Another dot run holds the lock"* ]]
}

@test "a dead owner's lock is taken over, and release removes it" {
  mkdir -p "$DOT_LOCK_DIR"
  echo 999999 >"${DOT_LOCK_DIR}/pid"
  __acquire_run_lock
  [ "$(cat "${DOT_LOCK_DIR}/pid")" = "$$" ]
  __release_run_lock
  [ ! -e "$DOT_LOCK_DIR" ]
}
