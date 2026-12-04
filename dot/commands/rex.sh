# shellcheck shell=bash
cmd_rex() {
  if (($# == 0)); then
    __print_error "Usage: ${SCRIPT_NAME} rex apply | reload"
    __print_info "Full Rex maintenance runs in ${SCRIPT_NAME} init and ${SCRIPT_NAME} update"
    return 1
  fi
  local sub="$1"
  shift || true
  case "$sub" in
    apply)
      __require_no_args rex "$@" || return 1
      __print_header "Rex app settings"
      __apply_rex_app_settings
      ;;
    reload)
      __require_no_args rex "$@" || return 1
      __print_header "Rex Lua config"
      __reload_rex_config
      ;;
    -h|--help|help)
      cat <<EOF
${SCRIPT_NAME} rex — local Rex edits (no git pull)

  apply   macos-defaults.conf → com.superlogical.rex (then Cmd+Q Rex for UI/font)
  reload  init.lua via rex config reload

  App update, theme, terminfo, Scroll Reverser: ${SCRIPT_NAME} update
EOF
      ;;
    *)
      __print_error "Unknown rex subcommand: ${sub}"
      __print_info "Run: ${SCRIPT_NAME} rex help"
      return 1
      ;;
  esac
}
