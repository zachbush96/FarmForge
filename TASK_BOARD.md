# FarmForge canonical task board

This existing board on main is the single coordination authority. Asset-factory notes and QA reports provide evidence; they do not assign integration work or replace this board. Work is human-triggered and session-bounded. No scheduled polling or background agent persistence.

## Ownership and file claims

| Owner | Branch / workspace | Exclusive scope | Current claim and handoff |
|---|---|---|---|
| Lead | main + hill/test | farm.gd, project, registry, docs, tools, game/tests/route.gd, integration | FF-011 fresh graphical baseline then reviewed cycles |
| Windows archived | assets/first-batch | Existing branch and unpublished local revision preserved | Inaccessible, no dependency |
| A Mac | assets/mac-harvest ../art | asset_factory, game/assets, ASSET_MANIFEST.json | FF-012 after baseline, contract and detached import gates below |
| B Mac | hill/world ../world | game/scripts/orchard.gd | FF-013 after baseline, terrain, sun, camera and crops, graphical check |
| C Mac | hill/feel ../feel | game/scripts/performers.gd | FF-014 after baseline, animated actors, transaction effects and sound, graphical check |
| D Mac | hill/interface ../interface | game/scripts/controls.gd | FF-015 after baseline, HUD and settings, landscape check |
| E Mac | hill/economy ../economy | game/systems, game/tests/economy.gd | FF-016 after baseline, conservation tests |
| F QA | hill/critic ../critic | reports/CRITIC.md | FF-017 fresh isolated reviews per handoff, no main edits |
| G Mac | hill/native ../native | reports/NATIVE.md, tools/native.sh | FF-018 integrated native build and hardware status |

Lead schedules up to three specialists concurrently. Separate worktrees, no overlapping edits. Unstarted claims are reserved. No force pushes. FF-009 archived, FF-010 consumes Mac handoff instead.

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
| FF-010 | P1 | Mac / main | FF-009 validated published handoff | Review exact batch, integrate matching source/GLBs/textures; graphical + unsigned iOS revalidation; record integration SHA | Superseded by FF-012 |

## Asset handoff ledger

Status terms are explicit: **local/unverified** means no published claim; **validated and pushed** means immutable remote SHA plus complete evidence; **integrated** means main commit plus successful consumer checks. A preview or local file alone is not a published asset batch.

| Batch / producer branch | Exact published SHA | Status | Asset IDs, paths and license | Previews / budgets | Compatibility / validation | Consumer / integration SHA | Open blocker |
|---|---|---|---|---|---|---|---|
| Original base batch / assets/first-batch | fbdea8eb15b256ca17e994f65b8b111d1c96c502 | Validated and pushed; integrated | 48 stable IDs in ASSET_MANIFEST.json; game/assets/{crops,resources,environment,buildings,equipment}; original generated content CC0-1.0 | Per-ID PNGs and asset_factory/reports/contact_sheet.png; 0 texture sheets; geometry budgets in ASSET_CONTRACT.md | Godot 4.5.2: 48/48 structural/hash and runtime import checks; asset-integrated graphical scenario and unsigned native device export/build pass | Mac gameplay/iOS; c2d1a3a6ff2422437eddda3676f0d5cbd6467a8b; provenance reports/ASSET_INTEGRATION.md | Signed phone test remains unavailable; this base batch is not the detailed revision |
| Detailed geometry/material/texture revision / assets/first-batch | None published; latest remote remains base SHA above | Local/unverified; not pushed, validated or integrated | Producer must retain stable IDs/paths or supply explicit mapping; original source/GLBs/texture sources + CC0 metadata required | Producer must publish before/after contact sheet and per-ID previews, texture sizes/maps/material counts/memory against root contract | Pending structural/hash/texture checks and Godot 4.5.2 import; consumer graphical and unsigned iOS checks pending | Windows → Mac integration lead → independent QA; integration SHA pending | Windows offline; local revision inaccessible/unverified; no newer remote payload to inspect |

