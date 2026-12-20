# Greenfield playtest

Frozen criteria before changes. Subjective scores use these columns in order. Zero means absent or unobserved, half means recognizable but inconsistent, full requires the complete behavior below.

| Art 20 | World 15 | Feel 15 | UI 15 | Play 15 | Reliability 10 | Phone 5 | Saves 5 |
|---|---|---|---|---|---|---|---|
| Distinct faces, crops, cargo and architecture readable in motion | Framed terrain, depth and unobstructed routes | Synchronized gait, turns, harvest, delivery and sound | Legible landscape actions, safe gestures and settings | Self-explanatory, well paced through automation and flour | Repeated runs without stalls, clipping or lost goods | Stable measured 60 on iPhone | Isolated restart, conservation, long absence and recovery |

## Baseline

c98427eb003758e945ea67613d57e778fa434932, Apple M1 macOS, official Godot 4.5.2 6ce3de25a, OpenGL 4.1 Metal Compatibility, 1280×720. Overlay the route harness only. Fresh project name per run. Seed 187. Graphical scripted physical-key events plus calls to the same purchase and ride handlers, no funding, warp or simulation acceleration. Times are observations at check points, upper bounds unless event sampled. Capturing frames costs time. Restart alone reopens the just-created test save.

Priority by visible impact

1. The permanent button wall and large translucent header obscure the field and barn. White instructions disappear on the roofs. The square joystick competes with the world.
2. The floating rectangle, blank cyan void and very bright roofs dominate tiny sparse paired stalks. Crop rows look empty before the first cut.
3. Identical faceless customers oscillate around the cash point. The full yellow tower obscures the farmer. No articulated stride or sound.
4. Market and mill read as solid obstacles yet accept the player through their walls. White world instructions are tiny. Sales and crafting lack direction.
5. Check restart, export and hardware separately. Region is a recolor. Workers pause offline.

## Retained checkpoints

The [independent visual review](CRITIC.md) gives the category breakdown, frame references and tradeoffs. Each row follows a fresh run. Intermediate short routes cover the first harvest, full load, sale, collection and restart. They carry forward untested late-loop categories. Scores are subjective. The initial target was 85.

| Integrated source | Score | Observed change |
|---|---:|---|
| c98427e | 33 | Functional route with a floating board and button wall |
| 53d7750 | 37 | Typed cargo, queue and counter respond to sales |
| 54a8de1 | 44 | Orchard, closer camera and dense batched fields |
| f1743b7 | 51 | Landscape HUD and settings replace permanent controls |
| a57e169 | 61 | Expressive characters, moving tools, transaction audio and gestures |
| ab8d6bb | 67 | Mac-grown corn, wheat, market and cargo share an original atlas |
| cc921a3 | 70 | Visible side loading, harvest flecks, save guards, less worker contention |
| 6e1954e | 78 | Distinct timber buildings, turning mill, animated tractor and visible driver |
| 6ba54e6 | 81 | Farmhand assignments, autonomous flour delivery, differentiated customers and contextual labels |

| Baseline | Dispatch |
|---|---|
| ![Before](../docs/media/cider-before.png) | ![After](../docs/media/cider-start.png) |
| ![Loaded pack](../docs/media/cider-load1.png) | ![Customer queue](../docs/media/cider-market0.png) |
| ![Hired farmhand](../docs/media/cider-worker.png) | ![Tractor](../docs/media/cider-ride.png) |
| ![Mill](../docs/media/cider-mill.png) | ![Production](../docs/media/cider-production.png) |
| ![Assignments](../docs/media/cider-jobs.png) | ![Farmhand delivery](../docs/media/cider-delivery.png) |
| ![Wide touch](../docs/media/cider-touch.png) | ![Settings](../docs/media/cider-fixed.png) |

Before is the original game tree c98427eb003758e945ea67613d57e778fa434932 plus the external test driver. The ownership-only commit e09a7ad changed no game code. Every improved image here and the [video](../docs/media/cider.mp4) uses game source 6ba54e680de56b86e7392e594977f23d5a3e8bf8. The desktop recording uses game viewport frames at their measured intervals, H.264 960×540 at 20 fps, AAC from the game bus, 80.35 seconds. Inspected six positions from the first harvest through milling and decoded the entire video. No funds, speed-up or teleport. The job assignment test continues beyond the clip. Compare the original [market and crops](../asset_factory/reports/cider-compare.png) and [architecture](../asset_factory/reports/homestead-compare.png) renders.

