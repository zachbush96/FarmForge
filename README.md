# FarmForge · Cider Hollow

Grow corn and wheat, fill a roadside stall and put a farmhand in charge of flour deliveries. This original Godot 4.5.2 farming game runs locally in landscape with no ads, accounts or purchases. The current farm is a playable development build.

## Finding your way around Cider Hollow

| Tap to move · simulated touch | Building visibility · desktop |
|---|---|
| ![Farmer beside the market after the lower-left tap](docs/media/review-stall.png) | ![Farmer visible through the mill](docs/media/review-mill.png) |
| ![Progress toward the first pack upgrade at the till](docs/media/review-pack.png) | ![Driver visible through the striped awning](docs/media/review-driver.png) |

Enable **Settings → Tap to move**. Tap the stall or mill to walk to its loading area. Drag on the stick side to steer. Buildings turn translucent when they would hide a farmer or driver.

| Mixed harvest · desktop | Theme purchase · desktop |
|---|---|
| ![A full pack with wheat offers a choice between milling and selling](docs/media/review-wheat.png) | ![Orchard theme price and shared farm explanation before purchase](docs/media/review-theme.png) |

These are Godot viewport captures on Mac from [ce0d944](https://github.com/zachbush96/FarmForge/tree/ce0d944bb0bfa1126ce123bb5691b8313c46fa5e). The left column of the first table uses injected screen touches. The other views use scripted desktop controls. The driver and theme tests use development funds. Physical iPhone input remains unverified.

[Interaction tests](reports/INTERACTIONS.md) · [Earlier gameplay video with sound, build 6ba54e6](https://github.com/zachbush96/FarmForge/raw/refs/heads/main/docs/media/cider.mp4) · [Original overhaul](reports/HILL.md)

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