## Published-batch acceptance sequence

1. Mac producer claims the art revision on its branch and produces matching generator/source, GLBs, embedded runtime textures, texture source images, sidecars, manifest, previews and validation report. Record stable IDs, paths, original-content license, polygon/material/texture budgets, Godot compatibility and open blockers. Push assets/mac-harvest normally and hand off its exact immutable SHA.
2. Mac fetches that SHA and checks it out detached in a dedicated review worktree, preserving its working checkout. Inspect the exact diff and original-content/license evidence; verify manifest hashes, source/export agreement, GLB references, texture dimensions/map roles/memory, scale/orientation/pivots/sockets and Godot 4.5.2 import. A pushed but unvalidated revision remains unaccepted.
3. Only after producer and consumer validation pass, Mac imports the intended matching source/GLBs/textures/manifest/previews from that SHA into main. Preserve stable scene references/IDs, fallback geometry and native-export compatibility. Do not import stale gameplay/root coordination files from the art branch.
4. Mac runs content/asset checks, graphical gameplay through the real entry point and unsigned native iOS export/build again. Capture sanitized evidence. Review the exact staged public diff, then commit/push main and update this ledger with source SHA, integration SHA and test outcomes. A failed gate keeps the last known-good integrated assets.
5. Independent QA tests the exact integrated SHA in its separate worktree, reports findings and hands them to Mac. QA does not merge its own changes into main. Reconnect, signing and hardware blockers stay explicit; no unsupported machine changes.

## Claim record

FF-008 was claimed before edits by Mac on main for TASK_BOARD.md, AGENTS.md and root ASSET_CONTRACT.md only. Published branch was checked once and still matched the integrated base SHA. Claim closed with this documentation revision; Windows art/source and QA worktree remained untouched. This historical restriction is superseded by the owner transfer above.

## FF-019 integration follow-up
C takes game/scripts/vehicle.gd only on hill/feel after FF-014. Lead retains farm.gd and coordinates vehicle call sites. Test seated position, direction and animation through keyboard route. A retains FF-012 for architecture follow-up. Lead reviews deck visibility and save refusal before main promotion.

## Cider Hollow handoff, December 20

FF-011 through FF-019 closed for this bounded pass. Specialist worktrees remain available. Main integration remains with the Mac lead. FF-009 stays archived and inaccessible. The two Mac handoffs satisfy the revised FF-010 art path. Windows assets/first-batch remains at fbdea8eb15b256ca17e994f65b8b111d1c96c502. Nothing was pulled from unpublished storage.

| Mac producer SHA on assets/mac-harvest | Integrated SHA | Evidence |
|---|---|---|
| 6af79219d0f2faa14b0263fd3141cea7a5799b0b | ab8d6bb | Original atlas, two mature crops, three goods and market. See asset_factory/reports/cider-compare.png and cider-godot.json |
| 2fc17c34c63b401d77480ee852d7931afadd1a4d | 6e1954e | Four buildings with separate rotor. See asset_factory/reports/homestead-compare.png and homestead-godot.json |

Both reviewed in detached worktrees with 48/48 structural and runtime checks. Stable IDs, paths and sockets retained. Accepted mesh consolidation and crop depth migration in the manifest. CC0 sources and metadata accompany the revised payloads. No budget waivers. Combined consumer checks at 6ba54e680de56b86e7392e594977f23d5a3e8bf8 include full graphical routes, isolated saves, gestures and unsigned iOS export/build. See reports/HILL.md for the integrated checkpoint sequence, performance, remaining gates and evidence. Signed phone testing remains blocked on device availability. FF-007 remains partial. Do not treat this checkpoint as an approved release.

## FF-020 bounded review follow-up
Mac lead on main owns game/scripts/{farm,orchard,controls}.gd, game/tests/route.gd, README, docs/media/review-* and reports/INTERACTIONS.md for the e4ede1d review. Verify fresh taps, building visibility, purchase disclosure, objectives, route and unsigned build. No asset production or additional review round.

