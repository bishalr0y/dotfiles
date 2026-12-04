setup() {
  load ../tests/test-helpers
  dot_test_setup
  SCRIPT_URL="file://${BATS_TEST_TMPDIR}/install.sh"
  cat >"${BATS_TEST_TMPDIR}/install.sh" <<'EOF'
echo "args: $*"
echo "env: ${DOT_TEST_VAR:-unset}"
EOF
}

@test "__download_url writes to a file and to stdout" {
  __download_url "$SCRIPT_URL" "${BATS_TEST_TMPDIR}/out.sh"
  cmp "${BATS_TEST_TMPDIR}/out.sh" "${BATS_TEST_TMPDIR}/install.sh"
  run __download_url "$SCRIPT_URL"
  [[ "$output" == *"args:"* ]]
}

@test "__run_remote_installer runs the downloaded script with args and env" {
  DOT_TEST_VAR=yes run __run_remote_installer "$SCRIPT_URL" bash -s one two
  [ "$status" -eq 0 ]
  [[ "$output" == *"env: yes"* ]]
}

@test "__run_remote_installer fails without running anything when the download fails" {
  run __run_remote_installer "file://${BATS_TEST_TMPDIR}/missing.sh" bash
  [ "$status" -eq 1 ]
  [[ "$output" == *"Could not download"* ]]
}
