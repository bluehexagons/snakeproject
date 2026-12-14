# Snake 3D

Steer a rolling jade snake through a glass arena. Collect gold gems, shatter
gray rocks and keep moving as your tail grows.

[Play in your browser](https://bluehexagons.github.io/snakeproject/) or
[download the Windows build](https://github.com/bluehexagons/snakeproject/releases/latest).
On Windows, extract the ZIP and run `snake3d.exe` from the extracted folder.

## Controls

| Input | Steer | Pause | Camera |
| --- | --- | --- | --- |
| Keyboard | WASD or arrow keys | Esc for menu, Space for quick pause | F |
| Mouse | Hold the left button to steer toward the pointer | Pause button | Camera button |
| Touch | Touch the playfield and drag in the direction you want to move | Pause button | Camera button |
| Gamepad | Left stick or D-pad | Start/Menu | Y / Triangle |

Choose **How to Play** for a quick guide. Use the speaker button or
the pause menu to mute sound. The game remembers your choice. After each
run, see your score, gems collected, rocks shattered and a tip for the next run.

Switch between overhead and angled views with the camera control. Navigate
menus with the arrow keys, Tab, and Enter, or the D-pad and A / Cross.

## How to survive

- Eating a gold gem adds a body piece, bumps up your cruising speed, and sends you
  into a short lunge. Faster pickups earn more points, from 10 to 30.
- Ground rings mark incoming rocks. A hard, direct hit during a lunge can
  shatter gray rocks. Red rocks, arena walls, and falling off the arena end
  the run. An X marks deadly rocks and body pieces. Jade body pieces can block
  you. Pieces that hit a wall turn red and become lethal to the head.
- Release steering to coast. Steer straight back to brake and reverse, or
  aim diagonally back to slow down and make a tighter turn. Once you start
  moving, keep making progress. If you stop or get pinned, the head changes
  color and a countdown warns you before the three-second timeout.

## Saved games

The game autosaves every five seconds during play and when you pause.
Switching away also pauses and saves the run. You can also return to the main menu from the pause menu
and choose **Continue** later. The camera returns to your saved view and
the arena waits for **Resume**, Space, Enter, or A / Cross. If saving fails
while you try to leave, the game stays paused so you can try again.

**New Game** asks before replacing a saved run. **Retry** starts a fresh
run after a loss. Your best score carries over. In the browser, use the same
site and browser profile to continue. If the menu says saves last only in
this tab, browser storage is unavailable. On Windows, saves live in
`%APPDATA%\Godot\app_userdata\snake3d`.

## Project documentation

See the [technical documentation](docs/README.md) for setup, architecture,
testing, builds, and releases. See [Contributing](CONTRIBUTING.md) to report
a bug or submit a change.

## License

The project software and documentation use the [Apache License 2.0](LICENSE).
Original artwork and sound assets are dedicated to the public domain under
[CC0 1.0 Universal](LICENSE-CC0.txt). See the [asset inventory](docs/distribution/assets.md)
for the scope of the dedication and [NOTICE](NOTICE) for third-party attribution.
The Windows and Web release packages include the project and Godot license files.
