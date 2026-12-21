# Farm Road test handoff

## Farm Road

```sh
bash tools/stations.sh check
SIZE=320x568 PHONE_SIDE=0 PHONE_BOTTOM=0 bash tools/stations.sh valley
LONG_ROAD=yes bash tools/stations.sh road
godot --headless --path game --script res://tests/road_pacing.gd -- --seconds=14400 --complete --early --shops
godot --headless --path game --script res://tests/road_pacing.gd -- --seconds=14400 --automatic --early --shops
```

The road route seeds a disposable project with a $4,000 v2 wallet, trained crew, older inventory and $11 already paid toward the pack. Use `MOVIE=yes` for a recording. The long route earns later funds through play, staffs a shop, exports goods, starts a second farm and verifies it in another process. The pacing scripts use in-memory simulations and scripted decisions. They measure economy and persistence independently of rendering.

Use the Godot 4.5.2 Compatibility editor. From the repository root, set `FARMFORGE_GODOT` to the executable or put `godot` on PATH. The launcher also recognizes the local FarmForgeTools install on macOS.

## Isolated checks

```sh
bash tools/stations.sh check
python3 -B -m unittest discover -s tools/tests
```

The first command copies the game under a new application name, imports that copy and checks the simulation, economy, progression, offline behavior, assets, cargo and station lifecycle. It includes a deterministic 25,000-action stress run. Logs stay with the temporary project. The second command tests the UIKit export hook. Run `python3 asset_factory/validate_assets.py` in a disposable checkout to check original models, hashes, texture metadata and budgets. That validator regenerates metadata.

## Play through the game

```sh
bash tools/stations.sh trip
bash tools/stations.sh play
bash tools/stations.sh touch
bash tools/stations.sh phone
SIZE=390x844 PHONE_SIDE=0 PHONE_TOP=58 PHONE_BOTTOM=34 bash tools/stations.sh phone
SIZE=320x568 PHONE_SIDE=0 PHONE_BOTTOM=0 bash tools/stations.sh phone
SIZE=667x375 PHONE_SIDE=0 PHONE_BOTTOM=0 bash tools/stations.sh phone
```

- **trip** steers through a partial hire and its completion, team assignment changes, staffing the stall, training, utilities, a larger pack and the garden. It pays part of the second seller's wage, collects from the main till, returns to finish the hire and checks a garden sale at premium prices. It earns every purchase from a fresh wallet. Touch events drive the stick and the Team menu. A new process reopens the save to check both sellers, upgrades and garden produce. The recording advances at 30 fixed frames per second.
- **play** opens the regular scene first, then uses keyboard and pointer inputs to earn a pack, team and tractor. It feeds the mill, collects flour, drives, dismounts and checks a reload. Reported frame samples measure desktop rendering.
- **touch** checks simulated diagonal drags, second fingers, cancellation, tap-to-move, preferences, focus loss and failed hiring.
- **phone** exercises simulated point sizes and safe insets. It includes a scrolled purchase denial, both hands, small-screen stick clearance, an interrupted payment and a reload. The default fixture is 844×390 with 59-point side insets and 21 points at the bottom.

The launcher reports the output directory. Its `cap` subdirectory contains viewport screenshots. It uses fresh app identities and does not clear an existing slot. Incidental desktop focus loss is released by the input harness. Separate tests explicitly check suspension, focus, background progress and cancellation.

## Record a portrait playthrough

```sh
MOVIE=yes SIZE=780x1688 bash tools/stations.sh trip
```

This produces `field-trip.avi` next to `cap`. Godot renders its own game and stereo soundtrack. Allow about 2 GB of free scratch space. Check the actual stream dimensions and duration before encoding. The example below runs in the printed directory.

```sh
ffprobe -v error -show_entries stream=codec_name,width,height,duration,channels field-trip.avi
ffmpeg -i field-trip.avi -c:v libx264 -preset veryfast -crf 19 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart field-trip.mp4
```

## Additional routes

`tools/route.sh` is an older keyboard, menu, gesture and performance harness. Import the editor project first. Set `BENCH=yes` to skip numbered JPEGs, `GESTURES=yes` for drag and slot protection, `REVIEW=yes` for camera and target checks or `JOB=yes` for a driver flour delivery. The gesture test writes a malformed second slot only in its disposable profile. The older development `--playtest` fixture uses warps and seeded funds.

On hardware, check one-handed play, orientation changes, sound, haptics, screen cutouts, loading and background/resume. Use the [local phone procedure](IOS_RELEASE.md). Keep player saves intact. Fixed-step recordings cannot measure physical device speed.