## Progression

Seconds from route startup, including load and scene setup. Baseline observations are upper bounds. Dispatch uses per-frame events and post-click purchase observations. Initial tests called the UI purchase and ride handlers. Harvest and Dispatch use scripted clicks on visible buttons. Movement uses injected physical-key events in all routes. Testers did not operate hardware keys, a physical controller or a phone.

| Event | Baseline | Dispatch |
|---|---:|---:|
| Opening view after settling | 1.58 | 1.41 |
| Corn | 2.21 | 1.81 |
| First full pack | 7.97 | 7.64 |
| Market deposit | 10.41 | 10.17 |
| First sale | 10.41 | 10.33 |
| Money collected | 11.20 | 10.90 |
| Pack upgrade | 18.69 | 19.47 |
| Hire | 41.70 | 42.81 |
| Worker harvest | by 52.92 | 43.46 |
| Tractor purchased | 67.99 | 68.92 |
| Driving | 72.46 | 72.39 |
| Mill supplied | 74.62 | 75.84 |
| Flour | 80.24 | 81.05 |

The optimized route beats the early deadlines and unlocks automation far earlier than the 3–5 and 15–25 minute hypotheses. It also waits at the till for several seconds. Prices stayed unchanged. Test discovery with first-time players before increasing costs. The new job choice lets a player reserve wheat for manual use or automate flour deliveries. After moving away from the mill the farmhand took flour at 88.63 and delivered at 92.74. Restart retained the assignment, one player flour and $3. Stored sales brought the till from $71 to $98.

## Verification and open gates

- Godot 4.5.2 on macOS 27.0.1. Thirty simulation, 17 focused regression and 39 economy checks passed. An isolated one-year tick with 40 wheat ran in 0.027 ms and produced 20 flour. Stored stock, demand, growth and mill processing are uncapped. Offline workers remain paused.
- 48/48 structural and 48/48 Godot import checks passed. Detached review preceded integration of each Mac batch. The original development scenario through the real entry point also passed with grants and teleports, separate from the route.
- 1340×620 and 1136×640 desktop gesture scenarios passed joystick motion, second-touch exclusion, release, focus interruption, fixed stick preference across restart and protection of deliberately invalid slot 2. They do not measure device cutouts, controller hardware or vibration.
- Dispatch viewport capture measured 4,620 post-draw intervals, median 17.05 ms and p95 19.67 ms. Opening draw calls went from 650 to 285, with 418 at the tractor sample. Godot static allocation was 40.6 MB at opening and 75.7 MB at production with audio recording. These are samples, not GPU or process peak memory.
- Rejected rippled paths made from overlapping lit ovals. Flat-topped path patches remove repeated bright seams. The original centered market and mill hid the farmer and tractor. Side approaches restored visibility. A 32° close view reduced field awareness and a 51° wide view shrank the cast. Retained the intermediate orthographic angle at size 14.2. An orphaned status label in the HUD test leaked resources on exit. Later clean shutdowns confirmed the fix.
- Xcode 27.2 unsigned generic Debug build passed with an arm64 device target. The generated app declares landscape left. The paired phone was unavailable. No signed install, device launch, touch validation or sustained phone performance measurement. Zero of five phone points. See [installation](../docs/IOS_RELEASE.md).
- Development checkpoint only. The next priorities are a trusted phone run, novice pacing tests, building collision and occlusion, till caption placement near the worker and independent regional state. See [limitations](../KNOWN_ISSUES.md).

A second fresh full route with BENCH=yes omitted continuous frame and audio capture. It retained milestone screenshots. Across 4,614 post-draw intervals the median was 16.694 ms and p95 was 19.357 ms. Production used 41.0 MB of Godot static allocations. The restart again showed $3 and one flour. This Mac result does not establish sustained 60 fps on a phone.
