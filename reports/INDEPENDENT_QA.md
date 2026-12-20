# Independent QA checkpoint
Frozen first playable: 50543fbc6516cefcc6fa8166d97223fac6e7e5c5.
Independent reviewer reran Godot 4.5.2 simulation tests: 18 passed, 0 failed. Reviewed gameplay code without editing files or operating UI.

Findings addressed in integration: partial mill pickup now accepts available backpack space; large backpacks aggregate representative stack height; pause/focus loss clears touch state; save restoration validates bounded nonnegative quantities, inventory shape/capacity, crop identity/positions/growth and required state before mutation. Added regression checks. Independent graphical/touch QA remains pending.

Windows separately verified normal graphical launch and the runtime scenario at the frozen first-playable commit; no actual keyboard/controller/touch input claim.

A second independent baseline review verified actual desktop keyboard harvest/sale/cash and persisted-state restoration. Its negative-save and long-tick defects are closed by integrated simulation; focused evidence is in reports/QA_REGRESSIONS.md.
