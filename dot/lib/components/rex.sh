# shellcheck shell=bash
# Rex: the macOS app, its settings, Lua config, theme, terminfo, and agent skill.

# Find Rex by bundle ID, not name: it has shipped as Rex.app / Rex Beta.app,
# and may live in /Applications or ~/Applications.
REX_BUNDLE_ID="com.superlogical.rex"
REX_APP_DIRS=("/Applications" "${HOME}/Applications")
# Updates follow the installed app's Sparkle feed (SUFeedURL). Without an app:
# ${REX_APPCAST_BASE_URL}/${REX_APPCAST_CHANNEL}-$(uname -m)/appcast.xml
REX_APPCAST_BASE_URL="https://blob.superlogical.com/public/rex-app"
REX_APPCAST_CHANNEL="preview"
REX_TEAM_ID="AG92C3PT77"
REX_DEFAULTS_DOMAIN="$REX_BUNDLE_ID"
REX_APP_SETTINGS_FILE="${HOME}/.config/rex/macos-defaults.conf"
# Default theme: imported from ~/.config/rex/themes/<name>, then made active.
REX_THEME_NAME="catppuccin-macchiato"
REX_THEME_TITLE="Catppuccin Macchiato"
REX_THEME_IMPORT_ACTION="import_catppuccin_macchiato"
REX_BUNDLED_CLI="${HOME}/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
__define_component rex darwin optional "Rex app, settings, theme, agent skill"

__rex_cli() {
  if [[ -n "${REX_BIN_DIR:-}" && -x "${REX_BIN_DIR}/rex" ]]; then
    echo "${REX_BIN_DIR}/rex"
  elif [[ -x "$REX_BUNDLED_CLI" ]]; then
    echo "$REX_BUNDLED_CLI"
  elif __command_exists rex; then
    command -v rex
  else
    return 1
  fi
}

# Print one Info.plist value of an app bundle.
__rex_app_info() {
  local app="$1" key="$2"
  defaults read "${app}/Contents/Info" "$key" 2>/dev/null
}

# Print every installed Rex app bundle in REX_APP_DIRS, one per line.
__rex_app_bundles() {
  local dir app
  for dir in "${REX_APP_DIRS[@]}"; do
    for app in "$dir"/*.app; do
      [[ -d "$app" ]] || continue
      if [[ "$(__rex_app_info "$app" CFBundleIdentifier)" == "$REX_BUNDLE_ID" ]]; then
        echo "$app"
      fi
    done
  done
}

# Print the bundle path of the running Rex app; fail when it is not running.
# Asks Launch Services by bundle ID, then falls back to pgrep per bundle.
__rex_running_app() {
  local app
  app="$(lsappinfo info -only bundlepath -app "$REX_BUNDLE_ID" 2>/dev/null \
    | sed -n 's/^"LSBundlePath"="\(.*\)"$/\1/p')" || true
  if [[ -n "$app" && -d "$app" ]]; then
    echo "$app"
    return 0
  fi
  while IFS= read -r app; do
    if pgrep -qf "${app}/Contents/MacOS/"; then
      echo "$app"
      return 0
    fi
  done < <(__rex_app_bundles)
  return 1
}

# Print the Rex app dot manages: the running one, else the installed copy with
# the highest build. Fails when Rex is not installed.
__rex_app_path() {
  if __rex_running_app; then
    return 0
  fi
  local app build best="" best_build=-1
  while IFS= read -r app; do
    build="$(__rex_app_info "$app" CFBundleVersion)"
    [[ "$build" =~ ^[0-9]+$ ]] || build=0
    if ((build > best_build)); then
      best="$app"
      best_build="$build"
    fi
  done < <(__rex_app_bundles)
  [[ -n "$best" ]] && echo "$best"
}

# True unless more than one Rex app is installed.
__rex_single_app() {
  local count
  count="$(__rex_app_bundles | grep -c . || true)"
  ((count <= 1))
}

# Warn about Rex copies other than the managed one: dot and Sparkle never
# update them, and Launch Services may open them instead.
__warn_extra_rex_apps() {
  local managed="$1" app
  while IFS= read -r app; do
    [[ "$app" == "$managed" ]] && continue
    __print_warning "Extra Rex app at ${app} is not updated; remove it: rm -rf \"${app}\""
  done < <(__rex_app_bundles)
}

# Print the appcast URL: the installed app's own feed, else the default
# channel for this Mac's architecture.
__rex_appcast_url() {
  local app="${1:-}" feed=""
  [[ -n "$app" ]] && feed="$(__rex_app_info "$app" SUFeedURL || true)"
  if [[ "$feed" == https://* ]]; then
    echo "$feed"
  else
    echo "${REX_APPCAST_BASE_URL}/${REX_APPCAST_CHANNEL}-$(uname -m)/appcast.xml"
  fi
}

__rex_installed_build() {
  local app
  app="$(__rex_app_path)" || return 0
  __rex_app_info "$app" CFBundleVersion 2>/dev/null || true
}

# Print "<build> <dmg-url>" for the newest entry of an appcast.
__rex_latest_release() {
  local appcast_url="$1" appcast
  appcast="$(__download_url "$appcast_url")" || return 1
  awk '
    /<sparkle:version>/ { gsub(/.*<sparkle:version>|<\/sparkle:version>.*/, ""); build = $0 }
    /<enclosure / && build != "" {
      match($0, /url="[^"]+"/)
      url = substr($0, RSTART + 5, RLENGTH - 6)
      if (best == "" || build + 0 > best + 0) { best = build; best_url = url }
      build = ""
    }
    END { if (best != "") print best, best_url }
  ' <<<"$appcast"
}

