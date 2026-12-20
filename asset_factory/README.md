# FarmForge original procedural asset batch

Original assets generated from parameterized Blender Python geometry. CC0-1.0 dedication applies to all generated geometry, palettes, previews, and generator source in this branch. No downloaded asset content or textures.

## Generate

Run Blender 4.5 LTS with `--background --python asset_factory/generate_assets.py`, then `python asset_factory/validate_assets.py`. Seed: 8341. The generator is deterministic and overwrites its own asset outputs only. Portable Blender and Godot installations are external prerequisites and are not committed.

## Integrate

Copy `game/assets`, `ASSET_MANIFEST.json`, and the accompanying contract. Import GLB scenes in Godot 4. Each GLB is independently usable, with one meter per unit, Y up, ground center pivot, forward -Z. Resource pickups are separate scenes. Use manifest identifiers as stable integration keys. Shaderless material colors work with Godot Compatibility rendering.

## Scope and remaining work

First batch: 48 static assets. Characters, character animation, animals, machinery animation, regional kits and expanded catalog remain incomplete. No animation clips are claimed. This is a first integration batch, not the entire asset catalog. Procedural geometry functions are reusable by category; variants beyond this batch remain future work.

Previews use a consistent elevated orthographic view and warm palette. Machine-readable checks are in `asset_factory/reports/validation.json`. Runtime import checks and dimensions are in `asset_factory/reports/godot_validation.json` after the Godot validation command.
