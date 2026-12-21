# FarmForge · Cider Hollow

Grow corn and wheat, fill a roadside stall and put a farmhand in charge of flour deliveries. This original Godot 4.5.2 farming game runs locally in landscape with no ads, accounts or real-money purchases. The current farm is a playable development build.

## Phone-sized play

| First launch · simulated phone safe area | Standing purchase · earned money |
|---|---|
| ![Larger phone controls inset from the simulated notch and home indicator](docs/media/phone-start.png) | ![Standing on the pack footprint buys eight spaces using earned money](docs/media/phone-purchase.png) |
| ![A rejected hire keeps the phone-sized Farm sheet open with Need $9 more](docs/media/phone-failure.png) | ![Compact landscape layout with readable controls](docs/media/phone-small.png) |

These are real Mac Godot renders of gameplay source [bf4c772](https://github.com/zachbush96/FarmForge/tree/bf4c772edf0d7b5316ae17f76dc8e9d56c0bc43f), with simulated phone display metrics and fresh isolated saves. The notched fixture is 844×390 points with 59-point side insets and 21-point bottom inset. The compact fixture requests 667×375; macOS renders 668×376. Physical iPhone touch, haptics and performance remain unverified.

Stand on a marked circle to deliver produce, collect sales, deposit wheat or pick up flour. Purchase spots fill a ring for **0.8 seconds** before buying. Step away or open a menu to cancel. Each purchase attempt requires a new entry; the Farm menu remains available with keyboard focus and Enter. **Settings → Tap to move** enables tap movement.

[Phone preparation and final polish evidence](reports/PHONE_READY.md) · [Local Xcode instructions](docs/IOS_RELEASE.md) · [Station regression evidence](reports/STATIONS_REVIEW.md)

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
