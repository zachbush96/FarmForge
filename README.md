# FarmForge · Cider Hollow

Grow corn and wheat, fill a roadside stall and put a farmhand in charge of flour deliveries. This original Godot 4.5.2 farming game runs locally in landscape with no ads, accounts or purchases. The current farm is a playable development build.

[![Cider Hollow at the start of a new farm](docs/media/cider-start.png)](docs/media/cider.mp4)

[Watch the desktop route with in-game sound](https://github.com/zachbush96/FarmForge/raw/refs/heads/main/docs/media/cider.mp4) · [Before and after](reports/HILL.md) · [Independent review](reports/CRITIC.md)

| Full pack | Tractor harvest |
|---|---|
| ![Corn and wheat in a full backpack](docs/media/cider-load1.png) | ![Seated farmer driving the red tractor](docs/media/cider-ride.png) |

Captured directly from [6ba54e6](https://github.com/zachbush96/FarmForge/tree/6ba54e680de56b86e7392e594977f23d5a3e8bf8) in the Mac viewport. The script uses keyboard events, clicks visible buttons and waits for customer purchases in real time. It starts empty. No development money, warps or speed changes. The recording ends at the first flour pickup. Device and human playtests are separate.

## Play

Open game/project.godot with Godot 4.5.2 and press F5. With the Godot binary on PATH you can also run these commands from the repository root.

```sh
godot --headless --path game --import
godot --path game
```

- Move with WASD, arrows, a controller left stick or the on-screen stick. Cut ripe crops by walking through them. The striped market takes goods automatically. Visit the gold till beside it to collect sales.
- Open **Farm** for pack upgrades, hiring, assignments, the tractor and three local save slots. After purchase, walk east of the wheat to the tractor and tap **Ride tractor** or press E.
- Bring wheat to the windmill. Each five-second batch uses two wheat. Wait nearby to collect flour, or assign **Mill flour** to your farmhand for harvesting, pickup and delivery. **Corn only** leaves wheat for manual milling.
- **Settings** includes handedness, joystick position, sensitivity, fixed or floating controls, tap movement, zoom, frame cap, shadows, reduced motion, sound and haptics. F10 opens desktop development tools.

## Development

See [native iOS instructions](docs/IOS_RELEASE.md), [QA](docs/QA_HANDOFF.md), [limitations](KNOWN_ISSUES.md), [the task board](TASK_BOARD.md) and [asset sources](asset_factory/README.md). Orchard is a theme preview. Offline simulation advances stored stock, crop growth and the mill without a time cap. The farmhand pauses while away.
