# FarmForge architecture

## Simulation and persistence

The v3 save loader validates a fresh simulation before swapping state. The first successful migration preserves a byte-for-byte backup of the v1 or v2 slot before writing. An unfinished v2 pack keeps its quoted cost. New purchases use the current price curve.

`farm_catalog.gd` derives the two offers at each stop from the property number and fork. `road.gd` owns the wallet-facing transactions, property list, shared services, shop permits and time accounting. `property.gd` owns each field, crew, production line, freight, till and recurring order. A picker cuts one cell. A workshop batch takes two raw units and creates one item. The stock invariant is

```
picked = pack + pallet + hopper + counter + freight + sold + batches
```

Only the active property runs pickers. A pending list advances other properties with unfinished work. Stock settles at the time of sale and automatic deposits reach the wallet before the player travels back. Idle fields catch up their growth on visit. Managers trade wholesale while elsewhere, excluding the active farm. Town staff trade separately. A closed session pays these services for up to eight hours.

`game/systems/simulation.gd` owns all inventory, crop growth, prices, purchase balances, upgrade levels, sale receipts and mill batches. Crop definitions and recipes live in `game/data/content.json`. Transfers check both ends before mutating quantities. A successful purchase settles only the current tier. A sale changes stock and the till. Collection moves money from the till to the wallet.

The same tick handles live and offline growth, sales and milling. An application pause saves partial payments and disarms automatic spending. Resume applies elapsed time once. Background workers do not travel. The original 24 plot coordinates and product keys remain stable. A v1 snapshot restores into a fresh simulation, converts the checkout timer fraction, adds the northern plots and initializes the new accounts. Version 2 keeps the funded balance of each unfinished purchase. Validation precedes replacing the active state. Invalid slots are write-protected.

The counters have independent inventories, sale clocks, receipt queues and tills. The north counter accepts only garden produce. Pre-stand v2 saves initialize the stand as closed. Its four saved fields are an all-or-none group so a partially damaged checkout cannot silently lose a balance.

## Runtime

`road_book.gd` renders the map, site purchases, truck and train assignments, tools and stores. `valley.gd` mounts just one active field and releases its crew, pads, customers and buildings on travel. `valley_art.gd`, `valley_plants.gd`, `workshop.gd`, `valley_kit.gd` and `freight_art.gd` visualize the same property and clocks. Travelers share the camera, player, tractor and cargo renderer.

| Component under `game/scripts/` | Responsibility |
|---|---|
| `farm.gd` | Scene setup, input-relative movement, purchase intent and station transactions, saving and lifecycle |
| `controls.gd`, `badges.gd` | Safe-area HUD, menus, icon painting, stick and tap gestures, guide, settings |
| `stations.gd`, `footprint.gdshader` | In-world prices, labels, rounded pad shapes matching the hit test, charge strip, progress fills and purchase effects |
| `team.gd` | Cutter reservations, driver priorities, staggered arrivals and the shared pallet |
| `storefront.gd`, `garden_stand.gd` | Two counters, independent buyer lines and order bubbles, sellers, handoffs, tills, lock and retractable cover |
| `cargo.gd` | Stacks and arcs, with one instanced batch for each item shape |
| `performers.gd`, `music.gd` | Articulated cast, synthesized cues, haptics and the original score |
| `garden.gd`, `orchard.gd`, `vehicle.gd` | Geometry, crop stages, construction, irrigation, camera, shadows and tractor motion |

The simulation commits each transfer first. A flight hides the in-transit quantity at its destination until landing. If the item changes hands midair, the next flight can pick up from its current position. Reducing motion, clearing visuals or exhausting the 16-flight pool cannot grant goods or erase committed stock. Cash and goods use separate accounts with a shared transform. The bill stack height supports the first layer of produce. Upper layers lean with a damped response to movement.

## Native and verification

The iOS export excludes `game/tests/`. `tools/ios_scene.py` includes the project’s UIKit scene adapter in generated Xcode builds. Local signing uses the existing app identifier. The app, certificates and device details stay out of source control. See [iOS preparation](docs/IOS_RELEASE.md) and [isolated test commands](docs/QA_HANDOFF.md).
