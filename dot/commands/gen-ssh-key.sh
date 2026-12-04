# shellcheck shell=bash
cmd_gen_ssh_key() {
  local email=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h | --help | help)
        echo "dot gen-ssh-key [email] — create ~/.ssh/id_ed25519 when missing"
        return 0
        ;;
      *)
        email="$1"
        shift
        ;;
    esac
  done
  __print_header "SSH key"
  __generate_ssh_key "$email"
}
