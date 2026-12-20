# FarmForge canonical task board

This existing board on main is the single coordination authority. Asset-factory notes and QA reports provide evidence; they do not assign integration work or replace this board. Work is human-triggered and session-bounded. No scheduled polling or background agent persistence.

## Ownership and file claims

| Owner | Branch / workspace | Exclusive scope | Current claim and handoff |
|---|---|---|---|
| Mac integration lead | main | Main integration, gameplay/simulation/UI, game/project.godot, export settings, game/data/asset_registry.json, root coordination/design docs | FF-008: board/contract changes only, completed in this revision. Consumes validated published Windows batches; does not create replacement art. |
| Windows asset producer | assets/first-batch | asset_factory generators/source/models/previews/validation; generated game/assets models/materials/textures and sidecars; ASSET_MANIFEST.json | Detailed original geometry/material/texture revision remains local and unverified while producer is offline. Resume only that task; validate and push an immutable batch SHA before handoff. No main/gameplay/export edits. |
| Independent QA | feat/qa-mac-bounded, separate worktree | QA tests and reports; isolated test saves | Reports and reproductions only; no edits to lead gameplay files and no direct main integration. Retest exact integrated SHA when handed off. |

Record a task/file claim here before changing shared interfaces. Each owner edits only its claimed files on its branch; no overlapping core-file edits. Request a transfer of ownership before expanding scope. Mac updates this canonical board from producer/QA handoffs and alone integrates into main. The only exception to producer file ownership is Mac importing the exact reviewed published asset payload into main; Mac must not independently author over Windows art/source. No force pushes, rebases over another owner's work, duplicate trackers or unreviewed root-file imports.

## Tasks

| ID | Priority | Owner / branch | Dependency | Acceptance / handoff gate | Status |
|---|---|---|---|---|---|
| FF-001 | P0 | Mac / main | none | Design, architecture and contracts | Complete |
| FF-002 | P0 | Mac / main | FF-001 | Physical harvest/sell/buy/save loop | Implemented; runtime pass |
| FF-003 | P1 | Mac / main | FF-002 | Worker, mill, tractor and independent playable regions | Partial: worker/mill/tractor work; region is theme preview |
| FF-004 | P1 | QA / feat/qa-mac-bounded | Exact lead SHA | Independent normal gameplay and regression report; lead owns fixes | Baseline keyboard/save pass; 17 focused and 30 simulation checks pass on integrated rules; hardware inputs pending |
| FF-005 | P1 | Windows / assets/first-batch | Asset contract | Original base models, previews, manifest and validated published SHA | 48 base models validated, pushed and integrated; see batch row |
| FF-006 | P1 | Mac / main | FF-003, accepted assets | Graphical launch, unsigned native export/build; signed phone launch when available | Unsigned device build passes; signed phone launch unverified; Simulator arm64 blocked by template |
| FF-007 | P2 | Mac / main | FF-003 | Unlimited offline worker/region/logistics production | Partial: uncapped analytical stored stock, crop growth and mill; workers pause |
| FF-008 | P0 | Mac / main | Owner request | Publish canonical ownership, claims and asset handoff gates; check remote once | Complete: board/AGENTS/root asset contract only; no substitute art edits |
| FF-009 | P1 | Windows / assets/first-batch | FF-005; producer reconnect | Add original visible detail/materials/textures with source and texture budgets; validate and push exact SHA | Local/unverified; offline producer; not published or integrated |
| FF-010 | P1 | Mac / main | FF-009 validated published handoff | Review exact batch, integrate matching source/GLBs/textures; graphical + unsigned iOS revalidation; record integration SHA | Waiting for published validated detailed batch; no polling |

## Asset handoff ledger

Status terms are explicit: **local/unverified** means no published claim; **validated and pushed** means immutable remote SHA plus complete evidence; **integrated** means main commit plus successful consumer checks. A preview or local file alone is not a published asset batch.

| Batch / producer branch | Exact published SHA | Status | Asset IDs, paths and license | Previews / budgets | Compatibility / validation | Consumer / integration SHA | Open blocker |
|---|---|---|---|---|---|---|---|
| Original base batch / assets/first-batch | fbdea8eb15b256ca17e994f65b8b111d1c96c502 | Validated and pushed; integrated | 48 stable IDs in ASSET_MANIFEST.json; game/assets/{crops,resources,environment,buildings,equipment}; original generated content CC0-1.0 | Per-ID PNGs and asset_factory/reports/contact_sheet.png; 0 texture sheets; geometry budgets in ASSET_CONTRACT.md | Godot 4.5.2: 48/48 structural/hash and runtime import checks; asset-integrated graphical scenario and unsigned native device export/build pass | Mac gameplay/iOS; c2d1a3a6ff2422437eddda3676f0d5cbd6467a8b; provenance reports/ASSET_INTEGRATION.md | Signed phone test remains unavailable; this base batch is not the detailed revision |
| Detailed geometry/material/texture revision / assets/first-batch | None published; latest remote remains base SHA above | Local/unverified; not pushed, validated or integrated | Producer must retain stable IDs/paths or supply explicit mapping; original source/GLBs/texture sources + CC0 metadata required | Producer must publish before/after contact sheet and per-ID previews, texture sizes/maps/material counts/memory against root contract | Pending structural/hash/texture checks and Godot 4.5.2 import; consumer graphical and unsigned iOS checks pending | Windows → Mac integration lead → independent QA; integration SHA pending | Windows offline; local revision inaccessible/unverified; no newer remote payload to inspect |

## Published-batch acceptance sequence

1. Windows claims the art revision on its branch and produces matching generator/source, GLBs, embedded runtime textures, texture source images, sidecars, manifest, previews and validation report. Record stable IDs, paths, original-content license, polygon/material/texture budgets, Godot compatibility and open blockers. Push assets/first-batch normally and hand off its exact immutable SHA.
2. Mac fetches that SHA and checks it out detached in a dedicated review worktree, preserving its working checkout. Inspect the exact diff and original-content/license evidence; verify manifest hashes, source/export agreement, GLB references, texture dimensions/map roles/memory, scale/orientation/pivots/sockets and Godot 4.5.2 import. A pushed but unvalidated revision remains unaccepted.
3. Only after producer and consumer validation pass, Mac imports the intended matching source/GLBs/textures/manifest/previews from that SHA into main. Preserve stable scene references/IDs, fallback geometry and native-export compatibility. Do not import stale gameplay/root coordination files from the art branch.
4. Mac runs content/asset checks, graphical gameplay through the real entry point and unsigned native iOS export/build again. Capture sanitized evidence. Review the exact staged public diff, then commit/push main and update this ledger with source SHA, integration SHA and test outcomes. A failed gate keeps the last known-good integrated assets.
5. Independent QA tests the exact integrated SHA in its separate worktree, reports findings and hands them to Mac. QA does not merge its own changes into main. Reconnect, signing and hardware blockers stay explicit; no unsupported machine changes.

## Claim record

FF-008 was claimed before edits by Mac on main for TASK_BOARD.md, AGENTS.md and root ASSET_CONTRACT.md only. Published branch was checked once and still matched the integrated base SHA. Claim closed with this documentation revision; Windows art/source and QA worktree remained untouched. FF-009 remains Windows-owned and FF-010 cannot start until its validated published handoff arrives.