FF-020 closed at game source ce0d944. See reports/INTERACTIONS.md for the verification and README for same-build captures. Physical iPhone testing remains open.

## FF-021 station interactions (complete; physical iOS gate open)

Lead branch `feat/station-interactions`, dedicated `stations` worktree, base 5d27a76. Remote main freshly verified at the base SHA before integration. Existing unrelated duplicate files stay untouched. Lead alone integrates and publishes main. Original Cider Hollow geometry/audio only; no reference media.

| Owner | Exclusive files | Gate |
|---|---|---|
| Lead runtime/integration | game/scripts/farm.gd, game/systems/simulation.gd, TASK_BOARD.md, README.md, docs/media/stations-*.png | Checked paced transfers, separate anchors, cancellable 0.8s purchases, exact final graphical/native checks and public diff |
| Station specialist | NEW game/scripts/stations.gd and .uid | Data-only station presentation, original geometry, bounded effects; no economy mutation |
| Controls specialist | game/scripts/controls.gd | Persistent failure reason, keyboard alternative, sheet/input cancellation, contextual guidance |
| Verification specialist | NEW game/tests/stations_test.gd and .uid, reports/STATIONS_REVIEW.md | Conservation, dwell/latch, slot/theme/pause safety, regression checks; independent report, no main integration |

Contract: farm.station_view() returns array of dictionaries {id, position:Vector3, radius:float, title:String, detail:String, state:String, progress:float, visible:bool}; view uses exact transaction footprint. Stations.setup(farm), Stations.tick(farm,delta), Stations.feedback(id,text) are presentation only. Anchors: market(-5.8,0,4.6) r1.05; cash(-4,0,7) r0.9; mill_in(5.6,0,4) r1; mill_out(5.6,0,7) r1; capacity(-1,0,9.5) r0.9; worker(-8.8,0,9.7) r0.9; tractor(9,0,-3) r0.9. farm.purchase(kind)->bool delegates Sim.buy; farm.purchase_reason(kind)->String; farm.cancel_station_intent() cancels dwell and suppresses rearm until exit; farm.station_action() performs same latched purchase in current pad; farm.station_hint()->String. Purchase success once per entry, failure also latches until exit. Existing E ride fallback retained. Menus call cancellation before opening; runtime blocks all station actions while sheet is open or app unfocused. Sim.buy_reason(kind) explains atomic rejection. Runtime tests may drive farm.station_tick(dt) and farm.interact(pos,inv,limit) through checked API; no production cheats for graphical route.

Completed: fresh graphical economy loop and same-save reload, simulated touch, bounds/caps/overlap/pause/save checks, existing suites, unsigned generic iOS export/build, and same-source viewport screenshots. Physical iOS remains unverified; no connected CoreDevice tunnel was present and no signing changes or phone installation were performed.

Graphical inspection refinement: market anchor moved clear of the loading crate/customer cluster; exact footprint remains runtime-owned. Lead takes station presentation ownership after specialist handoff for final caption spacing. Purchase success retains its local confirmation instead of being overwritten by the next upgrade shortfall.

Final approach refinement: hire footprint placed on the clear apron south of the market, away from the tree canopy and common lane. Lead takes verification file ownership after test handoff to update this explicit geometry assertion and append final evidence.

Lead additionally claims new game/tests/stations_play.gd, stations_touch.gd and UIDs, tools/stations.sh to retain the exact normal-input graphical reproduction used for this pass. These fresh isolated harnesses never seed funds, teleport actors or reset saves.

