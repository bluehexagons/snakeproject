#!/usr/bin/env bash

set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

tag="${1:-}"
if [[ "$tag" == --current ]]; then
  tag="v$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)"
fi
if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Expected a release tag such as v0.4.0." >&2
  exit 1
fi

version="${tag#v}"
if ! grep -Fxq "config/version=\"$version\"" project.godot; then
  echo "Tag $tag does not match config/version in project.godot." >&2
  exit 1
fi
if ! grep -Fxq "application/file_version=\"$version.0\"" export_presets.cfg ||
   ! grep -Fxq "application/product_version=\"$version.0\"" export_presets.cfg; then
  echo "Both Windows version fields in export_presets.cfg must be $version.0." >&2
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
rm -rf -- "$stage_dir" "$previous_dir"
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
test -s "$windows_dir/snake3d.exe"
test -s "$windows_dir/snake3d.pck"
test -s "$web_dir/index.html"
test -s "$web_dir/index.js"
test -s "$web_dir/index.wasm"
test -s "$web_dir/index.pck"

# License and third-party notices from the Godot 4.7.2 source commit.
godot_source=https://raw.githubusercontent.com/godotengine/godot/ed1daf0bf001b61586d9930840f2f1394092c079
curl -fsSL --retry 4 "$godot_source/LICENSE.txt" -o "$windows_dir/GODOT_LICENSE.txt"
curl -fsSL --retry 4 "$godot_source/COPYRIGHT.txt" -o "$windows_dir/GODOT_COPYRIGHT.txt"
project_notices=(LICENSE LICENSE-CC0.txt NOTICE docs/distribution/assets.md)
godot_notices=(GODOT_LICENSE.txt GODOT_COPYRIGHT.txt)
for notice in "${project_notices[@]}"; do
  install -D -m 0644 "$notice" "$windows_dir/$notice"
done
for notice in "${project_notices[@]}" "${godot_notices[@]}"; do
  test -s "$windows_dir/$notice"
  install -D -m 0644 "$windows_dir/$notice" "$web_dir/$notice"
done
printf '%s\n' "$tag" > "$web_dir/version.txt"

(
  cd "$windows_dir"
  zip -q -9 "../snake3d-$tag-windows-x86_64.zip" snake3d.exe snake3d.pck \
    "${project_notices[@]}" "${godot_notices[@]}"
)

(
  cd "$web_dir"
  # Archive the contents so browser distribution channels find index.html at root.
  zip -q -r "../snake3d-$tag-web.zip" .
)
(
  cd "$stage_dir"
  sha256sum snake3d-*.zip > SHA256SUMS
)

if [[ -d "$package_dir" ]]; then
  mv -T -- "$package_dir" "$previous_dir"
fi
chmod 755 "$stage_dir"
mv -T -- "$stage_dir" "$package_dir"
rm -rf -- "$previous_dir"
printf '%s\n' "$package_dir"
