# shellcheck shell=bash
# Sourced by the Bash entry points. A managed host may have advanced its
# default editor while still retaining the release we use for exports.
select_godot() {
  local candidate version
  local -a candidates=(godot /opt/godot/releases/4.7.2-*/godot)
  if [[ -n "${GODOT:-}" ]]; then
    candidates=("$GODOT")
  fi
  for candidate in "${candidates[@]}"; do
    if version=$("$candidate" --version 2>/dev/null) && [[ "$version" == 4.7.2.stable.* ]]; then
      export GODOT="$candidate"
      return 0
    fi
  done
  echo "Set GODOT to the Godot 4.7.2 stable executable." >&2
  return 1
}