FF-021 final handoff: gameplay source `ab9f9b314694148e3e05fd357fb247bed5eaa745`. All specialist claims closed and handed to lead. Checked suites: stations 173, simulation 30, economy 39, QA 17, assets 48/48; final graphical play/reload and simulated touch each 0 failures; final unsigned generic iOS export/build passed. Normal route 9,974 frames, median 16.929ms/p95 20.327ms at 60fps cap on Mac OpenGL. README and reports/STATIONS_REVIEW.md identify the actual five docs/media/stations-*.png viewport captures and reproducible isolated launchers. No personal slots were opened/reset. Original source/art/audio provenance retained; staged public diff reviewed for secrets, private paths, signing products, unrelated duplicates and reference media. Lead integrates/publishes main without force; exact remote main verification is reported with the completion handoff. Native CUA binding timed out; graphical evidence is real instrumented Godot rendering. Physical iPhone input/performance/haptics remain open.

## FF-022 local phone readiness (prepared; installation awaits owner confirmation)

Lead owns release/phone-ready in the dedicated phone-ready worktree, base6fa5a03. Scope: game/scripts/controls.gd, targeted station presentation if required, new game/tests/phone_layout.gd and UID, tools/local_phone.py, docs/IOS_RELEASE.md, README and docs/media/phone-*.png, reports/PHONE_READY.md and this board. No new review round or asset redesign. Preserve unrelated duplicates and personal saves.

Gates: actual graphical entry and fresh normal play/save; simulated landscape touch with iPhone safe-area fixtures and readable purchase/cancel UI; focused regression; current local Godot/Xcode export and unsigned build; inspect existing local signing identity/profile/device eligibility without publishing identifiers; sign only if the existing valid local provisioning permits it. Never install until Zach confirms his named physical iPhone is ready. No third-party signing, account changes, TestFlight, paid membership or signing-secret export. Local generated projects, signing diagnostics and handoff stay in ignored build/. Only reviewed project code/docs/game viewport images go to public main.

FF-022 scope refinement before edits: controls display-metrics seam for real point-scaled safe areas; larger original station captions kept clear of the HUD; export version 0.2/build 2 to distinguish the phone build, with team/profile blank in public source. Lead also owns that export preset and the small farm hint wording seam for mobile instructions.

FF-022 readability seam: retire the redundant legacy Till caption because the marked cash pickup already supplies its name/count and the old caption overlaps first-launch delivery instructions.

FF-022 test launcher seam: tools/stations.sh gains a phone-fixture mode (explicit point-sized display metrics, fresh isolated saves and reload); it does not spoof a physical-device run.

FF-022 native blocker: local Xcode profile update succeeded with the existing certificate and includes the prepared named phone. Strict verification found generated FinderInfo metadata (Apple QA1940); the helper now cleans only FinderInfo/resource forks on its generated product and stages a private nonsynced copy with quarantine preserved, then requires strict signature/profile checks. A valid prepared app is reused after phone confirmation; registration/build is only needed if eligibility expires or changes. No install in this preparation turn.

FF-022 completion: final game content matches `bf4c772edf0d7b5316ae17f76dc8e9d56c0bc43f` (game tree `da41b509a6e8ef4d7db617a10ea0e57c1a015865`). Tests: station 173, simulation 30, economy 39, QA 17, assets 48/48; normal graphical entry/economy/save/reload and existing simulated touch each zero failures; notched 844×390 and compact 667×375-request phone fixtures and reload pass with 44pt targets and no engine warnings/errors. Mac compact render rounds to 668×376. Normal route 9,972 frames: median 16.749ms/p95 19.772ms.

Godot 4.5.2 + local Xcode 27.2 compiled version 0.2/build 2 arm64, minimum iOS 15, iPhone family enabled. Xcode app-profile update reused the existing identity/account, with no device-registration command. The final private staged app passed strict codesign, profile/entitlement/certificate/expiry checks and includes the cached named phone. Profile expires 2026-12-28 00:16:44 UTC. No connected phone, installation or launch is claimed. Private generated project/app/state and one-message continuation are retained locally; public docs contain no identifiers or local paths. A ready confirmation permits only that named physical phone, after live eligibility and normal owner prompts. No external signing service, paid enrollment or account switching. Source-only public diff and real viewport images reviewed; lead publishes main without force and verifies remote SHA/media.

## FF-023 confirmed phone deployment and startup fix (complete)

