# Architecture

[project.godot](../../project.godot) defines the startup scene, input actions,
autoloads, physics settings, and renderer. The game starts in the
[main menu](../../scenes/main_menu.tscn). **New Game** and **Continue** both
open the [arena scene](../../scenes/main.tscn) through the
[loading overlay](../../scenes/arena_loading.tscn). Retry and returning to the main menu use the same overlay. It covers the old
scene, loads and sets up the destination, then fades out before returning
input to the game. New Game and Retry clear the current run after the arena resource is ready.
The main menu asks before discarding a valid save. Continue restores the
camera and enters quick pause so the player can inspect the board before
resuming. Both native and Web builds draw the overlay before loading the
scene on the main thread. The [Web export shell](../../web/shell.html) shows download progress
and fades into the main menu once the canvas is ready.

## Arena and session

- [GameManager](../../scripts/game_manager.gd) connects the arena to the HUD
  and coordinates scoring, spawning, autosave, and resume. Playing, quick
  pause, menu pause, and game over are distinct session modes. Both pause
  modes suspend arena simulation. Pausing checkpoints the run so browser
  storage can start syncing before the player leaves. Game over disables steering and lets the
  arena continue in slow motion so the body can break apart.
- [ArenaSpawner](../../scripts/arena_spawner.gd) chooses placements for food
  and rocks based on clearance from the snake and other objects. Food
  placement falls back to a wider search when the center is crowded. The
  manager requests a refill after pickups and on the autosave interval.
- [GameplaySteering](../../scripts/gameplay_steering.gd) handles keyboard,
  mouse, touch, and gamepad steering. [GameUI](../../scripts/ui.gd) lays out
  the HUD and reports the available play area to
  [GameCamera](../../scripts/game_camera.gd), which orbits the arena on a fixed
  axis and frames the projected bounds within the available area. During
  play it eases toward the head with a bounded lead and pulls back at speed.
  Quick pause stops tracking while still allowing the player to switch views.

## Physics and feedback

- [Player](../../scripts/player.gd) drives head movement, sweeps the head's
  path for pickups, and records the trail. Each physics tick it walks the
  trail from the head and assigns body targets at fixed distances.
- [Segment](../../scripts/segment.gd) follows its target and enables collisions
  once it has grown and there is room for the full collider.
  [Rock](../../scripts/rock.gd) handles falling, landing, and shattering.
  Both share collision feedback and rigid-body behavior with
  [PhysicsObject](../../scripts/physics_object.gd).
- [SoundFx](../../scripts/sound_fx.gd) builds a stereo sound bank at launch.
  [GlassChime](../../scripts/glass_chime.gd) layers detuned partials and
  short-lived glass overtones, then renders filtered echoes and diffusion
  into the PCM. This keeps the room sound on Web sample playback and lets
  mute stop the tails. Pickups and impacts follow a D major pentatonic
  scale. Impacts have a limited voice pool, and warnings and loss share
  a reserved voice. Double-score pickups add a fifth between the main
  strike and its octave.
- [GlassWind](../../scripts/glass_wind.gd) filters seeded stereo noise
  through two resonators. Native playback crossfades the loop boundary.
  Web playback eases into a lull while the browser reschedules the sample.
  Its dedicated voice carries across scenes and quiets during pauses and
  after a loss.
  The title adds occasional chimes. Web ambience waits for input, and
  muting or losing focus stops all voices, including their echoes.
