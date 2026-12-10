setup() {
  load ../tests/test-helpers
  dot_test_setup
  BREWFILE="${BATS_TEST_TMPDIR}/Brewfile"
  cat >"$BREWFILE" <<'EOF'
tap "owner/repo"

brew "bat"
# fast grep
brew "ripgrep"

cask "ghostty"
cask "zed"
EOF
}

@test "__parse_brewfile_entry reads brew and cask lines, ignores comments" {
  run __parse_brewfile_entry 'brew "bat", link: true'
  [ "$output" = $'brew\tbat' ]
  run __parse_brewfile_entry 'cask "zed"'
  [ "$output" = $'cask\tzed' ]
  run __parse_brewfile_entry '# brew "nope"'
  [ "$status" -eq 1 ]
  run __parse_brewfile_entry ''
  [ "$status" -eq 1 ]
}

@test "__brewfile_insert_line keeps entries sorted and groups brews before casks" {
  __brewfile_insert_line brew 'brew "fd"' "find files"
  __brewfile_insert_line cask 'cask "alfred"'
  run cat "$BREWFILE"
  [[ "$output" == *$'brew "bat"\n# find files\nbrew "fd"\n# fast grep\nbrew "ripgrep"'* ]]
  [[ "$output" == *$'cask "alfred"\ncask "ghostty"'* ]]
}

@test "__brewfile_has_entry matches type and name" {
  __brewfile_has_entry brew bat
  ! __brewfile_has_entry cask bat
  ! __brewfile_has_entry brew nope
}

@test "__brewfile_npm_without_node flags npm entries without brew node" {
  ! __brewfile_npm_without_node
  echo 'npm "cf"' >>"$BREWFILE"
  __brewfile_npm_without_node
  echo '# brew "node"' >>"$BREWFILE"
  __brewfile_npm_without_node
  echo 'brew "node@24"' >>"$BREWFILE"
  ! __brewfile_npm_without_node
  sed -i.bak 's/node@24/node/' "$BREWFILE"
  ! __brewfile_npm_without_node
}

@test "__brewfile_ensure_tap adds a missing tap and leaves an existing one" {
  __brewfile_ensure_tap "owner/repo/thing"
  [ "$(grep -c '^tap' "$BREWFILE")" -eq 1 ]
  __brewfile_ensure_tap "aaa/bbb/thing"
  [ "$(head -1 "$BREWFILE")" = 'tap "aaa/bbb", trusted: true' ]
}