Owner confirmed Phone ready, then completed developer trust. Lead retains local_phone.py and claims native/ios_scene.mm, tools/ios_scene.py, tools/tests/test_ios_scene.py, tools/export_ios.py, export build stamp, readiness docs and board. Exact saved physical phone only; no save reset or account/device switching. Initial0.2/build2 install succeeded but physical launch crashes at UIKit's NoSceneLifecycleAdoption trap before Godot starts. Add a real single-window UIScene delegate and forward lifecycle events to Godot4.5.2; keep gameplay, assets, engine version and profile/team unchanged. Native compile/sign/profile + actual persistent phone startup are required before claiming success. Paired wired reachability fix keeps all identity/Developer Mode checks.

FF-023 result: 0.2/build 3 compiled/signed with the existing certificate/profile, installed on the exact saved physical iPhone after owner confirmation and trust, and verified as a persistent live process. Owner confirmed farm visible/staying open. The actual UIKit lifecycle crash is fixed through a reproducible original scene adapter/export hook; plugin preservation/idempotence test passes. Four paired-USB/tunnel reachability checks pass. Existing game scripts/art/economy/saves retained; only native export lifecycle and build stamp changed. No app-data reset or other-device/account change. Physical gameplay/haptics/performance remain unclaimed. Public diff contains sanitized code/docs only; device/crash/signing data stay private.

## FF-024 • Field to counter (claimed on main from ca5a551)

Mac integration lead owns this board, gameplay, project configuration, market, station presentation, HUD, tools, documentation, integration tests, native preparation and publication. Use a separate clean checkout. Keep existing slots, saved settings, earlier worktrees, asset branches and the current phone installation intact. All tests use disposable project identities. No reset. Device delivery follows owner readiness after testing and publication.

| Owner | Local branch | Exclusive files / dependencies | Handoff gate |
|---|---|---|---|
| Motion | field/motion | game/scripts/performers.gd, new cargo.gd and UID, focused cargo test | Articulated work, vertical ordered goods, cash, moving arcs, reduced motion and bounded visuals |
| Economy | field/economy | game/systems, game/data/content.json, game/tests/economy.gd, simulation_test.gd, qa_regressions.gd, new progression test and UID | Partial funding, sellers, worker and utility upgrades, physical expansion, atomic existing-save migration, conservation and offline tests |
| World | field/world | game/scripts/orchard.gd and optional new garden.gd and UID | Distinct real crop plots, gate construction and reveal, geometry synchronized with simulation, camera, readable terrain and lighting |
| Lead | main | Remaining files above plus handed-off files after review | Reproducible live gameplay, simulated touch, phone layouts, clean import, unsigned native build, verified push |
| QA | field/qa | Separate worktree and reports/FIELD_QA.md after integration | Independent visual, progression and compatibility review of exact candidate |

Use existing published model library and original runtime geometry. No external reference frames, ad assets, source media, private data or native products in Git. If a new GLB batch is needed, claim it separately under the asset contract. Specialists hand local commits to lead without direct pushes. Blockers at claim time: physical touch and performance require later device access.

FF-024 handoff 1. Economy source `9af123dbd079478fc53b9ace28545900b9da819e` is handed back to lead with 220 producer checks plus the separate stress test. The next specialist owns only new game/scripts/music.gd and its UID on field/music. Supply locally composed, memory-bounded instrumental music with a working off setting and a loop audition. Lead wires volume and playback. Existing Foley remains with Motion. No raw audio files or outside samples.

FF-024 handoff 2. Motion `7808a229aa0ce99761b10f736ea195bf9364dd44`, Music `a9c4618ef6e26b2f201a4746a8f0730854efba5d` and World `eb3602df41d242480819d3c0106b0a95de3e2f78` returned to lead, integrated in `0d679c0`, `1e73e7e` and `043f675` respectively. Economy landed in `00ec5ef`. No new GLB batch. Lead owns all further gameplay edits and tests including upgrade pricing displays, accelerated sale intervals, procedural ground art, shop and HUD, camera-aligned controls and isolated route changes. Producer evidence includes original score with loop and mute checks, 53 motion checks, growth and gate fixtures and simulated legacy migrations. Lead smoke pass showed order and payment label overlap. Adjusted those anchors and rerendered in portrait. QA to review the resulting committed integration independently on field/qa before publication. No physical run yet.

