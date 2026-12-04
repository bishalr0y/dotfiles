# shellcheck shell=bash
# Remote agent skills vendored into home/.agents/skills.
SKILLS_DIR="${HOME_DIR}/.agents/skills"
SKILLS_LOCK_FILE="${HOME_DIR}/.agents/.skill-lock.json"
__define_component agent_skills all optional "remote agent skills"

# Remote agent skills: skills in home/.agents/skills installed with
# `vpx skills add -g` and tracked in home/.agents/.skill-lock.json.
# `dot update` refreshes them with `vpx skills update -g`, then copies the
# result into the repo; commit the diff afterwards.
#
# ~/.agents links into this repo, and the CLI writes its own files and agent
# dirs under $HOME. So it runs against a scratch HOME holding a copy of the
# lock file and the tracked skills; only those are copied back.
# Skills not in the lock file (bro, plannotator*) are left alone.
__remote_skills_names() {
  [[ -f "$SKILLS_LOCK_FILE" ]] || return 0
  jq -r '.skills | keys[]' "$SKILLS_LOCK_FILE"
}

# GitHub token lets the CLI use the tree API instead of a git clone.
__remote_skills_github_token() {
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    printf '%s\n' "$GITHUB_TOKEN"
  elif [[ -n "${GH_TOKEN:-}" ]]; then
    printf '%s\n' "$GH_TOKEN"
  elif __command_exists gh; then
    gh auth token 2>/dev/null || true
  fi
}

# Copy each changed skill from <scratch> into the repo; print changed names.
__remote_skills_copy_back() {
  local scratch="$1" name src dest
  shift
  for name in "$@"; do
    src="${scratch}/.agents/skills/${name}"
    dest="${SKILLS_DIR}/${name}"
    [[ -f "${src}/SKILL.md" ]] || continue
    if [[ -d "$dest" ]] && diff -rq "$src" "$dest" >/dev/null 2>&1; then
      continue
    fi
    rm -rf "$dest"
    mkdir -p "$dest"
    cp -R "$src"/. "$dest"/ || return 1
    printf '%s\n' "$name"
  done
}

__update_remote_skills() {
  __vite_plus_ensure_path
  if ! __command_exists vpx; then
    __print_warning "vpx not found; skipping agent skills (run: ${SCRIPT_NAME} init)"
    return 1
  fi
  if ! __command_exists jq; then
    __print_warning "jq not found; skipping agent skills"
    return 1
  fi

  local names=() name
  while IFS= read -r name; do
    [[ -n "$name" ]] && names+=("$name")
  done < <(__remote_skills_names)
  if ((${#names[@]} == 0)); then
    __print_success "No remote agent skills in ${SKILLS_LOCK_FILE}"
    return 0
  fi

  local scratch token changed
  scratch="$(mktemp -d)" || return 1
  mkdir -p "${scratch}/.agents/skills"
  cp "$SKILLS_LOCK_FILE" "${scratch}/.agents/.skill-lock.json"
  for name in "${names[@]}"; do
    [[ -d "${SKILLS_DIR}/${name}" ]] && cp -R "${SKILLS_DIR}/${name}" "${scratch}/.agents/skills/"
  done

  __print_info "Updating agent skills: ${names[*]}"
  token="$(__remote_skills_github_token)"
  if ! (
    cd "$scratch" || exit 1
    unset XDG_STATE_HOME XDG_CONFIG_HOME XDG_DATA_HOME
    HOME="$scratch" DISABLE_TELEMETRY=1 GITHUB_TOKEN="$token" \
      vpx skills update --global --yes "${names[@]}"
  ); then
    rm -rf "$scratch"
    __print_warning "vpx skills update failed; repo skills left unchanged"
    return 1
  fi

  if ! changed="$(__remote_skills_copy_back "$scratch" "${names[@]}")"; then
    rm -rf "$scratch"
    __print_error "Failed to copy updated skills into ${SKILLS_DIR}"
    return 1
  fi
  # Pretty-print so diffs stay readable; cat keeps the repo file in place.
  jq . "${scratch}/.agents/.skill-lock.json" >"${scratch}/lock.json" \
    && cat "${scratch}/lock.json" >"$SKILLS_LOCK_FILE"
  rm -rf "$scratch"

  if [[ -n "$changed" ]]; then
    __print_info "Skills changed: $(tr '\n' ' ' <<<"$changed")— review and commit home/.agents"
  else
    __print_success "Agent skills up to date"
  fi
}

# Skills live in the repo, so init has nothing to fetch; update refreshes them.
component_agent_skills_install() {
  if [[ -d "$SKILLS_DIR" ]]; then
    __print_success "Agent skills tracked in ${SKILLS_DIR}"
  else
    __print_warning "No ${SKILLS_DIR}"
  fi
}

component_agent_skills_update() {
  __update_remote_skills
}

component_agent_skills_check() {
  __doctor_check --warn "Skills directory ${SKILLS_DIR}" test -d "$SKILLS_DIR"
  __doctor_check --warn --hint "brew install jq" "jq (needed to update skills)" __command_exists jq
}
