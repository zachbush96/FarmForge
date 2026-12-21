# FarmForge architecture

## Simulation and persistence

`game/systems/simulation.gd` owns all inventory, crop growth, prices, purchase balances, upgrade levels, sale receipts and mill batches. Crop definitions and recipes live in `game/data/content.json`. Transfers check both ends before mutating quantities. A successful purchase settles only the current tier. A sale changes stock and the till. Collection moves money from the till to the wallet.

The same tick handles live and offline growth, sales and milling. An application pause saves partial payments and disarms automatic spending. Resume applies elapsed time once. Background workers do not travel. The original 24 plot coordinates and product keys remain stable. A v1 snapshot restores into a fresh simulation, converts the checkout timer fraction, adds the northern plots and initializes the new accounts. Version 2 keeps the funded balance of each unfinished purchase. Validation precedes replacing the active state. Invalid slots are write-protected.

The counters have independent inventories, sale clocks, receipt queues and tills. The north counter accepts only garden produce. Pre-stand v2 saves initialize the stand as closed. Its four saved fields are an all-or-none group so a partially damaged checkout cannot silently lose a balance.

## Runtime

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
