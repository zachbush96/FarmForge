# Interaction checks

One implementation pass following the independent review of e4ede1d346d3e126c82b52466a9ec197dab9cdbe. Gameplay and README capture source ce0d944bb0bfa1126ce123bb5691b8313c46fa5e. Godot 4.5.2 Compatibility on Apple M1. All routes use new isolated profiles. Only the restart step reads the corresponding run's own save.

## Reproduction

From the repository root on Mac with the editor executable set in FARMFORGE_GODOT, import the project first, then run each route separately.

```sh
"$FARMFORGE_GODOT" --headless --path game --import
REVIEW=yes BENCH=yes SIZE=1340x620 bash tools/route.sh
JOB=yes BENCH=yes bash tools/route.sh
GESTURES=yes SIZE=1136x640 bash tools/route.sh
```

- The REVIEW route clicks the settings controls and injects screen touches. The original lower-left tap at (586, 506) follows a corn pickup. A release within 14 logical pixels selects a destination. A larger movement on the stick side controls the joystick. Tests cover both hands, stall deposit, till and mill arrival, drag and release.
- The same route then uses scripted keyboard movement to approach the mill and stall on foot. A separate fixture within the route supplies the exact tractor and theme prices to check driving and purchasing without another economy grind. The building test checks the fade and arrival within 0.65 world units of the review coordinates. Screen inspection covers the remaining visibility judgment. This is visibility handling, not collision or pathfinding.
- The theme fixture checks the $120 debit and shared tractor ownership after switching and restarting. The purchase panel explains that the scenery changes and the farm remains shared. All prices are unchanged.
- The JOB route uses desktop movement events and clicks on the displayed controls. No grants, warps or accelerated time. The GESTURES fixture checks second-touch exclusion, focus interruption, fixed-stick preference persistence and protection of a deliberately malformed slot.
- Headless results were 30 simulation, 17 regression and 39 economy checks passed. Structural and Godot import checks passed for 48 of 48 assets each. The unsigned generic iOS Debug build succeeded with tools/native.sh. No signed installation, physical iPhone test, Simulator test or novice pacing study in this pass.

## Results

All 30 REVIEW checks passed, including both layouts, four footprint approaches, the $120 charge and theme persistence. GESTURES and its preference restart passed. Full corn showed the market prompt. The next full pack contained 12 corn and 8 wheat and offered milling or selling.

The fresh JOB run reached first sale at 10.09 s, pack upgrade by 19.18 s, hire by 42.61 s, driving at 72.31 s and flour at 80.96 s. The worker picked up flour at 88.12 s and delivered at 92.23 s. A second process restored $3, one flour, the tractor, worker and milling assignment. Median post-draw interval was 16.68 ms and p95 was 19.77 ms across 4,619 Mac samples without continuous recording.
