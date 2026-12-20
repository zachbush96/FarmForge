# First playable QA handoff
Requires Godot 4.5.2. Open game/project.godot and press F5, or run `godot --path game` from the project root.

Controls: WASD/arrows or controller left stick; drag lower-left for floating touch joystick; E or Ride button near purchased tractor; approach ripe crops, market, cash and mill to interact. F10 opens a separate developer panel. Save slots 1–3 cycle with the slot button; each autosaves every ten simulated seconds. Do not use a personal slot for destructive QA. Runtime test uses temporary slot 99 and restores the original state.

Run `godot --headless --path game --script res://tests/simulation_test.gd` for conservation tests. Run `godot --path game -- --playtest` for a graphical scenario through actual runtime harvest and interaction methods. This scenario teleports between stations and grants development cash; it does not establish movement-control quality or normal progression balance.

Independent pass requested: fresh harvest under 15s and sale under 45s; fill inventory and ensure crop remains; double cash collection; worker two harvest/delivery cycles and full market recovery; player/worker contention; mill input starvation and full output; save/restart mid-growth and production; slot isolation; keyboard/touch/controller release; narrow landscape HUD. Record pass/fail/not tested.

Known limitations: second region currently shares the same farm layout and economy; it is an unlockable playable theme preview, not a separate persistent region simulation. Stored stock/growth/mill process offline without a time cap; workers pause. No verified touch hardware or controller. Save schema validates quantities/crop identity before restore; backup recovery is incomplete. UI is designed at 1280×720 and safe-area handling remains incomplete. Check KNOWN_ISSUES.md for release status.

Regression handoff: run `godot --headless --path game --script res://tests/qa_regressions.gd` to reproduce the independent save-validation and long-tick findings against main. The scenario does not read or modify local save slots.
