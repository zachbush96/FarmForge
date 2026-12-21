# Field to counter · build 4 verification

Tested on 2026-12-21 UTC with Godot 4.5.2. The shipped gameplay revision is [4cc2b7c](https://github.com/zachbush96/FarmForge/commit/4cc2b7cb533590936a284729c5128ffdf08c7d5a), game tree `dfe9c3308724f5871bd0e2c60d7af8c5125b8b18`. The later report and screenshot commits leave that game tree unchanged.

## On the iPhone

The original app was 0.2 build 3. The signed 0.3 build 4 development app used the same bundle identifier. The iOS export, generic device build, development signing and strict signature verification passed. The exported, unsigned and signed copies contained identical game packs. Reading the archive index found 279 entries, including the new gameplay scripts and zero entries under tests.

The local Apple device tools reported successful installation and launch over USB. A separate installed-app query returned 0.3 build 4. The original launch process was still running at the 40-second check. This was an in-place update. No uninstall, save removal or reset was used. The device lacked the optional screen-inspection agent. Physical gestures, vibration, screen rendering and sustained performance remain unverified. All screenshots here come from the Mac.

## A complete run from an empty wallet

The route used simulated stick drags and Team menu touches in a fresh, isolated project. It earned the purchases through actual sales. No warps, starting money or developer controls were used. Godot recorded the portrait game at 390×844 and 30 fixed frames per second. The times below measure gameplay on that route. They do not measure rendering speed.

| Elapsed | In-game result |
|---|---|
| 0:06–0:15 | Twelve corn filled the first pack. Buyers paid $36 into the till. |
| 0:18 | The full $36 went toward a $45 crew. The pad retained the $9 balance. |
| 0:36 | The second load covered the balance. Three workers arrived and started harvesting. |
| 0:38–0:55 | Stock pallet put all three hands on harvest duty. The player collected a load and returned the driver to automatic deliveries. |
| 1:00 | The main seller started serving four goods per second. |
| 1:13–1:31 | The pack, crew, irrigation and mill each gained a tier. |
| 2:02 | The $120 gate opened. The new rows grew in and the player harvested the first vegetables. |
| 2:12 | The garden shop retained $40 of $125. The player took the vegetables back past the main shop to collect more cash. |
| 2:25–2:30 | Paying the last $85 opened the canopy. Ten vegetables earned $90. Collecting it left the other till untouched. |
| 2:35 | Total collected was $679. Purchases cost $505 and the wallet held $174. A fresh process restored the same farm with the crew, both sellers, upgrades and produce intact. |

| One carry stack | Crew arrival | Second checkout |
|---|---|---|
| ![Bills under a pallet load](../docs/media/field-stack.png) | ![Three farmhands materializing over the boards](../docs/media/field-crew.png) | ![Selling vegetables under the new canopy](../docs/media/field-garden.png) |

## Keyboard and pointer route

The normal desktop scene launched before the separate input route. All 64 checks passed, including a denied purchase, earning the pack, crew and tractor, feeding the mill, picking up flour, driving, dismounting and relaunching. The desktop renderer recorded 5,758 samples at 1280×720. Median frame time was 16.69 ms and the 95th percentile was 23.60 ms. The phone was not benchmarked.

## Automated checks

| Suite | Passed |
|---|---:|
| Simulation | 30 |
| Economy | 39 |
| Progression and migration | 160 |
| Regression cases | 18 |
| Asset runtime | 48 |
| Cargo and animation | 59 |
| Stations, touch, payments and lifecycle | 283 |
| **Total** | **637** |

The 25,000-action conservation run included 1,182 reloads. It balanced 7,098 harvested units against 7,083 sold input equivalents and 15 remaining. Revenue was $41,448, comprising $37,229 collected, $4,188 in the main till and $31 in the garden till. The wallet retained $30,559 after $6,670 of purchases. The independent model validator passed all 48 source assets and the UIKit export-hook test passed.

[Independent QA](FIELD_QA.md) checked 1,024 v1 farms and 256 earlier v2 farms. The final retest left the Team page open while its pallet, worker activity and mill counts changed. [Reproduction steps](../docs/QA_HANDOFF.md) cover the isolated tests and recording. The [gameplay study](FIELD_NOTES.md) distinguishes observations from FarmForge design decisions.
