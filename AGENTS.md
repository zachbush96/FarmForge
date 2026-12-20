# FarmForge development contract

TASK_BOARD.md on main is the canonical coordination board. Record task ownership, branch, claimed files, status, dependencies, acceptance gates and blockers there before edits. Mac integration lead alone maintains main and the board, integrating explicit producer/QA handoffs. Do not create another tracker. Work stays human-triggered and session-bounded.

- Mac owns gameplay/simulation/UI, project/export configuration, scene references/asset registry, root contracts and all main integration.
- Windows owns asset_factory generator/source/model/preview/validation work, generated game/assets art/materials/textures/sidecars and ASSET_MANIFEST.json on assets/first-batch. Mac may import exact reviewed published payloads but must not author substitute art over the producer's local revision.
- Independent QA uses a separate branch/worktree and isolated test saves; it owns reproductions/reports, reports findings and never directly integrates into main.

No overlapping file edits without an explicit ownership handoff; no force pushes or overwriting another owner's work. Use dedicated detached review worktrees for exact published asset SHAs. Require matching original source/GLBs/textures, stable IDs/paths, license and budget metadata, previews and producer validation before consumer integration. Require content/import checks, actual graphical gameplay and unsigned native iOS export/build after any art integration. Record source and integration SHAs plus evidence in the existing board. Local/unverified art is not a published or integrated feature.

Review the exact staged diff before each public push. Never commit signing material, local saves, device configuration/paths, credentials, identifiers tied to a person/device, private history or unrelated files. Original project content only. Keep generated native/signing products outside tracked files. Record partial features and hardware blockers honestly. See ASSET_CONTRACT.md for art/texture gates and TASK_BOARD.md for current ownership/status.