# Install Rex from a DMG after checking its Developer ID team. Only used when
# the app is not running; a running app updates through Sparkle instead.
# Replaces the app at <target> when given (an update keeps the bundle where
# it is), else installs into the first REX_APP_DIRS entry under the DMG's name.
__install_rex_dmg() {
  local url="$1" target="${2:-}" work mount app
  work="$(mktemp -d)" || return 1
  mount="${work}/mount"

  __print_info "Downloading ${url##*/}..."
  if ! DOT_DOWNLOAD_PROGRESS=true __download_url "$url" "${work}/rex.dmg"; then
    rm -rf "$work"
    return 1
  fi
  if ! hdiutil attach -nobrowse -readonly -quiet -mountpoint "$mount" "${work}/rex.dmg"; then
    rm -rf "$work"
    return 1
  fi

  app="$(find "$mount" -maxdepth 1 -name '*.app' -print -quit)"
  [[ -z "$target" && -n "$app" ]] && target="${REX_APP_DIRS[0]}/${app##*/}"
  local status=1
  if [[ -z "$app" ]]; then
    __print_error "No .app in Rex disk image"
  elif [[ "$(__rex_app_info "$app" CFBundleIdentifier)" != "$REX_BUNDLE_ID" ]]; then
    __print_error "Rex disk image holds an app that is not ${REX_BUNDLE_ID}; not installing"
  elif ! codesign --verify --deep --strict "$app" 2>/dev/null \
    || ! codesign -dv "$app" 2>&1 | grep -q "^TeamIdentifier=${REX_TEAM_ID}$"; then
    __print_error "Rex disk image failed codesign check"
  elif ditto "$app" "${target}.new" \
    && rm -rf "$target" \
    && mv "${target}.new" "$target"; then
    status=0
  fi

  hdiutil detach -quiet "$mount" 2>/dev/null || true
  rm -rf "$work"
  [[ -n "$target" ]] && rm -rf "${target}.new"
  return "$status"
}