FF-024 handoff 3. Integration `32e0761`, retest `db3b1d9` and compact fix `422870c` returned from independent QA in source `54ef6d22ef3cf2dda53c1b6fb3e0d3fcca68738c` integrated as `44f17c2`. Lead then stacked goods over the wallet, added collection-only team assignments and refined the arrival cues in `6b1c145`, reviewed by Motion. Tab dispatch and portrait recording fixes landed in `c57fd96`. The assembled check route passed 592 checks and the separate input stress run on that game tree.

FF-024 additional storefront claim. The study at 1:12–1:17 shows a second locked counter and its own till. World owns only the original in-game geometry, lock and opening animation for the north garden sales booth in new `game/scripts/garden_stand.gd` and its UID on local `field/north-stall`. Lead owns game integration, dedicated seller, queue, payments, profile migration, insets, geometry clearance in garden.gd and all further code, tests and evidence. Require a working staffed second checkout with a distinct physical till, persistent funds and stock, tested partial and complete purchases, and visual review of both states. Use the same existing asset and data safety gates. No new imported or external assets.

FF-024 handoff 4. World returned the north stall in source `e82224dc44cedd584e1162eef9361e72b332143a` integrated as `ad9de7b`. Its 17 portrait and 15 landscape fixtures checked the lock, canopy and line of sight. Lead integrated both tills, sales queues, stand payments, legacy restore and gameplay tests in `ceadfd30c775ecf38b89a8024040ef7b41dcb867`. The clean archive passed 633 checks and a separate 25,000-action inventory and revenue test. The complete portrait route passed with a real relaunch on the staged game. The unsigned iOS device build passed. Independent retest identified a Team page that needs to refresh its live counts. Lead owns that fix, signed installation and the release report.

FF-024 delivered. The QA source `5f8bcf1e47cafdc617d9f0428be57f17c8617862` landed as `8cbb52a` after the Team fix in `4cc2b7cb533590936a284729c5128ffdf08c7d5a`. QA confirmed live worker, pallet and mill counts. All 637 project checks passed. A portrait route earned every upgrade it used, served both shops and reloaded successfully. Published gameplay tree `dfe9c3308724f5871bd0e2c60d7af8c5125b8b18` passed iOS export, unsigned build, signing and package verification. After owner confirmation, the existing iPhone app updated in place from 0.2 build 3 to 0.3 build 4. Installation, launch, installed version and the running process were verified. No reset. Real-device visual, haptic and performance checks remain open. [Release verification](reports/FIELD_VERIFICATION.md) · [QA handoff](reports/FIELD_QA.md).

## FF-025 · Farm road expansion

The owner reached about $4,000 in a few minutes and ran out of meaningful purchases. Expand the working farm into a persistent network of playable, procedurally generated properties. Preserve the existing wallet, unfinished payments, crops, sellers, settings and slots. No reset. The gameplay must run with original local geometry before optional Windows art arrives.

