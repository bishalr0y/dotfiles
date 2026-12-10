# shellcheck shell=bash
cmd_package_add() {
  local package_name="${1:-}" package_type="auto" no_install=false
  shift || true
  while [[ $# -gt 0 ]]; do
    case "$1" in
      brew | cask) package_type="$1"; shift ;;
      --no-install) no_install=true; shift ;;
      *)
        __print_error "Unknown option: $1"
        return 1
        ;;
    esac
  done
  __require_brewfile || return 1
  [[ -z "$package_name" ]] && {
    __print_error "Usage: dot package add <name> [brew|cask] [--no-install]"
    return 1
  }
  if [[ "$package_type" == auto ]]; then
    package_type="$(__brewfile_package_type "$package_name")"
    __print_info "Detected: ${package_type}"
  fi
  if [[ "$package_type" != brew && "$package_type" != cask ]]; then
    __print_error "Type must be brew or cask (go/npm: edit Brewfile by hand)"
    return 1
  fi
  if __brewfile_has_entry "$package_type" "$package_name"; then
    __print_warning "Already in Brewfile: ${package_name}"
    return 0
  fi
  if [[ "$no_install" == false ]]; then
    if [[ "$package_type" == brew ]]; then
      brew install "$package_name" || return 1
    else
      brew install --cask "$package_name" || return 1
    fi
  fi
  __brewfile_add_entry "$package_type" "$package_name"
  __print_success "Added ${package_type} \"${package_name}\" to Brewfile"
}

cmd_package_remove() {
  local package_name="${1:-}" no_uninstall=false
  shift || true
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-uninstall) no_uninstall=true; shift ;;
      *)
        __print_error "Unknown option: $1"
        return 1
        ;;
    esac
  done
  __require_brewfile || return 1
  [[ -z "$package_name" ]] && {
    __print_error "Usage: dot package remove <name> [--no-uninstall]"
    return 1
  }
  local escaped line removed=false package_type="" temp
  escaped="$(printf '%s' "$package_name" | sed 's/[.[\*^$()+?{|\\]/\\&/g')"
  temp="$(mktemp)"
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" =~ ^[[:space:]]*(brew|cask)[[:space:]]+\"${escaped}\" ]]; then
      removed=true
      package_type="${BASH_REMATCH[1]}"
      continue
    fi
    printf '%s\n' "$line" >>"$temp"
  done <"$BREWFILE"
  if [[ "$removed" == false ]]; then
    rm -f "$temp"
    __print_error "Not found in Brewfile: ${package_name}"
    return 1
  fi
  mv "$temp" "$BREWFILE"
  if [[ "$no_uninstall" == false ]]; then
    if [[ "$package_type" == brew ]]; then
      brew uninstall "$package_name" 2>/dev/null || __print_warning "brew uninstall failed (may not be installed)"
    else
      brew uninstall --cask "$package_name" 2>/dev/null || __print_warning "cask uninstall failed"
    fi
  fi
  __print_success "Removed ${package_name} from Brewfile"
}

# dot package: what differs between this Mac and the Brewfile.
cmd_package_status() {
  __require_no_args "package" "$@" || return 1
  __require_brewfile || return 1
  local missing extras in_sync=true
  if __brewfile_npm_without_node; then
    in_sync=false
    __print_warning "Brewfile has npm entries but no brew \"node\"; removing whatever pulled Node in would break them"
    __print_info "Run: ${SCRIPT_NAME} package add node"
  fi
  missing="$(__brewfile_missing_lines)" || return 1
  extras="$(__brewfile_extras_lines)"
  if [[ -n "$missing" ]]; then
    in_sync=false
    __print_warning "In Brewfile, not installed:"
    __print_package_lines "$missing"
  elif ! __brew_bundle check >/dev/null 2>&1; then
    in_sync=false
    __print_warning "Some go/cargo/npm Brewfile entries are not installed"
  fi
  if [[ -n "$extras" ]]; then
    in_sync=false
    __print_warning "Installed, not in Brewfile:"
    __print_package_lines "$extras"
  fi
  if [[ "$in_sync" == true ]]; then
    __print_success "This Mac matches the Brewfile"
  else
    __print_info "Run: ${SCRIPT_NAME} package sync"
  fi
}

# dot package sync: install what the Brewfile lists, then offer to record
# what is installed but not listed.
cmd_package_sync() {
  local assume_yes=false
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -y | --yes) assume_yes=true; shift ;;
      *)
        __print_error "Unknown option: $1"
        __print_info "Usage: ${SCRIPT_NAME} package sync [--yes]"
        return 1
        ;;
    esac
  done
  __require_brewfile || return 1
  local status=0

  if ! __brew_bundle check >/dev/null 2>&1; then
    __print_info "Installing what the Brewfile lists..."
    if __brew_bundle install; then
      __print_success "Brewfile installed"
    else
      __print_error "Some Brewfile entries failed to install; run ${SCRIPT_NAME} package sync again to retry"
      status=1
    fi
  fi

  local extras package_type package_name answer added=0
  extras="$(__brewfile_extras_lines)"
  if [[ -z "$extras" ]]; then
    [[ "$status" == 0 ]] && __print_success "This Mac matches the Brewfile"
    return "$status"
  fi
  __print_info "Installed, not in Brewfile:"
  __print_package_lines "$extras"
  if [[ "$assume_yes" == false ]]; then
    if [[ ! -t 0 ]]; then
      __print_info "Not a terminal; run ${SCRIPT_NAME} package sync --yes to add them"
      return "$status"
    fi
    read -r -p "Add them to the Brewfile? [y/N] " answer
    if [[ ! "$answer" =~ ^[Yy] ]]; then
      __print_info "Left the Brewfile unchanged"
      return "$status"
    fi
  fi
  while IFS=$'\t' read -r package_type package_name; do
    [[ -z "$package_type" ]] && continue
    __brewfile_has_entry "$package_type" "$package_name" && continue
    __brewfile_add_entry "$package_type" "$package_name"
    ((added++)) || true
  done < <(printf '%s\n' "$extras" | LC_ALL=C sort -t $'\t' -k1,1 -k2,2)
  __print_success "Added ${added} package(s) to the Brewfile"
  return "$status"
}

cmd_package() {
  local sub="${1:-status}"
  shift || true
  case "$sub" in
    status) cmd_package_status "$@" ;;
    sync) cmd_package_sync "$@" ;;
    add) cmd_package_add "$@" ;;
    remove) cmd_package_remove "$@" ;;
    list | update)
      __print_error "'${SCRIPT_NAME} package ${sub}' was removed; use '${SCRIPT_NAME} package' or '${SCRIPT_NAME} update'"
      return 1
      ;;
    -h | --help | help)
      cat <<EOF
${SCRIPT_NAME} package — keep this Mac and ${BREWFILE} matching

  ${SCRIPT_NAME} package                          show what doesn't match
  ${SCRIPT_NAME} package sync [--yes]             install what's missing, offer to record extras
  ${SCRIPT_NAME} package add <name> [brew|cask]   install one and add it    (--no-install: only edit)
  ${SCRIPT_NAME} package remove <name>            uninstall one and drop it (--no-uninstall: only edit)
EOF
      ;;
    *)
      __print_error "Unknown package subcommand: ${sub}"
      return 1
      ;;
  esac
}