__update_rex_app() {
  local app="" running="" installed="" appcast_url release latest url rex_bin
  if running="$(__rex_running_app)"; then
    app="$running"
  else
    app="$(__rex_app_path || true)"
  fi
  if [[ -n "$app" ]]; then
    installed="$(__rex_app_info "$app" CFBundleVersion || true)"
    __warn_extra_rex_apps "$app"
  fi

  appcast_url="$(__rex_appcast_url "$app")"
  if ! release="$(__rex_latest_release "$appcast_url")" || [[ -z "$release" ]]; then
    __print_warning "Could not read Rex appcast (${appcast_url}); skipping app update"
    return 1
  fi
  read -r latest url <<<"$release"
  if [[ ! "$latest" =~ ^[0-9]+$ || -z "$url" ]]; then
    __print_warning "Rex appcast (${appcast_url}) has no usable release; skipping app update"
    return 1
  fi

  if [[ "$installed" =~ ^[0-9]+$ ]] && ((installed >= latest)); then
    __print_success "Rex app up to date (build ${installed}, ${app})"
    return 0
  fi

  if [[ -n "$running" ]]; then
    __print_info "Rex build ${latest} available (installed: ${installed:-none}); triggering in-app update..."
    if rex_bin="$(__rex_cli)" && "$rex_bin" do client.update.accept >/dev/null 2>&1; then
      __print_success "Rex is installing build ${latest} and will relaunch"
    else
      __print_warning "In-app update failed; use Rex → Install Update, or quit Rex and run: ${SCRIPT_NAME} update"
    fi
    return 0
  fi

  if [[ -z "$app" ]]; then
    __print_info "Rex not installed; installing build ${latest}..."
  else
    __print_info "Installing Rex build ${latest}..."
  fi
  if __install_rex_dmg "$url" "$app"; then
    __print_success "Rex build ${latest} installed ($(__rex_app_path))"
  else
    __print_error "Rex app install failed"
    return 1
  fi
}

