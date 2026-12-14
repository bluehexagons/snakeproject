#!/usr/bin/env bash
# Render the store cover and gallery without reading or changing player saves.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
source scripts/select_godot.sh
select_godot

output="$PWD/artifacts/review/itch"
mkdir -p "$output"
scratch="$(mktemp -d)"
trap 'rm -rf -- "$scratch"' EXIT
export SNAKE3D_TEST_DATA_DIR="$scratch"

"$GODOT" --headless --import >"$scratch/import.log" 2>&1 || { cat "$scratch/import.log"; exit 1; }
if grep -q 'ERROR:' "$scratch/import.log"; then
  cat "$scratch/import.log"
  exit 1
fi
"$GODOT" --fixed-fps 30 --audio-driver Dummy --resolution 1260x1000 \
  --script res://artwork/storefront/render.gd -- "$scratch" 2>&1 | tee "$scratch/render.log"
if grep -q 'ERROR:' "$scratch/render.log"; then exit 1; fi
for file in cover 01-pickup 02-overhead 03-menu; do
  test -s "$scratch/$file.png"
  install -m 644 "$scratch/$file.png" "$output/$file.png"
done
printf 'Store images written to %s\n' "$output"