| Owner | Branch | Claimed files | Acceptance |
|---|---|---|---|
| Mac lead | main | Board, contracts, game systems, gameplay integration, menus, controls, camera, stations, cargo, data, export, tests, documentation and publication, excluding specialist claims below | Measurable returns, longer sessions, larger working fields, crew and automation, recurring jobs, safe old saves, long simulations, normal input, native build |
| Windows producer | assets/valley-kit | Only new game/assets/valley/*.glb and matching sources, sidecar manifest, previews and checks under asset_factory/valley/ | Original CC0 models and sources following the root contract. Publish normally on the named branch for detached Mac review. No edits to the archived revision, base assets, registry, scenes or root files. No dependency for play. |
| Mac world | road/landscape | New game/scripts/valley_art.gd and UID plus optional new valley_plants.gd and UID | Distinct regional terrain, fields, crops, milestones and efficient crop redraw. Separate original in-engine geometry, compatibility renderer and visuals. |
| Mac workshop | road/workshop | New game/scripts/workshop.gd and UID plus optional new workshop_models.gd and UID | Original fallback geometry and machinery, expandable worksites and animated production. Leave stable attachment points for validated Windows models. |
| Independent QA | road/review | Separate worktree, reports/ROAD_QA.md only | Independent review against integrated game revision, progression, save and UI regressions. Report findings to lead. |

Mac lead accepts exact specialist commit handoffs before editing those files. Other owners have no overlapping claims. Only reviewed batches and reports are eligible for integration. Any Windows review uses the immutable published SHA and the existing asset checks. Keep the older assets/first-batch branch and unpublished Windows files intact. Checkpoints go to the existing GitHub repository. Do not include credentials, signing products, personal data or player saves.

### FF-025 handoffs and additional claims

| Work | Exact source | Mac integration | Evidence |
|---|---|---|---|
| Workshop | `road/workshop` at `04d232e17d91003e0f5dcb0f24b9e1920c258191` | `9eefc24167b1f9613b49d95d89aad0a885056510` | 6,328 frames per producer route. Mac portrait gameplay ran the press, deliveries and tills. |
| Windows valley kit | Published `assets/valley-kit` at `42496e150446034dda43460b87e649cebcd6d3f2` | `009022efb039bf42afe638b09cfa5fae5d3de808` | Detached review, source regeneration matched all eight GLBs byte for byte, sidecar structure and graphical Godot imports passed. All eight scenes and input, output and rotor sockets present in the mature-farm fixture. |
| Landscape | `road/landscape` at `cd11f3e22284e6044370d9c3d9206d8b301f1315` | `5f0474adbcf9dda8b55e5d273e0c9d41dde62877` | 95,672 stress assertions and eight regional fixtures. Lead owns the accepted scripts, including the producer-tested adjustment for trees along the distant ridge. |

An early integrated touch route from a disposable v2 save bought the orchard, pickers, truck, workshop and auto deposit for $3,806. It made 167 sales, processed 44 batches, expanded the field, hired a manager, travelled and reopened the resulting v3 save. Full regression, independent review, native export, release and device gates remain open here.

Additional specialist claim for FF-025 on `road/freight` · Mac workshop producer owns only new `game/scripts/freight_art.gd`, optional `game/scripts/freight_models.gd` and their UIDs. Build original moving rail stock and a tiered export siding using the accepted palette and geometry. Check normal and reduced motion graphically in a disposable project, then hand off the exact local commit. Mac lead owns the freight economy, south lane clearance, other systems, menus, tests and integration. No overlapping claims.

### FF-025 integration

- The registry and Godot imports landed in `d197db6`. The simulation and playable map landed in `01a8321` and `50d165a`.
- Freight source `029f1e9ccc31bf63e215101956859befc414fc82` integrated as `410c85bf9712d6be7190e8acd8e7c8a3bb01a7fa`. Each producer render covered 46,080 simulated frames. Mac checked real crate shipments, frame timing, mobile layouts, pricing and reopening.
- Independent review `55107fe433bb1e72c112861ee79da8644e8ed176` integrated as `cc8f2e1d310e33a5d26b7e4885de99b920a7e785`. The three documented issues were fixed in `42ad98b`. The retest report `473401b32620123c82b48fe8e5bffdf2ab719f0a` integrated as `1b9ef3b8a046fc8a04edf52eba2745e91045ad58`.
- Singular counts and the extended route's ripe-berry selection followed in `cc38560` and `2105b43`. The release game tree is `02b53cb01e51d95e2a60177460bd760bd0d35845`. See [Farm Road verification](reports/ROAD_VERIFICATION.md) for the final gates.
