# shellcheck shell=bash

cmd_help() {
  cat <<EOF
${SCRIPT_NAME} — dotfiles (${VERSION})

Commands:
  init                install every component (--only/--skip/--dry-run, --headless)
  update              git pull, then update every component (--only/--skip/--dry-run)
  doctor [--all]      check every component; exit 1 if a required one fails
  components          list what dot manages, in run order
  stow [check]        link home/ → ~  (--adopt)
  rex apply|reload    local Rex UI/Lua only (else use update)
  package             Brewfile: (status) | sync | add | remove
  gen-ssh-key         create ~/.ssh/id_ed25519
  link | unlink       PATH symlink (/usr/local/bin or ~/.local/bin)
  edit                open repo in \$EDITOR
  completions         Zsh tab completion (stow home/.config/zsh/completions/_dot)

Components (${SCRIPT_NAME} components): init, update and doctor all walk the same list.
  ${SCRIPT_NAME} update --only rex,pi     update two components
  ${SCRIPT_NAME} init --dry-run           print the plan, change nothing

Homebrew & Brewfile (${BREWFILE}):
  The Brewfile lists what this Mac should have.

    ${SCRIPT_NAME} update                     also installs anything the Brewfile adds
    ${SCRIPT_NAME} package                    show what doesn't match
    ${SCRIPT_NAME} package sync               install what's missing, offer to record extras
    ${SCRIPT_NAME} package add <name>         install one and add it to the Brewfile
    ${SCRIPT_NAME} package remove <name>      uninstall one and drop it from the Brewfile

Daily workflow:
  ${SCRIPT_NAME} update
  "not in Brewfile" warning → ${SCRIPT_NAME} package sync
  Rex UI/font: stow && ${SCRIPT_NAME} rex apply  (then Cmd+Q Rex)
EOF
}
