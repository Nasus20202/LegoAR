# LegoAR

Build with LEGO bricks on a real table, in AR. Project for Mobile Multimedia Applications (MAM) at Gdańsk Tech, variant II.

Made with Godot 4.7.2 and [PocketAR](https://github.com/doublesymmetry/pocketar) for ARCore.

## What it does

- Point the phone at a table, then tap it to put down a 16x16 baseplate.
- Build: place bricks that snap to the studs and stack. Rotate, pick from 8 shapes and 7 colours.
- Remove or repaint bricks, and undo.
- Knock down: the whole build falls apart with physics.
- Sounds and small particle bursts for everything you do.

## Download

Every push to `main` builds an APK and publishes it under [Releases](https://github.com/Nasus20202/LegoAR/releases/latest).

## Setup

Requires Godot 4.7.2+ with export templates, the Android SDK and JDK 17.

```sh
./tools/get_pocketar.sh   # downloads the AR plugin (not in git, ~110 MB)
godot -e
```

On desktop the app replays a recorded table (`fixtures/table.jsonl`), so you can build without a phone.

## Running on a phone

Requires an ARCore phone with arm64 and Android 10+. Enable USB or wireless debugging, connect with `adb`, then:

```sh
godot --headless --install-android-build-template --export-debug Android build/LegoAR.apk
adb install -r build/LegoAR.apk
```

Or press the Android button in the top right of the editor.

## Code

| File | |
| --- | --- |
| `scripts/main.gd` | AR session, input, placing the baseplate, HUD |
| `scripts/builder.gd` | Build, remove, paint, undo, knock down |
| `scripts/baseplate.gd` | The board and its stud grid |
| `scripts/brick.gd` | One brick |
| `scripts/brick_type.gd` | Brick shapes |
| `scripts/lego.gd` | Sizes, colours, mesh generation |
| `scripts/effects.gd` | Particles |
| `scripts/sfx.gd` | Sounds (autoload) |

The sounds are generated with `tools/make_sounds.sh` (needs SoX).

## Tests

```sh
godot --path . --script res://tests/run.gd
```

They cover the stud grid, stacking, undo, painting, knocking down and placing the board on the recorded table. CI runs them on every push, then builds the APK and checks it has the AR plugin and camera permission. The app isn't started on an emulator in CI: PocketAR is arm64 only and the x86_64 emulator's ARM translation crashes in Vulkan.
