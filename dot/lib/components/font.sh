# shellcheck shell=bash
# Private fonts listed in fonts/sources.txt.
FONT_SOURCES_FILE="${DOTFILES_DIR}/fonts/sources.txt"
__define_component font all optional "private fonts" install-only

__install_fonts() {
  if [[ ! -f "$FONT_SOURCES_FILE" ]]; then
    __print_warning "No ${FONT_SOURCES_FILE}; skipping fonts"
    return 0
  fi
  local github_key repo_urls=() repo font_temp_dir font_install_dir font_count=0
  if ! github_key="$(__github_ssh_key)"; then
    __print_warning "SSH key not found; skipping private fonts"
    return 0
  fi
  if ! __confirm "Have you added the SSH key to GitHub (for private font repos)?" n; then
    __print_warning "Skipping font installation"
    return 0
  fi
  while IFS= read -r repo || [[ -n "$repo" ]]; do
    repo="${repo%%#*}"
    repo="${repo//[[:space:]]/}"
    [[ -z "$repo" ]] && continue
    repo_urls+=("$repo")
  done <"$FONT_SOURCES_FILE"
  if ((${#repo_urls[@]} == 0)); then
    __print_info "No font repos listed in fonts/sources.txt"
    return 0
  fi
  font_install_dir="${HOME}/Library/Fonts"
  [[ "$DOT_OS" == "linux" ]] && font_install_dir="${HOME}/.local/share/fonts"
  mkdir -p "$font_install_dir"
  for repo in "${repo_urls[@]}"; do
    font_temp_dir="$(mktemp -d)" || return 1
    __print_info "Cloning ${repo}..."
    if GIT_SSH_COMMAND="ssh -i '${github_key}' -o IdentitiesOnly=yes" git clone --depth 1 "$repo" "$font_temp_dir"; then
      while IFS= read -r -d '' font_file; do
        cp "$font_file" "$font_install_dir/"
        ((font_count++)) || true
      done < <(find "$font_temp_dir" -type f \( -name '*.otf' -o -name '*.ttf' \) -print0)
      __print_success "Fonts from ${repo##*/}"
    else
      __print_error "Failed to clone ${repo}"
    fi
    rm -rf "$font_temp_dir"
  done
  if ((font_count > 0)); then
    [[ "$DOT_OS" == "linux" ]] && __command_exists fc-cache && fc-cache -f "$font_install_dir" >/dev/null
    __print_success "Installed ${font_count} font file(s) → ${font_install_dir}"
  else
    __print_warning "No .otf/.ttf files found in configured repos"
  fi
}

component_font_install() {
  __install_fonts
}

component_font_check() {
  if [[ -f "$FONT_SOURCES_FILE" ]] && grep -qv '^[[:space:]]*#' "$FONT_SOURCES_FILE" 2>/dev/null; then
    local font_count
    font_count="$(find "${HOME}/Library/Fonts" -maxdepth 1 \( -name '*.otf' -o -name '*.ttf' \) 2>/dev/null | wc -l | tr -d ' ')"
    if [[ "$font_count" -gt 0 ]]; then
      __doctor_ok "Fonts in ~/Library/Fonts (${font_count} files)"
    else
      __doctor_warn "fonts/sources.txt configured but no fonts in ~/Library/Fonts" "run: ${SCRIPT_NAME} init --only font"
    fi
  else
    __doctor_ok "No private fonts configured"
  fi
}
