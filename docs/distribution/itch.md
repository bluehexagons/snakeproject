# Snake 3D on itch.io

The [publishing plan](../../.basaltwater/publishing.json) maps GitHub Release
assets to [bluehexagons/snake-3d](https://bluehexagons.itch.io/snake-3d).
Both channels use the same release tag. Neither ZIP has a wrapper directory.

| Channel | Release asset | Player entry point |
| --- | --- | --- |
| `web` | `snake3d-{tag}-web.zip` | `index.html` at the ZIP root |
| `windows` | `snake3d-{tag}-windows-x86_64.zip` | Extract and run `snake3d.exe` alongside `snake3d.pck` |

## Rehearsal

Run from the repository root. The [build instructions](releases.md#basaltwater-builds-and-preview)
list the prerequisites. These commands work without a storefront login or an
existing Git tag. They do not upload anything.

```bash
basaltw manifest ci --json
tag=$(cat build/release/web/version.txt)
basaltw manifest check --tag "$tag" --assets-dir build/release --checksums SHA256SUMS --json
```

Check for two Default destinations on the expected page, both present with
verified checksums. Only `web` should have `browser: true`. Use the packaged
Web directory for the private preview. Check startup, steering, both cameras,
pause, sound, focus loss and Continue after reloading. Test the Windows
download on Windows from a newly extracted folder.

## Storefront handoff

1. After an authorized [tagged release](releases.md#publishing-a-release),
   check that both ZIPs and the matching `SHA256SUMS` are GitHub Release
   assets. Use those bytes throughout the rollout. Do not rebuild between
   review and upload.
2. On the publishing host, review and import the plan from the default
   branch in **Publishing → Project settings**. Confirm the GitHub repository,
   release tag, page ownership and both channel names. Keep Butler sign-in and
   private receipts on that host.
3. The plan has only **Default**. An upload can immediately replace the
   playable game or download on that page. Check visibility and obtain
   release approval before dispatch. For a separate Testing rollout, first
   configure a distinct restricted itch.io page as `itch.testing_game` and
   verify both channels there against the same archives.
4. For the first upload, set the project kind to **HTML** in the itch.io
   editor. Mark the Web upload playable in the browser and the desktop
   download for Windows. Start with click to play, a 960 × 540 embed and a
   fullscreen button. The Web export uses relative paths and a single thread.
   Check [HTML game settings](https://itch.io/docs/creators/html5) and
   [Butler channel setup](https://itch.io/docs/butler/pushing.html).
5. Wait for processing. Open the itch.io page with the intended access,
   verify the version, play the embed and test the download. Check keyboard
   focus after clicking outside the frame and saved progress after reloading.
   A storage warning means saves only last for the current tab. Confirm
   browser play in Basaltwater only after the actual page passes.

## Suggested listing

**Snake 3D**

Steer a rolling snake of jade glass across an etched arena. Collect gold gems
to grow, then use the burst of speed to shatter gray rocks. Every turn gets
tighter as your tail grows. Watch for red pieces, avoid the walls and keep
moving.

Play with WASD, arrow keys or a controller. Hold the left mouse button to
aim, or drag on the playfield. Press F to switch views, Space to pause or
Esc for the menu. The speaker button controls the wind and glass chimes.

**Windows** · Extract the whole ZIP before opening `snake3d.exe`.

**Saved runs** · Progress stays on the current device. Browser saves depend
on the site, profile and storage permissions.
