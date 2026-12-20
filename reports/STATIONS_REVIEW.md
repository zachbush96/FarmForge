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
