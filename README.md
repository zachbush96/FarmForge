# FarmForge · Farm Road

Start with corn in Cider Hollow. Turn the proceeds into an orchard, a berry farm or a network of workshops, rail depots and town stores. FarmForge runs locally in Godot 4.5.2. Each of the three save slots holds its own network. All purchases use in-game earnings.

| Pick your next farm | Export cider by rail | Bring berries to market |
|:---:|:---:|:---:|
| ![Two illustrated land offers and their prices](docs/media/road-map.png) | ![A train collects crates from the orchard](docs/media/road-export.png) | ![A blueberry harvest at Rainy Lake](docs/media/road-lake.png) |

These are portrait gameplay captures from a Mac. See the [release checks](reports/ROAD_VERIFICATION.md).

## Have $4,000 already?

Tap the folded map at the top of the screen. Choose **Copper Orchard** and tap **Buy & visit** for $1,250. In **Build**, hire two pickers and buy a delivery truck, a workshop and auto deposit. The total including land is $3,806. Your home farm, pack size and unfinished upgrades stay with the slot.

Watch the order below the guide, then open **Orders** to change the truck route. After 50 sales you can hire a manager. Open **Town** to staff new shops, or build a freight line to ship your finished goods at a premium. Return to **Farms** for the next pair of offers. Each property stays playable.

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
- Use **Map → Save slots** to switch games. Use **Map → Farms** to visit properties in the same game. Stored goods sell, workshops run and crops grow while you are away. Pickers rest. Managers and town staff earn for up to eight hours per absence.

[Prices and assignments](GAME_DESIGN.md) · [Gameplay observations](reports/FIELD_NOTES.md) · [Independent review](reports/ROAD_QA.md) · [Known limits](KNOWN_ISSUES.md)

## Development

Run `bash tools/stations.sh check` for the isolated suite and `LONG_ROAD=yes bash tools/stations.sh road` for a two-farm touch route with a relaunch. Tests create disposable projects with distinct save identities.

[QA commands](docs/QA_HANDOFF.md) · [iPhone builds](docs/IOS_RELEASE.md) · [Architecture](ARCHITECTURE.md) · [Asset sources](asset_factory/README.md) · [Task board](TASK_BOARD.md)
