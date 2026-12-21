# shellcheck shell=bash
# Claude Code CLI (Homebrew cask claude-code@latest) for pi-claude-code.
# pi-claude-code declares no minimum; 2.1.265 is the floor kept from the old
# pi-claude-cli extension.
__define_component claude_code darwin required "Claude Code CLI (pi-claude-code)"

readonly DOT_CLAUDE_CODE_CASK="claude-code@latest"
readonly DOT_CLAUDE_CODE_MIN_VERSION="2.1.265"

__claude_code_configured() {
  [[ "$DOT_OS" == "darwin" ]] && [[ -f "$BREWFILE" ]] && __brewfile_has_entry cask "$DOT_CLAUDE_CODE_CASK"
}

__claude_code_parse_version() {
  local out="$1"
  if [[ "$out" =~ ([0-9]+\.[0-9]+\.[0-9]+) ]]; then
    printf '%s\n' "${BASH_REMATCH[1]}"
    return 0
  fi
  return 1
}

__version_at_least() {
  local version="$1" floor="$2"
  [[ "$(printf '%s\n%s\n' "$floor" "$version" | sort -V | head -n1)" == "$floor" ]]
}

__claude_code_binary() {
  __brew_ensure_path
  local prefix
  prefix="$(brew --prefix 2>/dev/null)" || return 1
  PATH="${prefix}/bin:${PATH}"
  command -v claude 2>/dev/null
}

__claude_code_version_triplet() {
  local bin="$1" out
  out="$("$bin" --version 2>/dev/null)" || return 1
  __claude_code_parse_version "$out"
}

__claude_code_broken_cask() {
  __brew_ensure_path
  __command_exists brew || return 1
  brew list --cask "$DOT_CLAUDE_CODE_CASK" >/dev/null 2>&1 || return 1
  local bin
  bin="$(__claude_code_binary)" || return 0
  __claude_code_version_triplet "$bin" >/dev/null 2>&1 && return 1
  return 0
}

__claude_code_reinstall() {
  __brew_ensure_path
  if ! __command_exists brew; then
    __print_error "Homebrew not found"
    return 1
  fi
  __print_info "Reinstalling ${DOT_CLAUDE_CODE_CASK} (restores the claude binary)..."
  if brew reinstall --cask "$DOT_CLAUDE_CODE_CASK"; then
    hash -r 2>/dev/null || true
    __print_success "Claude Code cask reinstalled"
    return 0
  fi
  __print_error "brew reinstall --cask ${DOT_CLAUDE_CODE_CASK} failed"
  return 1
}

# Install/update: ensure the cask is linked and `claude --version` is readable.
__claude_code_ensure() {
  if ! __claude_code_configured; then
    return 0
  fi
  __brew_ensure_path
  local bin version
  if __claude_code_broken_cask; then
    __print_warning "Cask ${DOT_CLAUDE_CODE_CASK} is installed but claude is missing or broken"
    __claude_code_reinstall || return 1
  fi
  bin="$(__claude_code_binary)" || {
    __print_error "claude not on PATH (expected via ${DOT_CLAUDE_CODE_CASK})"
    __print_info "Run: brew install --cask ${DOT_CLAUDE_CODE_CASK}  or  ${SCRIPT_NAME} package sync"
    return 1
  }
  if ! version="$(__claude_code_version_triplet "$bin")"; then
    __print_error "claude --version did not return a version (${bin})"
    __print_info "Try: brew reinstall --cask ${DOT_CLAUDE_CODE_CASK}"
    return 1
  fi
  if ! __version_at_least "$version" "$DOT_CLAUDE_CODE_MIN_VERSION"; then
    __print_error "Claude Code ${version} is older than ${DOT_CLAUDE_CODE_MIN_VERSION} (pi-claude-code)"
    __print_info "Run: ${SCRIPT_NAME} update  (Homebrew owns upgrades; do not use claude update)"
    return 1
  fi
  __print_success "Claude Code ${version} (${bin})"
  return 0
}

component_claude_code_install() {
  __claude_code_ensure
}

component_claude_code_update() {
  __claude_code_ensure
}

component_claude_code_check() {
  if ! __claude_code_configured; then
    __doctor_ok "Claude Code cask not in Brewfile (skipped)"
    return 0
  fi
  __brew_ensure_path
  if ! __command_exists brew; then
    __doctor_warn "Claude Code: Homebrew missing" "run: ${SCRIPT_NAME} init --only homebrew"
    return 0
  fi
  local bin version auth_json logged_in
  if __claude_code_broken_cask; then
    __doctor_fail "Claude Code cask broken (no working claude)" \
      "run: ${SCRIPT_NAME} update --only claude_code  or  brew reinstall --cask ${DOT_CLAUDE_CODE_CASK}"
    return 0
  fi
  bin="$(__claude_code_binary)" || {
    __doctor_fail "claude not on PATH" \
      "run: ${SCRIPT_NAME} package sync  or  brew install --cask ${DOT_CLAUDE_CODE_CASK}"
    return 0
  }
  if ! version="$(__claude_code_version_triplet "$bin")"; then
    __doctor_fail "claude --version unreadable" "run: brew reinstall --cask ${DOT_CLAUDE_CODE_CASK}"
    return 0
  fi
  if ! __version_at_least "$version" "$DOT_CLAUDE_CODE_MIN_VERSION"; then
    __doctor_fail "Claude Code ${version} < ${DOT_CLAUDE_CODE_MIN_VERSION}" "run: ${SCRIPT_NAME} update"
    return 0
  fi
  __doctor_ok "Claude Code ${version} (${bin})"
  if __command_exists jq; then
    auth_json="$(PATH="$(dirname "$bin"):${PATH}" "$bin" auth status 2>/dev/null)" || auth_json=""
    logged_in="$(jq -r '.loggedIn // false' <<<"$auth_json" 2>/dev/null)" || logged_in=""
    if [[ "$logged_in" == "true" ]]; then
      __doctor_ok "Claude subscription login"
    else
      __doctor_warn "Claude not logged in" "run: claude auth login"
    fi
  else
    __doctor_warn "jq not installed (skipping claude auth check)" "brew install jq"
  fi
}