- [DebugTelemetry](../../scripts/debug_telemetry.gd)
  samples body state and aggregates contacts in
  [Web debug builds](testing.md#web-physics-traces).

## Rendering and interface

The [Blender source](../../artwork/blender/pieces.blend) contains the serpent,
pickup, stone and shard. Godot imports their [Wavefront meshes](../../artwork/meshes/)
directly. Normal builds and CI need no Blender installation. For model edits
use Blender 4.3.2, save the source, then run this from the project root.

```sh
blender -b artwork/blender/pieces.blend --python-exit-code 1 --python artwork/blender/export_meshes.py
```

Each mesh object exports to a file with the same name. The exporter removes
layout offsets and applies modifiers. Keep the eyes and diadem relative to the
head origin. Preserve the UVs on both eye domes and the 30 diamond panels of
the bead. The shaders use these coordinates for the irises and engraved
lines. Check in the source, mesh exports and Godot import sidecars together.

[RollingGlass](../../scripts/rolling_glass.gd) measures horizontal travel and
uses the nominal rolling radius to update the [glass shader](../../shaders/glass_surface.gdshader).
The shader turns the body vertices and normals together while the collision
shapes stay locked. On the head, the mineral pattern rolls beneath the
steering face. The [topaz](../../shaders/topaz.gdshader) reflects light across
the facets of the crown and its gold setting. [Stone](../../shaders/rough_stone.gdshader)
uses broad bands and smoother quartz seams over beveled edges. Rock and
snake instances share geometry and keep separate tint and impact parameters.
[Filtered noise](../../shaders/mineral.gdshaderinc) supplies texture in local
coordinates on moving objects and world coordinates on the table.

The arena pairs
[etched glass tiles](../../shaders/arena_floor.gdshader) with a
[fluted frame](../../shaders/arena_frame.gdshader) and ruby hazard rails.
The tiles draw before the other transparent surfaces so the snake, rocks,
and gold pickups stay visible. The arena, title and loading screens share a
[cut glass backdrop](../../shaders/cut_glass.gdshaderinc).
A [studio sky](../../shaders/studio_sky.gdshader) supplies static environment
reflections. The warm key light casts shadows from the rail and low-poly
proxies attached to the glass bodies. This lets the bodies stay translucent
while their silhouettes can still anchor them to the floor.

The [air above the board](../../scripts/board_air.gd) uses a single MultiMesh
for the menu or arena. Its [shader](../../shaders/board_air.gdshader) bends
thin strips along streamlines. A local seed keeps the effect independent of
spawn choices. The air and moving studio lights follow the arena pause state.

Render layer 2 receives the local lights on the glass floor. Keeping the
moving lights off the rocks and handing each light to the next gem immediately
avoids changing the number of lights on a material during a pickup. When
entering the arena, the loader draws sample effects and score glyphs under
the opaque cover so the driver can compile their shaders before play.
A short particle preprocess on the gem starts the fireflies during loading.

The head casts a jade light and sheds a short wake as it moves.
[Glint particles](../../shaders/glint.gdshader) turn toward either camera
and fade with particle age. Each new score popup triggers one
[pickup burst](../../scenes/pickup_burst.tscn) in the gameplay container.
The ripple draws between the transparent floor and the pieces. Its tween
pauses with the snake, independently of the gem shrinking into the head.

The [main menu](../../scenes/menu_snake.tscn) uses the arena's
[head](../../scenes/snake_head.tscn), [body](../../scenes/snake_bead.tscn)
and [pickup](../../scenes/pickup_gem.tscn) visual scenes. Collision shapes,
steering and scoring stay on the gameplay parents. The
[menu animation](../../scripts/menu_snake.gd) spaces the beads by distance
along an S curve and aims the head at the gold gem. Each bead has its own
rolling material. The menu and arena floors share the
[etched tile shader functions](../../shaders/glass_tiles.gdshaderinc).
The lettering, icons and interface borders are layered Inkscape SVGs in
[artwork](../../artwork/). Keep the view boxes when editing the paths. The
button and panel borders use nine-slice margins to preserve their corners.
Godot imports controls and icons as DPI textures, and the title as a
mipmapped texture for its variable width. [DisplayScale](../../scripts/display_scale.gd)
scales the interface in eighth steps on large windows, with the Web device
pixel ratio as a minimum. Layout and input use the same logical coordinates
while the arena renders at the full window resolution.

The loading screen sets its theme and title at runtime because Godot loads autoload
scenes before it imports SVGs on a fresh checkout.
The main menu and HUD share [the arena theme](../../resources/arena_theme.tres)
for panel and button styling. The HUD projects the head and lethal body
and rock positions onto the screen, keeping their marks readable at both
camera angles. The player reports a loss reason to the manager for the
game over panel. Menu panels layer a
[glass reflection](../../resources/menu_glass.tres) behind their controls.

## Saved runs

[GameState](../../scripts/game_state.gd) validates and stores the run and best
score separately under Godot's `user://` directory. The optional
`angled_view` flag defaults to overhead in older saves. Sound preferences
live in a separate `sound.cfg` beside the save. Writing a run or score stages a
`.tmp` file and backs up the previous primary as `.bak` before replacement.
Loading tries the backup if the primary is missing or invalid. The next write
preserves the backup when the primary is unreadable.

[SaveVector](../../scripts/save_vector.gd) validates and serializes vectors as
`{x, y, z}`. Saves use the body's live position and velocity. Older saves
can contain optional position aliases. Player restores its own body and trail,
reconstructing a missing trail from saved segment positions and placing fallen
body pieces and trail points back at body height. The manager restores saved
rocks before refilling food so placement accounts for hazards already present.

On Web the [shell](../../web/shell.html) also keeps the latest checkpoint
in tab-scoped session storage. A reload can interrupt a pending IndexedDB
write. Tabs share a random revision marker in local storage so that a
reload skips checkpoints superseded by a save or deletion in another tab.
Only the marker is shared this way. Startup validates the checkpoint,
keeps a newer file if present, and replays any pending save or deletion.
If an embed denies session storage, Godot still uses its normal save files.

When changing persistence, check an older save with missing optional fields
and a current save with in-progress state such as a queued lunge or a falling
rock. See [Testing](testing.md) for the isolated save fixtures.
