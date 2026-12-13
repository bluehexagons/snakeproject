#!/usr/bin/env bash

set -euo pipefail

# Leave an explicit --godot selection to the cross-platform runner.
if [[ " $* " != *" --godot "* && " $* " != *" --godot="* ]]; then
  # shellcheck source=scripts/select_godot.sh
  source "$(dirname "${BASH_SOURCE[0]}")/select_godot.sh"
  select_godot
fi

exec python3 "$(dirname "${BASH_SOURCE[0]}")/verify_project.py" "$@"
