#!/usr/bin/env python3
"""Check the itch.io release layout and compare ZIPs with the playable exports."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import sys
from zipfile import BadZipFile, ZipFile


ROOT = Path(__file__).resolve().parents[1]
COMMON = {"LICENSE", "LICENSE-CC0.txt", "NOTICE", "docs/distribution/assets.md",
          "GODOT_LICENSE.txt", "GODOT_COPYRIGHT.txt", "version.txt"}
FILES = {
    "web": COMMON | {"index.html", "index.js", "index.wasm", "index.pck", "index.png",
                     "index.icon.png", "index.apple-touch-icon.png",
                     "index.audio.worklet.js", "index.audio.position.worklet.js"},
    "windows": COMMON | {"snake3d.exe", "snake3d.pck"},
}


def check_plan():
    project = (ROOT / "project.godot").read_text(encoding="utf-8")
    match = re.search(r'^config/version="([0-9]+\.[0-9]+\.[0-9]+)"$', project, re.M)
    if not match:
        raise ValueError("Expected a three-part version in project.godot")
    version = match[1]
    presets = (ROOT / "export_presets.cfg").read_text(encoding="utf-8").splitlines()
    for key in ("file_version", "product_version"):
        if f'application/{key}="{version}.0"' not in presets:
            raise ValueError(f"Windows {key} must be {version}.0")
    if "variant/thread_support=false" not in presets:
        raise ValueError("The itch.io embed requires the single-threaded Web preset")

    plan = json.loads((ROOT / ".basaltwater/publishing.json").read_text(encoding="utf-8"))
    expected = {"web": f"snake3d-v{version}-web.zip",
                "windows": f"snake3d-v{version}-windows-x86_64.zip"}
    if plan["itch"]["game"] != "bluehexagons/snake-3d":
        raise ValueError("Expected the bluehexagons/snake-3d itch.io destination")
    if set(plan["itch"]["channels"]) != set(expected):
        raise ValueError("Expected exactly the web and windows publishing channels")
    for channel, name in expected.items():
        build = plan["itch"]["channels"][channel]
        archive = plan["builds"][build]["archive"]
        if archive.replace("{tag}", f"v{version}").replace("{version}", version) != name:
            raise ValueError(f"Publishing channel {channel} must select {name}")
    return f"v{version}", expected


def digest(stream):
    sha = hashlib.sha256()
    for block in iter(lambda: stream.read(1024 * 1024), b""):
        sha.update(block)
    return sha.hexdigest()


def check_embed(folder):
    html = (folder / "index.html").read_text(encoding="utf-8")
    config = re.search(r"const config = (\{.*\});", html)
    if not config or 'src="index.js"' not in html or "threads: false" not in html:
        raise ValueError("Expected a relative, single-threaded Godot Web entry point")
    engine = json.loads(config[1])
    for name in ("index.wasm", "index.pck"):
        if engine["executable"] != "index" or engine["fileSizes"][name] != (folder / name).stat().st_size:
            raise ValueError(f"Web loader does not match {name}")
    # The fixed set of short paths is well under the itch.io file count and path limits.
    sizes = [(folder / name).stat().st_size for name in FILES["web"]]
    if max(sizes) > 200_000_000 or sum(sizes) > 500_000_000:
        raise ValueError("Web build exceeds itch.io's default uncompressed size limits")


def verify_export(directory, platform, archive, tag):
    folder = directory / platform
    files = {p.relative_to(folder).as_posix() for p in folder.rglob("*") if not p.is_dir()}
    if files != FILES[platform]:
        raise ValueError(f"{platform} has missing or unexpected files: {sorted(files ^ FILES[platform])}")
    if (folder / "version.txt").read_text(encoding="utf-8").strip() != tag:
        raise ValueError(f"{platform} version.txt does not match {tag}")
    if platform == "web":
        check_embed(folder)
    pack = folder / ("index.pck" if platform == "web" else "snake3d.pck")
    data = pack.read_bytes()
    if not data.startswith(b"GDPC") or any(marker in data for marker in (
            b"basaltwater.json", b".basaltwater/", b"scripts/gameplay_test.gd", b"scripts/test_runner.gd")):
        raise ValueError(f"Invalid game pack or development files in {pack}")

    with ZipFile(directory / archive) as bundle:
        if sorted(bundle.namelist()) != sorted(files):
            raise ValueError(f"{archive} must contain the export once, at the ZIP root")
        for name in files:
            path = folder / name
            if path.is_symlink() or not path.stat().st_size:
                raise ValueError(f"Expected a nonempty regular file at {path}")
            with path.open("rb") as source, bundle.open(name) as packed:
                if digest(source) != digest(packed):
                    raise ValueError(f"{archive} differs from staged {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--plan-only", action="store_true")
    parser.add_argument("directory", nargs="?", type=Path, default=ROOT / "build/release")
    args = parser.parse_args()
    tag, archives = check_plan()
    if not args.plan_only:
        for platform, archive in archives.items():
            verify_export(args.directory, platform, archive, tag)
    print(f"{tag} release {'plan' if args.plan_only else 'archives'} verified")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, BadZipFile) as error:
        sys.exit(f"Release check failed: {error}")
