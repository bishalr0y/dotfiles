# shellcheck shell=bash
# Untracked ~/.zshrc.local (secrets such as EXA_API_KEY for pi web search).
__define_component local_env all optional "~/.zshrc.local"

component_local_env_install() {
  if [[ ! -r "${HOME}/.zshrc.local" ]]; then
    __print_warning "~/.zshrc.local not found — create it with: export EXA_API_KEY=\"…\" (Pi web search)"
  else
    __print_success "~/.zshrc.local present"
  fi
}

component_local_env_check() {
  __doctor_check --warn --hint 'create it with: export EXA_API_KEY="…"' "~/.zshrc.local" test -r "${HOME}/.zshrc.local"
}
