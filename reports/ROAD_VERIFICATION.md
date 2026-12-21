# Farm Road 0.4 · build 5

The tested game tree is `02b53cb01e51d95e2a60177460bd760bd0d35845` at `2105b43f29f75a4a328e0406701dd22b9c876ef4`. Subsequent publication changes cover reports, captures and documentation.

## Play and saves

- A clean archive passed 924 checks across simulation (30), economy (39), progression (160), Farm Road (277), regressions (18), models (56), cargo (61) and stations (283). The progression test exercised 25,000 actions with 1,182 reloads.
- A 390 × 844 Mac window ran the game with simulated screen touches for 372 seconds. A disposable 0.3 save started with $4,000, both sellers and a partial pack payment. The route finished the payment, visited two new properties and spent $18,802 in total, including earnings from play. It exercised staff, processing, expansions, freight and a town shop. A new process recovered the second property and carried berries. Both passes reported zero failures.
- The [independent review](ROAD_QA.md) covers save timing, settling pending work before repricing and small-screen layout. The final route targeted a ripe row for the carry check.

## Spending over time

These accelerated runs started with $4,000. Scripts chose purchases and orders. The active route also assisted with farm work. In the crew route all harvesting, stocking and processing came from staff. Times represent simulated play and do not predict the pace of an individual player.

| Run | New properties | Purchases | Orders | Units sold | Reloads | Longest purchase gap |
|---|---:|---:|---:|---:|---:|---:|
| Active, 4 h | 44 | 1,620 | 838 | 57,962 | 48 | 128 s |
| Crew, 4 h | 37 | 967 | 432 | 25,777 | 48 | 211 s |
| Active, 24 h | 242 | 8,941 | 5,297 | 368,401 | 288 | 265 s |

The 24-hour save used 136,374 bytes. The next gate still had five orders available to complete. See [QA instructions](../docs/QA_HANDOFF.md) to repeat these checks.

## iPhone package

Godot 4.5.2 and Xcode built the generic iPhone app from a detached checkout. The UIKit adapter unit test passed. The development signature passed strict verification. Exported, unsigned and signed game packs matched byte for byte. The pack held 339 entries, including 56 model imports and zero test entries. Device installation and launch are separate checks performed after publishing the matching game tree.
