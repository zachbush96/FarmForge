# Architecture
Simulation is the authoritative RefCounted state; rendering and HUD consume it. Inventory transfer checks source quantity and destination capacity before mutation. Stable JSON identifiers define crops and recipes. Harvest, sale, purchase and production use the same state in tests and runtime. Save schema is versioned.

Scene ownership: farm.gd owns presentation/input; simulation.gd owns inventory/economy/growth/production; content.json owns content. Future split: scheduler and reservations, region simulation, migration service, asset registry, accessibility/settings. Avoid parallel writes to these core files.
