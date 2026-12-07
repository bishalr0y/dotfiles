# Rust (rustup). dot init installs with --no-modify-path, so PATH is set here.
local __cargo_bin="${CARGO_HOME:-$HOME/.cargo}/bin"
[[ -d "$__cargo_bin" && ":$PATH:" != *":$__cargo_bin:"* ]] && export PATH="${__cargo_bin}:${PATH}"
