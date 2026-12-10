# shellcheck shell=bash
# Brewfile parsing, editing, and drift detection (used by `dot package` and the homebrew component).

BREW_DUMP_CACHE=""

__list_contains() {
  grep -Fqx -- "$1" <<<"$2"
}

# Tap-scoped Brewfile names (tap/cask) vs short brew list tokens (cask).
__brewfile_token_name() {
  local name="$1"
  if [[ "$name" == */* ]]; then
    printf '%s' "${name##*/}"
  else
    printf '%s' "$name"
  fi
}

__brew_declared_installed() {
  local declared="$1" installed_nl="$2"
  __list_contains "$declared" "$installed_nl" && return 0
  __list_contains "$(__brewfile_token_name "$declared")" "$installed_nl" && return 0
  return 1
}

__brew_installed_declared() {
  local installed="$1" declared_nl="$2"
  __list_contains "$installed" "$declared_nl" && return 0
  local declared token
  while IFS= read -r declared; do
    [[ -z "$declared" ]] && continue
    token="$(__brewfile_token_name "$declared")"
    [[ "$token" == "$installed" ]] && return 0
  done <<<"$declared_nl"
  return 1
}

# Print the installed names not declared under any of their names. Warns (on
# stderr) when the Brewfile uses an old name. Without jq, prints all names.
__brew_drop_renamed() {
  local kind="$1" declared_nl="$2"
  shift 2
  if ! __command_exists jq; then
    printf '%s\n' "$@"
    return 0
  fi
  local filter info name other matched
  if [[ "$kind" == cask ]]; then
    filter='.casks[] | [.token, .full_token, (.old_tokens // [])[]] | @tsv'
  else
    filter='.formulae[] | [.name, .full_name, (.aliases // [])[], (.oldnames // [])[]] | @tsv'
  fi
  info="$(brew info --json=v2 "--${kind}" "$@" 2>/dev/null | jq -r "$filter" 2>/dev/null)" || info=""
  if [[ -z "$info" ]]; then
    printf '%s\n' "$@"
    return 0
  fi
  local wanted
  for wanted in "$@"; do
    matched=""
    while IFS=$'\t' read -r -a names; do
      name="${names[0]}"
      [[ "$name" == "$wanted" || "${names[1]}" == "$wanted" ]] || continue
      for other in "${names[@]:2}"; do
        if __list_contains "$other" "$declared_nl"; then
          matched="$other"
          break
        fi
      done
      break
    done <<<"$info"
    if [[ -n "$matched" ]]; then
      __print_warning "Brewfile lists \"${matched}\", now named \"${wanted}\"" >&2
    else
      printf '%s\n' "$wanted"
    fi
  done
}

# Installed formulae (top-level, brew leaves -r) and casks missing from the
# Brewfile, as "type<TAB>name" lines.
__brewfile_extras_lines() {

  if [[ "$DOT_OS" != "darwin" ]] || [[ ! -f "$BREWFILE" ]]; then
    return 0
  fi
  __brew_ensure_path
  if ! __command_exists brew; then
    return 0
  fi

  local line parsed package_type package_name leaf
  local declared_brew_nl="" declared_cask_nl="" installed_casks=""
  local declared_brew=() declared_cask=() extra_brew=() extra_cask=()
  while IFS= read -r line; do
    parsed="$(__parse_brewfile_entry "$line")" || continue
    IFS=$'\t' read -r package_type package_name <<<"$parsed"
    if [[ "$package_type" == brew ]]; then
      declared_brew+=("$package_name")
    elif [[ "$package_type" == cask ]]; then
      declared_cask+=("$package_name")
    fi
  done <"$BREWFILE"

  if ((${#declared_brew[@]} > 0)); then
    declared_brew_nl="$(printf '%s\n' "${declared_brew[@]}")"
  fi
  if ((${#declared_cask[@]} > 0)); then
    declared_cask_nl="$(printf '%s\n' "${declared_cask[@]}")"
  fi

  while IFS= read -r leaf; do
    [[ -z "$leaf" ]] && continue
    __brew_installed_declared "$leaf" "$declared_brew_nl" || extra_brew+=("$leaf")
  done < <(brew leaves -r 2>/dev/null || true)

  installed_casks="$(brew list --cask 2>/dev/null)" || installed_casks=""
  while IFS= read -r package_name; do
    [[ -z "$package_name" ]] && continue
    __brew_installed_declared "$package_name" "$declared_cask_nl" || extra_cask+=("$package_name")
  done <<<"$installed_casks"

  # Drop extras the Brewfile already lists under an old name or alias
  # (Homebrew renames and aliases formulae and casks over time).
  local kept=()
  if ((${#extra_brew[@]} > 0)); then
    while IFS= read -r leaf; do
      [[ -n "$leaf" ]] && kept+=("$leaf")
    done < <(__brew_drop_renamed formula "$declared_brew_nl" "${extra_brew[@]}")
    extra_brew=("${kept[@]+"${kept[@]}"}")
  fi
  kept=()
  if ((${#extra_cask[@]} > 0)); then
    while IFS= read -r leaf; do
      [[ -n "$leaf" ]] && kept+=("$leaf")
    done < <(__brew_drop_renamed cask "$declared_cask_nl" "${extra_cask[@]}")
    extra_cask=("${kept[@]+"${kept[@]}"}")
  fi

  if ((${#extra_brew[@]} > 0)); then
    printf 'brew\t%s\n' "${extra_brew[@]}"
  fi
  if ((${#extra_cask[@]} > 0)); then
    printf 'cask\t%s\n' "${extra_cask[@]}"
  fi
}

__report_brewfile_extras() {
  local lines package_type package_name
  lines="$(__brewfile_extras_lines)" || return 0
  [[ -z "$lines" ]] && return 0
  __print_warning "Installed but not in Brewfile:"
  while IFS=$'\t' read -r package_type package_name; do
    [[ -z "$package_type" ]] && continue
    printf '  %s  %s\n' "$package_type" "$package_name"
  done <<<"$lines"
  __print_info "Run: ${SCRIPT_NAME} package sync"
}

# brew bundle with Homebrew's bin first on PATH. Brewfile npm entries install
# into Homebrew's Node; without this, `check` asks another npm on PATH (e.g.
# Vite+) and reports them missing forever.
__brew_bundle() {
  local prefix
  prefix="$(brew --prefix)"
  PATH="${prefix}/bin:${PATH}" brew bundle "$@" --file="$BREWFILE"
}

# Brewfile npm entries install with Homebrew's npm, so Node must be declared
# itself. Left as a dependency of another formula, removing that formula
# autoremoves Node and breaks every npm entry. Succeeds when this is wrong:
# npm entries but no brew "node" (or node@NN).
__brewfile_npm_without_node() {
  local line parsed ptype pname has_npm=false
  while IFS= read -r line; do
    parsed="$(__parse_brewfile_entry "$line")" || continue
    IFS=$'\t' read -r ptype pname <<<"$parsed"
    [[ "$ptype" == brew && ( "$pname" == node || "$pname" == node@* ) ]] && return 1
    [[ "$ptype" == npm ]] && has_npm=true
  done <"$BREWFILE"
  [[ "$has_npm" == true ]]
}

__brew_ensure_path() {
  if [[ "$DOT_OS" != "darwin" ]]; then
    return 0
  fi
  if __command_exists brew; then
    return 0
  fi
  if [[ -x /opt/homebrew/bin/brew ]]; then
    # shellcheck disable=SC1091
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    # shellcheck disable=SC1091
    eval "$(/usr/local/bin/brew shellenv)"
  fi
}

__parse_brewfile_entry() {
  local line="$1"
  [[ "$line" =~ ^[[:space:]]*# ]] && return 1
  [[ -z "${line//[[:space:]]/}" ]] && return 1
  if [[ "$line" =~ ^[[:space:]]*brew[[:space:]]+\"([^\"]+)\" ]]; then
    printf 'brew\t%s\n' "${BASH_REMATCH[1]}"
    return 0
  fi
  if [[ "$line" =~ ^[[:space:]]*cask[[:space:]]+\"([^\"]+)\" ]]; then
    printf 'cask\t%s\n' "${BASH_REMATCH[1]}"
    return 0
  fi
  if [[ "$line" =~ ^[[:space:]]*go[[:space:]]+\"([^\"]+)\" ]]; then
    printf 'go\t%s\n' "${BASH_REMATCH[1]}"
    return 0
  fi
  if [[ "$line" =~ ^[[:space:]]*cargo[[:space:]]+\"([^\"]+)\" ]]; then
    printf 'cargo\t%s\n' "${BASH_REMATCH[1]}"
    return 0
  fi
  if [[ "$line" =~ ^[[:space:]]*npm[[:space:]]+\"([^\"]+)\" ]]; then
    printf 'npm\t%s\n' "${BASH_REMATCH[1]}"
    return 0
  fi
  return 1
}

__brewfile_package_type() {
  local name="$1"
  if brew info --json=v2 --formula "$name" >/dev/null 2>&1; then
    echo brew
  elif brew info --json=v2 --cask "$name" >/dev/null 2>&1; then
    echo cask
  else
    echo brew
  fi
}

# Insert an entry in sorted position. Description comments stay attached to
# the entry below them, and the new entry gets its own when one is given.
__brewfile_insert_line() {
  local entry_type="$1" package_line="$2" description="${3:-}"
  local new_name="${package_line#*\"}"
  new_name="${new_name%%\"*}"
  local temp inserted=false line parsed existing_type existing_name before
  local pending=()
  temp="$(mktemp)"
  __emit_new() {
    [[ -n "$description" ]] && printf '# %s\n' "$description" >>"$temp"
    printf '%s\n' "$package_line" >>"$temp"
    inserted=true
  }
  __flush_pending() {
    ((${#pending[@]} > 0)) && printf '%s\n' "${pending[@]}" >>"$temp"
    pending=()
  }
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" =~ ^[[:space:]]*# ]]; then
      pending+=("$line")
      continue
    fi
    if [[ "$inserted" == false ]]; then
      parsed="$(__parse_brewfile_entry "$line" 2>/dev/null)" || parsed=""
      if [[ -n "$parsed" ]]; then
        IFS=$'\t' read -r existing_type existing_name <<<"$parsed"
        before=false
        if [[ "$entry_type" == brew && "$existing_type" != brew ]]; then
          before=true
        elif [[ "$entry_type" == cask && "$existing_type" != brew && "$existing_type" != cask ]]; then
          before=true
        elif [[ "$entry_type" == "$existing_type" && "$new_name" < "$existing_name" ]]; then
          before=true
        fi
        [[ "$before" == true ]] && __emit_new
      fi
    fi
    __flush_pending
    printf '%s\n' "$line" >>"$temp"
  done <"$BREWFILE"
  [[ "$inserted" == false ]] && __emit_new
  __flush_pending
  mv "$temp" "$BREWFILE"
  unset -f __emit_new __flush_pending
}

# Add `tap "owner/repo"` for a tap-qualified name (owner/repo/name) if missing.
__brewfile_ensure_tap() {
  local full_name="$1"
  [[ "$full_name" == */*/* ]] || return 0
  local tap="${full_name%/*}" tap_lc line existing temp inserted=false
  tap_lc="$(tr '[:upper:]' '[:lower:]' <<<"$tap")"
  while IFS= read -r line; do
    if [[ "$line" =~ ^[[:space:]]*tap[[:space:]]+\"([^\"]+)\" ]]; then
      existing="$(tr '[:upper:]' '[:lower:]' <<<"${BASH_REMATCH[1]}")"
      [[ "$existing" == "$tap_lc" ]] && return 0
    fi
  done <"$BREWFILE"
  local tap_line="tap \"${tap_lc}\", trusted: true"
  temp="$(mktemp)"
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$inserted" == false ]]; then
      if [[ "$line" =~ ^[[:space:]]*tap[[:space:]]+\"([^\"]+)\" ]]; then
        existing="$(tr '[:upper:]' '[:lower:]' <<<"${BASH_REMATCH[1]}")"
        if [[ "$tap_lc" < "$existing" ]]; then
          printf '%s\n' "$tap_line" >>"$temp"
          inserted=true
        fi
      else
        printf '%s\n' "$tap_line" >>"$temp"
        inserted=true
      fi
    fi
    printf '%s\n' "$line" >>"$temp"
  done <"$BREWFILE"
  [[ "$inserted" == false ]] && printf '%s\n' "$tap_line" >>"$temp"
  mv "$temp" "$BREWFILE"
  __print_success "Added ${tap_line} to Brewfile"
}

__brewfile_has_entry() {
  local want_type="$1" want_name="$2" line parsed ptype pname
  while IFS= read -r line; do
    parsed="$(__parse_brewfile_entry "$line")" || continue
    IFS=$'\t' read -r ptype pname <<<"$parsed"
    [[ "$ptype" == "$want_type" && "$pname" == "$want_name" ]] && return 0
  done <"$BREWFILE"
  return 1
}

__brew_dump() {
  if [[ -z "$BREW_DUMP_CACHE" ]]; then
    BREW_DUMP_CACHE="$(cd /tmp && brew bundle dump --file=- --brews --casks 2>/dev/null)" || BREW_DUMP_CACHE=""
  fi
  printf '%s\n' "$BREW_DUMP_CACHE"
}

# Add one brew/cask entry exactly as `brew bundle dump` writes it (with its
# description and options such as link: true or trusted: true). Falls back to
# a plain line when the package isn't in the dump.
__brewfile_add_entry() {
  local package_type="$1" package_name="$2" package_line="" description="" prev="" line
  while IFS= read -r line; do
    if [[ "$line" == "${package_type} \"${package_name}\""* ]]; then
      package_line="$line"
      [[ "$prev" == "# "* ]] && description="${prev#\# }"
      break
    fi
    prev="$line"
  done < <(__brew_dump)
  if [[ -z "$package_line" ]]; then
    package_line="${package_type} \"${package_name}\""
    [[ "$package_name" == */*/* ]] && package_line+=", trusted: true"
  fi
  [[ "$package_name" == */*/* ]] && __brewfile_ensure_tap "$package_name"
  __brewfile_insert_line "$package_type" "$package_line" "$description"
}

__require_brewfile() {
  if [[ "$DOT_OS" != "darwin" ]]; then
    __print_error "package commands need macOS Homebrew"
    return 1
  fi
  if ! __command_exists brew; then
    __print_error "Homebrew not installed"
    return 1
  fi
  if [[ ! -f "$BREWFILE" ]]; then
    __print_error "Missing Brewfile: ${BREWFILE}"
    return 1
  fi
}

# Brewfile brew/cask entries that are not installed, as "type<TAB>name" lines.
__brewfile_missing_lines() {
  local installed_formulas installed_casks line parsed ptype pname
  installed_formulas="$(brew list --formula 2>/dev/null)" || return 1
  installed_casks="$(brew list --cask 2>/dev/null)" || return 1
  while IFS= read -r line; do
    parsed="$(__parse_brewfile_entry "$line")" || continue
    IFS=$'\t' read -r ptype pname <<<"$parsed"
    if [[ "$ptype" == brew ]]; then
      __brew_declared_installed "$pname" "$installed_formulas" || printf 'brew\t%s\n' "$pname"
    elif [[ "$ptype" == cask ]]; then
      __brew_declared_installed "$pname" "$installed_casks" || printf 'cask\t%s\n' "$pname"
    fi
  done <"$BREWFILE"
}

__print_package_lines() {
  local package_type package_name
  while IFS=$'\t' read -r package_type package_name; do
    [[ -z "$package_type" ]] && continue
    printf '  %s  %s\n' "$package_type" "$package_name"
  done <<<"$1"
}
