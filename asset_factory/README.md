# FarmForge original procedural asset batch

Original assets generated from parameterized Blender Python geometry. CC0-1.0 dedication applies to all generated geometry, palettes, previews, and generator source in this branch. No downloaded asset content or textures.

## Generate

Run Blender 4.5 LTS with `--background --python asset_factory/generate_assets.py`, then `python asset_factory/validate_assets.py`. Seed: 8341. The generator is deterministic and overwrites its own asset outputs only. Portable Blender and Godot installations are external prerequisites and are not committed.

## Integrate

Copy `game/assets`, `ASSET_MANIFEST.json`, and the accompanying contract. Import GLB scenes in Godot 4. Each GLB is independently usable, with one meter per unit, Y up, ground center pivot, forward -Z. Resource pickups are separate scenes. Use manifest identifiers as stable integration keys. Shaderless material colors work with Godot Compatibility rendering.

## Scope and remaining work

First batch: 48 static assets. Characters, character animation, animals, machinery animation, regional kits and expanded catalog remain incomplete. No animation clips are claimed. This is a first integration batch, not the entire asset catalog. Procedural geometry functions are reusable by category; variants beyond this batch remain future work.

Previews use a consistent elevated orthographic view and warm palette. Machine-readable checks are in `asset_factory/reports/validation.json`. Runtime import checks and dimensions are in `asset_factory/reports/godot_validation.json` after the Godot validation command.

## Cider Hollow revision

The root contract governs this Mac batch. Run Blender 5.2.2 with
`--factory-startup -b -t 2 --python-exit-code 1 --python asset_factory/source/cider.py`,
then `python3 asset_factory/validate_assets.py` from the project root.
Use these after any complete v1 regeneration. The original Python, geometry,
atlas and renders are dedicated to the public domain under CC0-1.0.
See [paired renders](reports/cider-compare.png).

Six v2 IDs now use a single static mesh named for each asset and one Cider
material replacing the private component meshes. Stable paths, socket
transforms and interaction areas are unchanged. Deeper leaves extend mature
corn and wheat from 0.14 m to 0.383 and 0.4652 m respectively. Height and
width stay fixed. Use the same proximity checks. The market faces +Z and
the display trays are decorative. The embedded 128×128 opaque sRGB atlas
costs 87,380 bytes as RGBA8 with mipmaps or 524,280 bytes if all six copies
are resident separately. This is an estimate, not measured device memory.

Local Godot 4.5.2 checks use `--headless --path game --import` then
`--headless --path game --script res://tests/asset_test.gd`. See
reports/cider-godot.json for bounds. Device review remains separate.

## Homestead revision

Run the same Blender command with `asset_factory/source/homestead.py`
after cider.py and repeat validation. This CC0-1.0 generator uses the
Cider geometry library and identical atlas. Across ten models, separate
copies would cost at most 873,800 bytes of decoded RGBA8 mip chains.
[Four building comparisons](reports/homestead-compare.png) show the
new slate ribs, timber work, planter boxes and mill vanes. The mill's
`rotor` mesh turns on its own Z axis. Building dimensions and all socket
transforms remain unchanged. See reports/homestead-godot.json for
the combined import check.
