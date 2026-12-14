#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

tag="${1:-}"
if [[ "$tag" == --current ]]; then
  tag="v$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)"
fi
if [[ $# -ne 1 || ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Expected a release tag such as v0.6.0 or --current." >&2
  exit 1
fi

python3 scripts/verify_release.py --plan-only >&2
if ! grep -Fxq "config/version=\"${tag#v}\"" project.godot; then
  echo "Tag $tag does not match config/version in project.godot." >&2
  exit 1
fi

source scripts/select_godot.sh
select_godot
mkdir -p build
package_dir=build/release
stage_dir=build/.release-stage
previous_dir=build/.release-previous
if [[ -L build || -L build/.release.lock ]]; then
  echo "Release staging must use real paths under build." >&2
  exit 1
fi
exec 9>>build/.release.lock
flock 9

for directory in "$package_dir" "$stage_dir" "$previous_dir"; do
  if [[ -L "$directory" || ( -e "$directory" && ! -d "$directory" ) ]]; then
    echo "Unexpected release path: $directory" >&2
    exit 1
  fi
done

restore_previous() {
  if [[ -d "$previous_dir" && ! -e "$package_dir" ]]; then
    mv -T -- "$previous_dir" "$package_dir"
  fi
}

cleanup() {
  restore_previous
  rm -rf -- "$stage_dir"
}

# Recover a prior swap or clear staging left by an interrupted build.
restore_previous
rm -rf -- "$stage_dir"
mkdir -m 700 -- "$stage_dir"
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
exec 8<"$stage_dir"
windows_dir="$stage_dir/windows"
web_dir="$stage_dir/web"
mkdir -p "$windows_dir" "$web_dir"

# Import before exporting on an empty checkout. Treat editor errors as failures
# even when Godot exits successfully.
run_godot() {
  local log="$stage_dir/.godot.log"
  if ! "$GODOT" --headless --path . "$@" > "$log" 2>&1 || grep -q 'ERROR:' "$log"; then
    cat "$log" >&2
    rm -f "$log"
    return 1
  fi
  rm -f "$log"
}

run_godot --import
run_godot --export-release 'Windows Desktop' "$windows_dir/snake3d.exe"
run_godot --export-release Web "$web_dir/index.html"

# Package the reviewed notices even when the build host is offline.
for directory in "$windows_dir" "$web_dir"; do
  for notice in LICENSE LICENSE-CC0.txt NOTICE docs/distribution/assets.md; do
    install -D -m 0644 "$notice" "$directory/$notice"
  done
  install -m 0644 third_party/godot/GODOT_{LICENSE,COPYRIGHT}.txt "$directory/"
  printf '%s\n' "$tag" > "$directory/version.txt"
done

# Flat archives keep the browser entry point and desktop executable at the root.
(
  cd "$windows_dir"
  zip -q -X -D -r -9 "../snake3d-$tag-windows-x86_64.zip" .
)
(
  cd "$web_dir"
  zip -q -X -D -r "../snake3d-$tag-web.zip" .
)
python3 scripts/verify_release.py "$stage_dir" >&2
(
  cd "$stage_dir"
  sha256sum snake3d-*.zip > SHA256SUMS
)

# Rotate only after the replacement passed every archive check. Keep the
# last good package available for rollback between successful builds.
if [[ -d "$package_dir" ]]; then
  rm -rf -- "$previous_dir"
  mv -T -- "$package_dir" "$previous_dir"
fi
chmod 755 "$stage_dir"
mv -T -- "$stage_dir" "$package_dir"
printf '%s\n' "$package_dir"
