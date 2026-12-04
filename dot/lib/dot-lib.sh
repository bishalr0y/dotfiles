# shellcheck shell=bash
# Loads everything dot needs. Defines functions and constants; runs nothing.
# bin/dot sets DOT_CLI_DIR (this dot/ directory) and DOTFILES_DIR (the repo).
[[ -z "${DOT_LIB_LOADED:-}" ]] || return 0
DOT_LIB_LOADED=1

readonly SCRIPT_NAME="dot"
readonly VERSION="2.0.0"

HOME_DIR="${DOTFILES_DIR}/home"
BREWFILE="${DOTFILES_DIR}/Brewfile"
DOT_OS="$(uname -s | tr '[:upper:]' '[:lower:]')"

for __dot_file in \
  terminal-output remote-download run-lock brewfile component-registry component-runner; do
  # shellcheck disable=SC1090
  source "${DOT_CLI_DIR}/lib/${__dot_file}.sh"
done

for __dot_file in "${DOT_COMPONENT_ORDER[@]}"; do
  # shellcheck disable=SC1090
  source "${DOT_CLI_DIR}/lib/components/${__dot_file}.sh"
done

for __dot_file in "${DOT_CLI_DIR}"/commands/*.sh; do
  # shellcheck disable=SC1090
  source "$__dot_file"
done
unset __dot_file

# shellcheck disable=SC1090
source "${DOT_CLI_DIR}/lib/dot-main.sh"
