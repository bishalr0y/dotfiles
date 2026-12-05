setup() {
  load ../../tests/test-helpers
  dot_test_setup
}

@test "__claude_code_parse_version extracts semver from claude output" {
  [ "$(__claude_code_parse_version '2.1.337 (Claude Code)')" = "2.1.337" ]
  [ "$(__claude_code_parse_version '2.1.265')" = "2.1.265" ]
  run __claude_code_parse_version 'no version here'
  [ "$status" -ne 0 ]
}

@test "__version_at_least compares patch levels" {
  __version_at_least "2.1.337" "2.1.265"
  __version_at_least "2.1.265" "2.1.265"
  ! __version_at_least "2.1.264" "2.1.265"
}