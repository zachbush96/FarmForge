# FarmForge

Original cozy 3D farming and automation game built with Godot 4.5.2 and GDScript. Fully offline, landscape, no monetization. Native iOS development is in progress; the current playable slice runs on desktop.

## Current desktop gameplay

These are actual game-viewport captures from playable source [`8e8776b`](https://github.com/zachbush96/FarmForge/tree/8e8776b1c09e5140c772f0b08e300e1bf4299986), using isolated saves and the published original base assets. They are not mockups, iPhone footage, or the unpublished Windows detail/texture revision.

**Harvest and carry.** Nearby ripe crops move into a visible backpack stack. Click this poster to open the gameplay video.

[![Actual FarmForge desktop gameplay: harvesting crops with a visible six-item backpack stack](docs/media/harvest-stack.png)](docs/media/gameplay-desktop.mp4)

[Play the 22-second gameplay clip](docs/media/gameplay-desktop.mp4) · [Download MP4](https://github.com/zachbush96/FarmForge/raw/refs/heads/main/docs/media/gameplay-desktop.mp4) — 1280×720, 30 FPS, about 2.9 MiB, no audio.

The clip records the real scene and simulation through harvesting, market deposits, worker activity and tractor harvesting. Scripted controls and development funds bring the later actions into a short demonstration; this does not show normal progression timing or measured device performance.

| Market and worker | Tractor harvesting |
|---|---|
| [![Actual desktop gameplay: player at the market while an autonomous worker harvests corn](docs/media/market-worker.png)](docs/media/market-worker.png) | [![Actual desktop gameplay: purchased tractor harvesting through the crop field](docs/media/tractor-overview.png)](docs/media/tractor-overview.png) |

Click either screenshot for the full-resolution image.

## Run and test

Open `game/project.godot` in Godot 4.5.2 and press **F5** to run the project. Move with WASD/arrows or the virtual joystick; approach crops, market, cash and mill to interact. The current slice includes a worker, flour production, tractor and local save slots.

See [controls and QA handoff](docs/QA_HANDOFF.md), [test results](PLAYTEST_RESULTS.md), [known limitations](KNOWN_ISSUES.md), and [iOS export status](docs/IOS_RELEASE.md). Signed phone installation, full offline worker simulation and independent farm regions remain incomplete or unverified. [TASK_BOARD.md](TASK_BOARD.md) is the canonical ownership and asset-integration board.

## Refresh these captures

After the validated Windows detail/texture revision is integrated, capture the exact new main commit in an isolated copy/save directory using Godot's viewport movie writer (`--write-movie`, `--fixed-fps 30`). Repeat harvest/stack, market/worker and tractor actions; encode a small H.264 MP4 without audio or private metadata and replace only the selected media. Inspect several video timestamps, decode the whole clip, verify README links, and update the source commit and asset-status caption.
