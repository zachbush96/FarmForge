# FarmForge · Cider Hollow

Cut a row of corn, watch the bundles pile up over your shoulders and run the stack to market. Spend the proceeds on a harvesting crew, faster equipment and a second produce stand beyond the north gate. FarmForge runs locally in Godot 4.5.2 with three save slots. The farm uses in-game earnings only.

| Carry a harvest | Put the crew to work | Open a second counter |
|:---:|:---:|:---:|
| ![Cash and a tall harvest ride on the farmer's back](docs/media/field-stack.png) | ![Three hired farmhands appear around the wooden pallet](docs/media/field-crew.png) | ![The open garden market and its separate cash tray](docs/media/field-garden.png) |

These are frames of the game running in a portrait window on a Mac. See [how it was tested](reports/FIELD_VERIFICATION.md) for the build, device checks and limitations.

## Play

Open `game/project.godot` with Godot 4.5.2 and press F5. With Godot on your path, you can also run the following from the repository root.

```sh
godot --headless --path game --import
godot --path game
```

- Drag on the lower part of the screen, use WASD or the arrow keys, or move the left stick on a controller. Walk through ripe crops to harvest them. The joystick, tap movement, handedness, audio and reduced motion are adjustable in **Settings**.
- Take the first 12 corn to **Sell**. Buyers pay into a separate tray. Walk to the banknotes to collect $36. Bills sit beneath the produce on your back and leave every pack space free.
- Stand on **Hire hands** to start paying the $45 price. The bar fills before the first bill leaves. Step off to stop paying. The next visit starts at the remaining balance. **Buy now**, E and **Farm → Upgrades** let you pay the rest immediately when you have enough.
- Choose **Farm → Team → Stock pallet** to have all three hands pick crops while you ferry the harvest. **All crops** puts the driver on deliveries. Choose **Corn only** to leave the wheat alone, or **Mill flour** to automate the mill.
- Deposit two wheat at the mill's **IN** pad, then pick up flour at **OUT**. Train the team, improve irrigation, speed up the mill, expand the pack or buy a tractor. Stand by your tractor and tap **Ride tractor** or press E.
- Hire a seller to double throughput at the main market. Open the north gate and pick carrots and tomatoes. The garden seller pays an extra $2 per vegetable. Both stands have their own stock, queue and till.
- Use **Farm → Saves** to save or switch farms. Stored goods sell, the mill runs and crops grow while you are away. Workers wait for you to return.

[Prices and assignments](GAME_DESIGN.md) · [Gameplay observations](reports/FIELD_NOTES.md) · [Independent review](reports/FIELD_QA.md) · [Known limits](KNOWN_ISSUES.md)

## Development

Run `bash tools/stations.sh check` for an isolated test suite, `bash tools/stations.sh trip` for a touch-driven progression and relaunch, or `bash tools/stations.sh play` for the keyboard route. The tests create disposable projects with distinct save identities.

[QA commands](docs/QA_HANDOFF.md) · [iPhone builds](docs/IOS_RELEASE.md) · [Architecture](ARCHITECTURE.md) · [Asset sources](asset_factory/README.md) · [Task board](TASK_BOARD.md)
