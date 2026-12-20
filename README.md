# FarmForge · Cider Hollow

Grow corn and wheat, fill a roadside stall and put a farmhand in charge of flour deliveries. This original Godot 4.5.2 farming game runs locally in landscape with no ads, accounts or purchases. The current farm is a playable development build.

## Standing on spots

Stand on a marked circle to deliver produce, collect sales, deposit wheat or pick up flour. Pack, farmhand and tractor purchase spots fill a ring for **0.8 seconds** before buying. Step away or open a menu to cancel. Each purchase attempt requires a new entry; the Farm menu remains available with keyboard focus and Enter.

| Earned pack upgrade · desktop | Separate flour pickup · desktop |
|---|---|
| ![Standing on the pack spot purchases eight spaces with earned money](docs/media/stations-pack.png) | ![Two flour in the pack after visiting the output footprint](docs/media/stations-mill-pickup.png) |
| ![Produce delivered on the marked market circle](docs/media/stations-delivery.png) | ![Tap arrival at the till in narrow landscape with simulated touch](docs/media/stations-touch.png) |

These are real Godot viewport captures from gameplay source [ab9f9b3](https://github.com/zachbush96/FarmForge/tree/ab9f9b314694148e3e05fd357fb247bed5eaa745). The desktop route uses injected WASD and pointer input, normal harvesting, prices and earned money. The narrow view uses injected screen touches. No development funds, teleports or save resets were used. Physical iPhone input remains unverified.

[Station verification and purchase-failure capture](reports/STATIONS_REVIEW.md) · [Earlier interaction tests](reports/INTERACTIONS.md) · [Earlier gameplay video with sound, build 6ba54e6](https://github.com/zachbush96/FarmForge/raw/refs/heads/main/docs/media/cider.mp4)

## Play

Open game/project.godot with Godot 4.5.2 and press F5. With the Godot binary on PATH you can also run these commands from the repository root.

```sh
godot --headless --path game --import
godot --path game
```

- Move with WASD, arrows, a controller left stick or the on-screen stick. Cut ripe crops by walking through them. Stand on **Deliver produce** to unload steadily. Customers buy the displayed goods; stand on **Collect sales** beside the till to collect the money.
- Use the **Pack +8**, **Hire hand** and **Tractor** purchase spots, or open **Farm** for upgrades, hiring, assignments and three local save slots. E or **Buy now** buys immediately while on a purchase spot. After buying the tractor, walk to it east of the wheat and tap **Ride tractor** or press E.
- Bring wheat to **Wheat → mill**. Each five-second batch uses two wheat. Move to the separate **Flour pickup** circle to collect the output, or assign **Mill flour** to your farmhand for harvesting, pickup and delivery. **Corn only** leaves wheat for manual milling.
- **Settings** includes handedness, joystick position, sensitivity, fixed or floating controls, tap movement, zoom, frame cap, shadows, reduced motion, sound and haptics. F10 opens desktop development tools.

## Development

See [native iOS instructions](docs/IOS_RELEASE.md), [QA](docs/QA_HANDOFF.md), [limitations](KNOWN_ISSUES.md), [the task board](TASK_BOARD.md) and [asset sources](asset_factory/README.md). Orchard is a theme preview. Offline simulation advances stored stock, crop growth and the mill without a time cap. The farmhand pauses while away.

Run `tools/stations.sh play` for a fresh isolated graphical economy route and reload, or `tools/stations.sh touch` for narrow landscape with simulated touches. Both retain their isolated saves and captures. See the station report for the checked boundary, cancellation and conservation suite.
