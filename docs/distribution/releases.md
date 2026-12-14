# Building and releasing Snake 3D

## Local exports

Install the matching templates with **Editor → Manage Export Templates**.
Choose a preset in **Project → Export**, or export from the command line.
Import resources first on a fresh checkout.

Export Windows from PowerShell.

```powershell
New-Item -ItemType Directory -Force build/windows | Out-Null
godot --headless --path . --import
godot --headless --path . --export-release 'Windows Desktop'
```

The preset writes `snake3d.exe` and `snake3d.pck` to `build/windows`.
Keep them together.

Export and serve the Web build from a POSIX shell.

```sh
mkdir -p build/web
godot --headless --path . --import
godot --headless --path . --export-release Web
python3 -m http.server --bind 127.0.0.1 --directory build/web
```

Open `http://127.0.0.1:8000/`. Keep the Web export files together on the host.

## Build release packages

The [release packager](../../scripts/package_release.sh) runs on Linux with Bash, Python 3.10+, `flock`, `zip`,
`sha256sum`, and matching Godot templates. Pass a tag-shaped version that matches the current
checkout. This only creates local artifacts.

```sh
bash scripts/package_release.sh v0.6.0
```

The script prints `build/release`, which contains the Windows and Web
directories, `snake3d-vMAJOR.MINOR.PATCH-windows-x86_64.zip`,
`snake3d-vMAJOR.MINOR.PATCH-web.zip`, and `SHA256SUMS`. The Web ZIP has
`index.html` at its root. Use `--current` in place of a tag for local builds. Each successful run keeps the preceding
package in `build/.release-previous`. Failed exports leave the current
package and its recovery copy in place. Copy output you need to retain to your
release or evidence destination before running the packager again.

The [release checks](../../scripts/verify_release.py) compare the game and
Windows versions, channel mappings, Web loader and payload sizes. They reject
unexpected files and compare the contents of both ZIPs to the staged builds
before replacing the last successful package. Run `python3 scripts/verify_release.py`
to repeat those checks on the current output.

Both ZIPs and the site each contain `LICENSE`, `LICENSE-CC0.txt`,
`docs/distribution/assets.md`, `NOTICE`, `GODOT_LICENSE.txt`, and
`GODOT_COPYRIGHT.txt`.
Use the packaged output when redistributing a build so the license files
stay with the game.

## Basaltwater builds and preview

The [manifest](../../basaltwater.json) uses the same Linux packager for CI
and the Godot Web component. Install both export templates, the packaging
tools above and Python 3.10+ on the host that runs the build. The project
ships the [engine notices](../../third_party/godot/) for offline packaging.
The manifest declares Python. Provision Godot and its templates separately.
The Bash scripts use Godot 4.7.2 stable on PATH or a matching installation
under `/opt/godot/releases`. Set `GODOT` to select the executable explicitly.

```sh
basaltw manifest validate --json
basaltw manifest check --json
basaltw manifest ci --dry-run --json
basaltw manifest ci --json
tag=$(cat build/release/web/version.txt)
basaltw manifest check --tag "$tag" --assets-dir build/release --checksums SHA256SUMS --json
```

CI packages both builds, runs the isolated scene tests and verifies the ZIP
checksums. Only `build/release/web` is site content. For an authorized preview
refresh, check `basaltwater-web routes --json` and match the previous receipt
and output to this checkout. Set `SITE` to that existing site name. Run CI
on the intended revision, then publish its packaged files unchanged.

```sh
basaltwater-web publish site "${SITE:?existing preview name}" --project . \
  --profile godot --no-build --output build/release/web --verify --json
basaltwater-web site doctor "$SITE" --json
basaltwater-web site verify "$SITE" --project . --output build/release/web --json
```

Confirm the served artifacts match and play through startup at the returned
client URL. Keep access settings and private addresses outside the repository.
The root manifest sets English for communications. Follow the
[itch.io handoff](itch.md) for the separate Web and Windows publishing plan.
Local CI does not enroll a remote worker or authorize delivery.

## Cleanup

The [policy](../../.basaltwater/cleanup.json) separates disposable exports
from release packages and review material. Inspect it and preview each rule
while packaging and local servers are idle.

```bash
basaltw agent storage project "$PWD" --json
basaltw agent storage clean-generated "$PWD" --rule abandoned-release-stage --json
basaltw agent storage clean-generated "$PWD" --rule local-exports --json
```

The first rule covers interrupted staging. The next package run also clears
that stage. The second covers direct exports to `build/web`, `build/web-debug`
and `build/windows`. Confirm ownership, inactivity and approval before adding
`--apply` to a reviewed command. Keep `build/.gdignore`, the release lock,
`build/release` and its recovery directory. Review private captures in
`artifacts/review` individually. Preserve sanitized milestones separately in
`artifacts/archive`. Check references before retiring legacy `build/release.*`
directories.

## Publishing a release

1. Update `config/version` in `project.godot` and
   `application/file_version` and `application/product_version` in
   `export_presets.cfg`. For game version `0.6.0`, use `0.6.0.0` for both
   Windows fields.
2. Land the version changes on `main` and verify CI on the exact commit to
   release.
3. Push an annotated `vMAJOR.MINOR.PATCH` tag from that commit.

```sh
git tag -a v0.6.0 -m 'Snake 3D v0.6.0'
git push origin refs/tags/v0.6.0
```

The [release workflow](../../.github/workflows/release.yml) reruns CI on the tagged
commit. CI checks that the commit is on `main` and that the game and Windows
versions match the tag. It builds both ZIPs and starts the extracted Windows
executable. After all checks pass, the workflow publishes both ZIPs and the checksum file to GitHub Releases, and deploys the Web export to Pages if
the tag is GitHub's latest release. Pages uses **GitHub Actions** as its source.
The `github-pages` environment allows tags matching
`v[0-9]*.[0-9]*.[0-9]*`.

Check the Actions run, both ZIPs and checksums in Releases, and the version shown in
the Web game's main menu. Confirm the license files are present in both ZIPs
and accessible alongside the Web build. The site also publishes
[`version.txt`](https://bluehexagons.github.io/snakeproject/version.txt) for an
HTTP check.

The publish job downloads the release assets and checks them against the
staged checksums before allowing Pages deployment. If they differ, inspect
the existing release and original build instead of replacing the uploads.

If publishing succeeds and Pages fails, rerun the failed jobs within seven
days while the Web artifact is still available. If a fix requires changing the
tagged commit, publish a new version from the corrected commit.

## Updating Godot

Update the editor and template checksums in the
[setup action](../../.github/actions/setup-godot/action.yml), the [bundled engine notices](../../third_party/godot/),
the version in [editor selection](../../scripts/select_godot.sh),
and the documented engine version in [Development setup](../development/setup.md),
[AGENTS.md](../../AGENTS.md), [Copilot instructions](../../.github/copilot-instructions.md),
and [NOTICE](../../NOTICE). Run the headless suite and build both presets with
the new templates.

The current Godot notices are verbatim copies of
[LICENSE.txt](https://github.com/godotengine/godot/blob/ed1daf0bf001b61586d9930840f2f1394092c079/LICENSE.txt)
and [COPYRIGHT.txt](https://github.com/godotengine/godot/blob/ed1daf0bf001b61586d9930840f2f1394092c079/COPYRIGHT.txt).
When updating, refresh both copies from the same pinned engine commit and
review any changed Web export filenames against the release checks.