__apply_rex_app_settings() {
  if [[ ! -f "$REX_APP_SETTINGS_FILE" ]]; then
    __print_warning "Missing ${REX_APP_SETTINGS_FILE} (stow first)"
    return 0
  fi
  local key type value current expected changed=0
  while read -r key type value; do
    [[ -z "$key" || "$key" == \#* ]] && continue
    current="$(defaults read "$REX_DEFAULTS_DOMAIN" "$key" 2>/dev/null || true)"
    expected="$value"
    if [[ "$type" == bool ]]; then
      [[ "$value" == true ]] && expected=1 || expected=0
    fi
    [[ "$current" == "$expected" ]] && continue
    if defaults write "$REX_DEFAULTS_DOMAIN" "$key" "-${type}" "$value"; then
      changed=$((changed + 1))
    else
      __print_error "Failed to write Rex setting ${key}"
      return 1
    fi
  done < "$REX_APP_SETTINGS_FILE"

  if ((changed == 0)); then
    __print_success "Rex app settings match macos-defaults.conf"
  elif __rex_running_app >/dev/null; then
    __print_success "Wrote ${changed} setting(s); quit Rex (Cmd+Q) and reopen to apply UI changes"
  else
    __print_success "Wrote ${changed} setting(s)"
  fi
}

__reload_rex_config() {
  local rex_bin
  if ! rex_bin="$(__rex_cli)"; then
    __print_warning "rex CLI not found; launch Rex once or skip reload"
    return 0
  fi
  if ! "$rex_bin" config check >/dev/null; then
    __print_error "Rex config invalid; run: rex config check"
    return 1
  fi
  if "$rex_bin" --autostart=false server status >/dev/null 2>&1; then
    "$rex_bin" --autostart=false config reload >/dev/null
    __print_success "Rex Lua config reloaded (init.lua)"
  else
    __print_success "Rex Lua config is valid"
  fi
}

__rex_theme_imported() {
  defaults export "$REX_DEFAULTS_DOMAIN" - 2>/dev/null \
    | plutil -convert xml1 -o - - 2>/dev/null \
    | awk '/<key>Workspace.customThemes<\/key>/{f=1; next} f&&/<\/data>/{exit} f&&!/<data>/{print}' \
    | base64 -D 2>/dev/null \
    | grep -q "\"name\":\"${REX_THEME_NAME}\""
}

# Import the default theme if missing, then make it the active theme.
__import_rex_theme() {
  local rex_bin
  if ! __rex_running_app >/dev/null; then
    __print_warning "Rex is not running; launch it and run: ${SCRIPT_NAME} update  (or palette: Import ${REX_THEME_TITLE} Theme)"
    return 0
  fi
  if ! rex_bin="$(__rex_cli)"; then
    __print_warning "rex CLI not found; rerun '${SCRIPT_NAME} update' once Rex has installed its server"
    return 0
  fi
  if __rex_theme_imported; then
    __print_success "Rex theme ${REX_THEME_NAME} is already imported"
  elif "$rex_bin" do "$REX_THEME_IMPORT_ACTION" >/dev/null 2>&1; then
    __print_success "Imported Rex theme ${REX_THEME_NAME}"
  else
    __print_warning "Theme import failed; enable Remote Control in macos-defaults.conf and try again"
    return 0
  fi
  if "$rex_bin" do client.theme.change "name=${REX_THEME_NAME}" >/dev/null 2>&1; then
    __print_success "Rex theme set to ${REX_THEME_NAME}"
  else
    __print_warning "Could not activate Rex theme ${REX_THEME_NAME}; palette: Change Theme…"
  fi
}

__setup_rex_terminfo() {
  local rex_bin
  rex_bin="$(__rex_cli)" || {
    __print_warning "rex CLI not found; skipping terminfo"
    return 0
  }
  if "$rex_bin" terminfo status 2>/dev/null | grep -q '^Ready:'; then
    __print_success "Rex terminfo already set up"
  elif "$rex_bin" terminfo setup >/dev/null; then
    __print_success "Installed Rex terminfo and ssh guard"
  else
    __print_error "rex terminfo setup failed"
    return 1
  fi
}

__setup_rex_agents() {
  local rex_bin
  rex_bin="$(__rex_cli)" || return 0
  if "$rex_bin" skill setup --agent pi >/dev/null 2>&1; then
    __print_success "Rex agent skill installed"
  else
    __print_warning "rex skill setup failed (optional)"
  fi
}

component_rex_install() {
  __update_rex_app || __print_warning "Rex app update failed; continuing"
  __apply_rex_app_settings || __print_warning "Rex app settings failed; continuing"
  __reload_rex_config || __print_warning "Rex Lua reload failed; continuing"
  __import_rex_theme || true
  __setup_rex_terminfo || true
  __setup_rex_agents || true
  return 0
}

__rex_check_defaults_drift() {
  if [[ ! -f "$REX_APP_SETTINGS_FILE" ]]; then
    __doctor_warn "No ${REX_APP_SETTINGS_FILE}" "run: ${SCRIPT_NAME} stow"
    return 0
  fi
  local key type value current expected drifted=() drift_count=0
  while read -r key type value; do
    [[ -z "$key" || "$key" == \#* ]] && continue
    current="$(defaults read "$REX_DEFAULTS_DOMAIN" "$key" 2>/dev/null || true)"
    expected="$value"
    if [[ "$type" == bool ]]; then
      [[ "$value" == true ]] && expected=1 || expected=0
    fi
    [[ "$current" == "$expected" ]] && continue
    drifted+=("$key")
    drift_count=$((drift_count + 1))
  done <"$REX_APP_SETTINGS_FILE"
  if ((drift_count == 0)); then
    __doctor_ok "Rex defaults match macos-defaults.conf"
  else
    __doctor_warn "Rex defaults drift (${drift_count}): ${drifted[*]}" "fix: ${SCRIPT_NAME} rex apply  (then quit Rex if UI prefs changed)"
  fi
}

component_rex_check() {
  local rex_app build
  if rex_app="$(__rex_app_path)"; then
    build="$(__rex_app_info "$rex_app" CFBundleVersion || true)"
    __doctor_ok "Rex installed${build:+ (build ${build})} at ${rex_app}"
    if ! __rex_single_app; then
      __warn_extra_rex_apps "$rex_app"
      DOT_DOCTOR_WARN=$((DOT_DOCTOR_WARN + 1))
    fi
  else
    __doctor_warn "Rex is not installed" "run: ${SCRIPT_NAME} init --only rex"
  fi
  if __rex_cli >/dev/null; then
    __doctor_ok "rex CLI"
  else
    __doctor_warn "rex CLI not found" "open Rex once"
  fi
  __rex_check_defaults_drift
}
