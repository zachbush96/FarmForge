# Playtest results
Godot 4.5.2: headless import passed. Authoritative simulation suite: 18 checks passed, zero failed (harvest, capacity, transfer, sale, cash, purchases, growth, mill, output backpressure, versioned JSON roundtrip). Graphical runtime scenario passed harvest, deposit, customer sale, cash pickup, worker delivery, flour production, tractor entry, region theme travel and save. Sampled desktop FPS at scenario end: 61; this is not a sustained benchmark or phone measurement.

Evidence: reports/first-playable.png. Runtime test uses the real scene/process and transaction methods with teleports and development funds. Keyboard, real touch, controller, save/restart through UI and balanced progression are not independently verified yet. An independent QA pass is pending.
