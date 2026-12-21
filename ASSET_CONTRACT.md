# Asset contract v2 — detailed original mobile assets

TASK_BOARD.md is the canonical owner/status/handoff ledger. Mac owns new production on assets/mac-harvest. Windows assets/first-batch stays archived; Mac alone integrates reviewed immutable batches into main and maintains game/data/asset_registry.json. Independent QA reports against exact integrated SHAs. Existing base batch compatibility is preserved.

## Geometry, references and original source

- Binary glTF 2.0 (.glb), meters, Y up, forward -Z, centered grounded pivot, applied transforms. Retain stable manifest IDs and game/assets paths. Do not rename scene nodes/sockets or change bounds without explicit migration metadata and lead review.
- Publish matching generator/source files and GLBs in the same batch. All models, materials, texture pixels and preview content must be original; include texture generation/painting source and an explicit CC0-1.0 dedication/metadata. Do not use downloaded third-party art.
- Keep node/material names stable. Record dimensions, triangle count, material count, animation clips, sockets and collision recommendations. Preserve socket_driver/socket_cargo and applicable building input/output/interaction sockets.
- Initial triangle ceilings: crops 500, resources 300, environment 1000, buildings 8000, equipment 6000 per asset. Detail must remain readable at gameplay camera distance. Prefer shared palette/materials/atlases over independent high-resolution sheets. Existing base models pass under their recorded budgets; a budget exception requires a board handoff before integration.

## Material and texture budgets

The base batch uses solid colors and zero texture sheets; adding texture detail is Mac-owned work and is not complete until validated and published.

- Use original stylized detail (for example timber grain, soil variation, cloth seams, painted machinery panels) that supports the cozy low-poly silhouettes. Avoid baked text that becomes unreadable or implies new gameplay.
- Default atlas maximum: 1024×1024 for buildings/equipment/environment families, 512×512 for crop/resource families. Reuse atlases across IDs. Larger sheets require an explicit recorded exception; do not silently exceed the budget.
- Maximum two runtime texture sheets per asset and four materials for revised assets. Record each map role, dimensions, format, color space and alpha use. Pack scalar maps where practical; no gratuitous normal maps or transparency. Unchanged legacy base models retain their manifest counts.
- Total decoded GPU texture budget for the detailed handoff: 32 MiB including mipmaps, counting each unique shared sheet once. Report the calculation using conservative RGBA8 cost unless an actual tested format justifies another figure. This is a batch budget, not an unmeasured iPhone performance claim.
- Embed runtime images/material references in GLBs so import/export is self-contained. Include original editable/generated image sources under asset_factory/source and list them in metadata. No remote URLs, absolute filesystem paths or missing external image/buffer references. Record image/source hashes and GLB hash.
- Verify UVs, sampling, mipmaps, color-space import and mobile-compatible StandardMaterial3D behavior under Godot 4.5.2 Compatibility rendering. No network services, custom unsupported shaders or paid dependencies. Keep original fallback geometry and stable asset-registry paths working.

## Validation and handoff gates

Publish per-ID previews and a before/after contact sheet that visibly show detail/material/texture changes. A screenshot alone does not prove a GLB contains or exports those textures. Each manifest/sidecar must list ID/path/version/hash/license, source path/hash, dimensions/triangles/materials, texture maps/sizes/count/decoded-memory estimate, sockets and compatibility result.

Producer checks: valid GLB, exact hashes, original-source completeness, no external/absolute references, finite transforms, correct scale/pivot/bounds, expected sockets, polygon/material/texture budgets and previews; Godot 4.5.2 import/instantiation without errors. Mark local/unverified until checks pass and the batch is pushed. Hand off the immutable asset-branch SHA, evidence paths, changed IDs, compatibility results and blockers to Mac for the existing board.

Mac checks out that exact published SHA detached for review; accepts only validated intended asset/source/manifest files and preserves stable IDs/scene references/export compatibility. After import into main, rerun structural/content/import checks, graphical real-game launch/scenario and unsigned native iOS export/build. Record source SHA, integration SHA, previews/evidence and outstanding hardware/signing issues in TASK_BOARD.md. QA then tests the integrated SHA independently. No main integration from a local inaccessible or unvalidated art revision.

Small optimized GLBs and texture sources use ordinary Git. Reevaluate Git LFS only if measured binary growth warrants it; never commit caches, native build products, signing files, local saves, credentials or device-specific data.

## FF-025 · Optional valley kit

The owner authorized a new Windows producer batch on `assets/valley-kit` under the FF-025 claim. It is separate from the preserved first batch and the Mac revision. Only the new directory `game/assets/valley/` and its companion `asset_factory/valley/` belong to this producer. Store editable source and texture inputs under `asset_factory/valley/source/`, a self-contained manifest at `asset_factory/valley/manifest.json` and evidence in `asset_factory/valley/reports/`. For new IDs use an overview sheet plus individual previews. Preserve all geometry, license, texture, source and validation requirements above. The Mac lead alone changes the runtime registry, validates the published handoff and integrates reviewed art.
