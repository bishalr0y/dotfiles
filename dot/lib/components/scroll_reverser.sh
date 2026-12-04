# shellcheck shell=bash
# Scroll Reverser (the cask comes from the Brewfile; this applies settings).
SCROLL_REVERSER_DOMAIN="com.pilotmoon.scroll-reverser"
SCROLL_REVERSER_APP="/Applications/Scroll Reverser.app"
__define_component scroll_reverser darwin optional "Scroll Reverser settings"

# Pilot Moon Scroll Reverser (https://pilotmoon.com/scrollreverser/): trackpad
# natural scroll stays on; the app inverts mouse wheel only.
__setup_scroll_reverser() {
  if [[ "$DOT_OS" != "darwin" ]]; then
    return 0
  fi
  if [[ ! -d "$SCROLL_REVERSER_APP" ]]; then
    __print_warning "Scroll Reverser not installed (brew install --cask scroll-reverser)"
    return 0
  fi

  defaults write -g com.apple.swipescrolldirection -bool true

  local key value
  while read -r key value; do
    defaults write "$SCROLL_REVERSER_DOMAIN" "$key" -bool "$value"
  done <<'SETTINGS'
InvertScrollingOn true
ReverseMouse true
ReverseTrackpad false
ReverseTablet false
ReverseY true
ReverseX false
StartAtLogin true
SETTINGS

  if pgrep -xq "Scroll Reverser"; then
    osascript -e 'quit app "Scroll Reverser"' >/dev/null 2>&1 || true
    sleep 1
  fi
  open -g "$SCROLL_REVERSER_APP" || true
  __print_success "Scroll Reverser configured (trackpad natural, mouse traditional)"
  __print_info "Grant Scroll Reverser Accessibility in System Settings → Privacy & Security if prompted"
}

component_scroll_reverser_install() {
  __setup_scroll_reverser
}

component_scroll_reverser_check() {
  __doctor_check --warn --hint "brew install --cask scroll-reverser" "Scroll Reverser app" test -d "$SCROLL_REVERSER_APP"
}
