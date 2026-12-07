# shellcheck shell=bash
# Repo health: git, the dotfiles checkout, uncommitted changes under home/,
# and broken symlinks dotfiles owns. Nothing to install.
__define_component core all required "git, repo, symlinks"

# Lexically normalize an absolute path (resolve . / .. without touching the
# filesystem, so it also works for broken symlink targets).
__normalize_path() {
  local path="$1" part
  local -a parts=() out=()
  if [[ -z "$path" ]]; then
    printf '/\n'
    return 0
  fi
  IFS='/' read -r -a parts <<<"$path"
  if ((${#parts[@]} == 0)); then
    printf '/\n'
    return 0
  fi
  for part in "${parts[@]}"; do
    case "$part" in
      ''|.) ;;
      ..)
        if ((${#out[@]} > 0)); then
          unset "out[$(( ${#out[@]} - 1 ))]"
        fi
        ;;
      *) out+=("$part") ;;
    esac
  done
  if ((${#out[@]} == 0)); then
    printf '/\n'
    return 0
  fi
  local IFS='/'
  printf '/%s\n' "${out[*]}"
}

# Only broken links that dotfiles owns are actionable: stow links into this
# repo and entries in ~/.local/bin. App-managed dirs (Docker Desktop plugins,
# caches, app bundles) are their installer's problem, not ours. Use
# `dot doctor --all` to list those too.
__doctor_broken_symlinks() {
  local scan_all="${1:-false}" link target
  local -a owned=() ignored=()
  while IFS= read -r -d '' link; do
    [[ -e "$link" ]] && continue
    target="$(readlink "$link" 2>/dev/null)" || continue
    [[ "$target" != /* ]] && target="$(dirname "$link")/${target}"
    target="$(__normalize_path "$target")"
    case "${link}:${target}" in
      "${HOME}/.local/bin/"*|*:"${DOTFILES_DIR}"/*) owned+=("$link") ;;
      *) ignored+=("$link") ;;
    esac
  done < <(find "${HOME}" -maxdepth 3 -type l -print0 2>/dev/null)

  local status=0
  if ((${#owned[@]} > 0)); then
    __print_warning "${#owned[@]} broken symlink(s) owned by dotfiles:"
    printf '    %s\n' "${owned[@]}"
    status=1
  else
    __print_success "No broken dotfiles symlinks"
  fi
  if [[ "$scan_all" == "true" ]] && ((${#ignored[@]} > 0)); then
    __print_info "${#ignored[@]} broken symlink(s) outside dotfiles (ignored):"
    printf '    %s\n' "${ignored[@]}"
  fi
  return "$status"
}

component_core_install() {
  if ! __command_exists git; then
    __print_error "git is required"
    return 1
  fi
  __print_success "git"
}

# Tools the Neovim config shells out to. Run each one: a command can exist and
# still be broken (e.g. an npm package whose binary was never downloaded).
__core_check_nvim_tools() {
  local hint="run: ${SCRIPT_NAME} package sync"
  __doctor_check --warn --hint "$hint" "ripgrep (nvim grep)" rg --version
  __doctor_check --warn --hint "$hint" "fd (nvim file finder)" fd --version
  __doctor_check --warn --hint "$hint" "lazygit" lazygit --version
  __doctor_check --warn --hint "$hint" "tree-sitter (nvim parsers)" tree-sitter --version
}

component_core_check() {
  __print_info "Platform: ${DOT_OS:-unknown}"
  __doctor_check "git" __command_exists git
  __doctor_check --warn "Dotfiles repo: ${DOTFILES_DIR}" test -d "${DOTFILES_DIR}/.git"
  __doctor_check --warn "nvim" __command_exists nvim
  __core_check_nvim_tools
  __doctor_check --warn "jq" __command_exists jq
  if __doctor_broken_symlinks "${DOT_DOCTOR_ALL:-false}"; then
    DOT_DOCTOR_OK=$((DOT_DOCTOR_OK + 1))
  else
    DOT_DOCTOR_WARN=$((DOT_DOCTOR_WARN + 1))
  fi
  local dirty_home
  dirty_home="$(git -C "$DOTFILES_DIR" status --porcelain -- home 2>/dev/null || true)"
  if [[ -n "$dirty_home" ]]; then
    __doctor_warn "Uncommitted changes under home/ (an installer may have rewritten a stowed file):"
    sed 's/^/    /' <<<"$dirty_home"
  else
    __doctor_ok "No uncommitted changes under home/"
  fi
}
