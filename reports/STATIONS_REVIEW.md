# Station interaction regression review

The focused station regression harness runs checked simulation and actual farm runtime APIs in an isolated copied project named `ForgeStations-*`. It refuses the ordinary application save directory before instantiating the scene. Runtime fixture funds and stock are explicit test data; these checks do not establish normal gameplay progression or physical iOS behavior.

## Scope

- Exact inside/outside approaches from four directions for transfers and purchase pads.
- One-unit market/mill transfers, separate mill input/output, full bag/market/mill boundaries, wrong cargo, cash separation and repeated collection, player/worker conservation, bounded long-frame catchup.
- Atomic purchase refusals with readable reasons, 0.79-second cancellation, 0.8-second completion, repeatable upgrade reentry, owned singleton retirement, failed-entry latch, explicit action and long-frame handling.
- Menu, focus/pause, travel, save/reload and slot cancellation; committed transfers survive save/reload once.
- View contract uses the checked centers/radii, readable state text and nonoverlapping footprints. The market approach is tested at its final unobstructed center.
- Spending the last $25 retains the committed purchase confirmation instead of immediately showing the next upgrade shortfall; driving permits station transfers while blocking incidental purchases.

## Results

Tested production source: `56c59cb` (the runtime, controls, simulation and station presentation files matched exactly). Godot 4.5.2 official, headless, fresh isolated project. Results:

| Suite | Result |
|---|---|
| Station runtime + checked simulation | 173 passed, 0 failed |
| Existing simulation | 30 passed, 0 failed |
| Existing economy | 39 passed, 0 failed |
| Existing QA regressions | 17 passed, 0 failed |
| Asset runtime import | 48 / 48 |

The station suite includes injected viewport key dispatch for E, repeated key echoes and focused Enter activation of the Farm purchase button. It creates real isolated saves, reloads the committed transfer and confirms no partial purchase debit. It refuses both the ordinary application save directory and previously used isolated test slots. No personal slots were opened or reset.

Normal graphical play, simulated touch, performance measurements, screenshots, unsigned native build and exact published SHA remain integration-lead gates; these deterministic fixture tests do not replace them. No physical iOS session is claimed.

## Reproduction

From the repository root, with Godot 4.5.2 on PATH, run a fresh copied project (imports and test files remain in the temporary directory):

```sh
python3 - <<'PY'
import pathlib, shutil, subprocess, tempfile
base = pathlib.Path(tempfile.mkdtemp(prefix="ForgeStations-"))
shutil.copytree("game", base / "game")
project = base / "game/project.godot"
project.write_text(project.read_text().replace('config/name="FarmForge"',
                  'config/name="' + base.name + '"'))
subprocess.run(["godot", "--headless", "--path", str(base / "game"),
                "--editor", "--import", "--quit"], check=True)
subprocess.run(["godot", "--headless", "--path", str(base / "game"),
                "--script", "res://tests/stations_test.gd"], check=True)
PY
```

Test fixture money and inventories are deliberate boundary inputs. They are never used as evidence for the normal harvest-to-purchase progression. Runtime transfers commit before their visual flights; the save check occurs immediately after a transfer without waiting for its animation.

## Final integration checks

Gameplay source: `ab9f9b314694148e3e05fd357fb247bed5eaa745`. The lead moved the hire footprint to the clear market apron and adjusted local label spacing after actual viewport inspection. The final source retains the same simulation schema, prices, Cider Hollow models, camera and original synthesized Foley. No reference art, images, footage or audio entered the project.

- Repeated checked suites on the final runtime: station 173, simulation 30, economy 39, QA 17 and assets 48/48 passed.
- Normal OpenGL graphical play at 1280×720: fresh isolated save, twelve corn → market → $36, rejected Hire $45 keeps Farm open with “Need $9 more”, pack $25 → capacity 20/money $11, earned Hire $45 and Tractor $90 purchases, wheat deposit, processing without input pickup, separate flour pickup, delivery/sale/collection, tractor enter/harvest/exit, save and graphical reload. No developer funds, speedup, actor teleports, personal saves or resets.
- The unwrapped configured project entry point also launched graphically; then `stations_play.gd` instantiated that same main scene and dispatched normal keyboard/pointer events. Native CUA app binding timed out twice, so this is instrumented graphical verification with actual viewport inspection, not a claimed manual CUA session.
- Narrow 844×390 graphical route with injected ScreenTouch/ScreenDrag: floating left and fixed right sticks, diagonal movement, second finger, deadzone, touch cancel/up, tap arrival at market/till/purchase spot, UI movement cancellation, insufficient funds, focus loss/resume, reduced motion, effects off and haptics off. Tap checks wait for normal braking to finish before measuring arrival.
- Exact-source graphical route and reload returned zero failures; simulated touch returned zero failures. The normal route measured 9,974 rendered frames: median 16.929ms, p95 20.327ms with the existing 60fps cap on Mac OpenGL. This is a desktop route measurement, not an iOS benchmark.
- Final unsigned generic iOS export/build passed with Godot 4.5.2 and code signing disabled. Existing local team selection was used without committing or changing signing configuration. No connected CoreDevice tunnel was present at the availability check. Physical iOS input, performance, haptics and signed phone installation remain pending because no physical-device session was available. Desktop simulation and an unsigned generic iOS build do not establish those gates. No subjective audio-listening claim is made; transaction hooks reuse the existing original rate-limited sound pool.

The normal graphical reproduction is retained in `game/tests/stations_play.gd`, simulated touch in `game/tests/stations_touch.gd`, and the fresh-copy launcher in `tools/stations.sh`. `play` also reopens the same save. The launcher never deletes or resets a slot. The production scripts, assets and config in the copy are identical; only the project name isolates user data.

| Real same-build capture | Evidence |
|---|---|
| [Pack purchase](../docs/media/stations-pack.png) | Earned money $11, capacity 20, local success and entry latch |
| [Flour pickup](../docs/media/stations-mill-pickup.png) | Pack 2, distinct output circle, original articulated farmer and mill |
| [Delivery](../docs/media/stations-delivery.png) | Empty pack and displayed stock after checked delivery |
| [Rejected hire](../docs/media/stations-failure.png) | Farm stays open and explains the exact shortfall |
| [Simulated touch](../docs/media/stations-touch.png) | Narrow landscape tap arrival with real game rendering |

Screenshots contain only the game viewport. They are not reference images or mockups. Earlier review captures elsewhere in the repository retain their original revision labels.
