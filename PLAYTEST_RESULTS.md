> Historical first-playable results. See [Field to counter](reports/FIELD_VERIFICATION.md) for the current build and [QA instructions](docs/QA_HANDOFF.md) for reproduction.

# Playtest results
Godot 4.5.2: headless import passed. Authoritative simulation suite: 30 checks passed, zero failed. Tests cover transactions, harvest/growth, capacity/output backpressure, purchases, schema/negative save rejection, JSON roundtrip and finite-stock offline intervals of 1 hour, 1 day, 7 days, 30 days and 1 year. Offline workers are paused, so these are not full offline-farm acceptance tests.

48/48 original GLBs pass structural/hash validation and Mac Godot 4.5.2 import/instantiation, ground/pivot/dimension checks. Graphical asset-integrated runtime scenario passed harvest, market deposit/customer sale, cash collection, worker harvest/delivery, flour production, tractor entry, theme travel and save. Sampled desktop FPS: 60; not a sustained benchmark or phone measurement.

Evidence: reports/asset-integrated.png. Scenario uses real runtime actions with teleports and development funds. Actual keyboard/touch/controller, save/restart through UI and balanced progression await independent playtesting. See docs/QA_HANDOFF.md and reports/INDEPENDENT_QA.md.

Native: iOS project export and unsigned generic device build succeeded; arm64 Simulator link failed against x86_64-only Godot template; no signed install or phone launch verified.

Focused independent-finding regressions: 17 passed, 0 failed on integrated simulation; exact one-year 40-wheat case produces 20 flour in sampled 0.027 ms, with partition equivalence and legacy-clock/save compatibility. See reports/QA_REGRESSIONS.md.
