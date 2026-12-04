setup() {
  load ../../tests/test-helpers
  dot_test_setup
}

@test "__normalize_path resolves . and .. lexically" {
  [ "$(__normalize_path /a/b/../c/./d)" = "/a/c/d" ]
  [ "$(__normalize_path /a/..)" = "/" ]
  [ "$(__normalize_path "")" = "/" ]
}
