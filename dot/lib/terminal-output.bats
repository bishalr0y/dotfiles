setup() {
  load ../tests/test-helpers
  dot_test_setup
}

@test "__confirm takes the default when headless or not on a tty" {
  DOT_HEADLESS=true
  run __confirm "Go?" y
  [ "$status" -eq 0 ]
  run __confirm "Go?" n
  [ "$status" -eq 1 ]
}

@test "__try warns and returns the failing status" {
  run __try "the step" bash -c 'exit 3'
  [ "$status" -eq 3 ]
  [[ "$output" == *"the step failed"* ]]
  run __try "the step" true
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "__require_no_args rejects extra arguments" {
  run __require_no_args thing extra
  [ "$status" -eq 1 ]
  run __require_no_args thing
  [ "$status" -eq 0 ]
}
