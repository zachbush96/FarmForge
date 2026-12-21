# Local phone readiness · December 20, 2026

The bounded polish pass keeps the Cider Hollow art, layout, economy and save schema. It improves mobile UI sizing and leaves installation for the owner's explicit phone-ready confirmation.

## Visible changes

- Mobile buttons scale from actual viewport pixels and display scale to a minimum 44-point height. Safe-area mapping accounts for notches and the home indicator. Touch/stick coordinates use that same transform; desktop scaling stays unchanged.
- Larger original station captions stay clear of the HUD. The redundant legacy Till caption is retired. Mobile purchase instructions refer to standing and Buy now instead of a keyboard key.
- The native development build is version 0.2(2), using the existing bundle identifier. Purchase prices, checked transactions and personal saves stay unchanged.

[First launch](../docs/media/phone-start.png) · [Standing purchase](../docs/media/phone-purchase.png) · [Exact failure reason](../docs/media/phone-failure.png) · [Compact layout](../docs/media/phone-small.png)

These are actual Godot viewport captures with explicit simulated phone metrics, not physical iPhone screenshots. Captured gameplay source is `bf4c772edf0d7b5316ae17f76dc8e9d56c0bc43f`; farm scripts and art remain identical. The subsequent build 3 fix changes native lifecycle/export integration and the build stamp.

## Verification

| Check | Result |
|---|---|
| Station runtime rules | 173 passed |
| Simulation / economy / QA | 30 / 39 / 17 passed |
| Original asset runtime imports | 48/48 |
| Notched 844×390 fixture, 59pt sides/21pt bottom | Zero failures; 44pt targets, safe bounds, menus, partial-dwell cancel, earned purchase/latch, touch, arrows and same-save reload |
| Compact 667×375 request, macOS 668×376 render | Zero failures; same layout/input/reload checks |
| Normal configured graphical entry + fresh full economy route | Zero failures; harvest, delivery, sales, cash, purchases, mill in/out, worker, tractor, save/reload; no developer funds/teleports/resets |
| Existing simulated touch route | Zero failures |
| Guarded local-phone helper | Six mocked guard checks passed; no device mutation in tests |

The phone fixtures use the same production layout calculation with explicit display metrics; they also check equivalent @3x point sizing. The normal route uses injected WASD/pointer input and the touch route injects ScreenTouch/ScreenDrag. Both fixture logs have zero engine warnings/errors. All saves are newly isolated test projects and remain retained. No personal slot was reset or opened.

The final normal route measured 9,972 frames, median 16.749ms and p95 19.772ms with the existing 60fps cap on Mac OpenGL. This is a desktop measurement, not phone performance proof. Reproduce with `tools/stations.sh play`, `tools/stations.sh touch`, `tools/stations.sh phone`, or `SIZE=667x375 PHONE_SIDE=0 PHONE_BOTTOM=0 tools/stations.sh phone`.

## Initial prepared iOS result · build 2

Godot 4.5.2 export and local Xcode 27.2 native compilation passed. The app is arm64, supports the iPhone device family and has minimum iOS 15.0. Version 0.2/build 2 was verified from the built Info.plist.

The existing Apple Development identity was retained. Xcode updated FarmForge's development profile through the existing local account without device registration. A development-signed app was produced. Its private staged copy passed `codesign --verify --deep --strict`, embedded-profile expiry and development-entitlement checks, existing certificate authorization, bundle/team matching, and inclusion/OS compatibility for the cached named physical phone. Profile expiry is 2026-12-28 00:16:44 UTC; live-device checks are repeated before installation.

Finder metadata on the generated product initially blocked strict verification. The local helper now stages a clean private copy outside the synced project, preserves quarantine, and verifies it strictly. Executable/PCK data bytes match the signed build. No signing check is bypassed.

No phone was connected and no installation/launch was attempted during preparation. Pairing, Developer Mode, on-phone trust, actual input, haptics and performance remain physical-device gates. When the owner says **Phone ready**, resume from the private `build/PHONE_READY.md` handoff in the prepared local worktree, select only its saved named physical iPhone, verify eligibility, then use the guarded installer. Stop for normal owner prompts; no other device/account changes.

The public diff contains project code, documentation and game viewport images only. Generated Xcode projects/apps, signing material, private paths, device/account identifiers and local logs remain private. No reference footage or proprietary art entered this pass.

## Physical deployment follow-up · build 3

After the owner confirmed Phone ready, the installer matched only the saved named physical iPhone, verified Developer Mode/signing/profile eligibility, and installed 0.2/build 2. The owner completed the on-phone developer trust prompt. Launch then hit a real startup crash: UIKit's `UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption` trapped before Godot initialized. Desktop tests and signing had not exercised that runtime requirement.

Build 3 adds an original single-window `UIWindowSceneDelegate`, attaches Godot 4.5.2's existing window to the scene, and forwards active/background events to the existing application services. The export hook preserves plugin initialization and is idempotently tested. No engine upgrade, save reset or gameplay/economy/art change was required. The helper also accepts a paired USB phone when CoreDevice closes its transient tunnel, while retaining exact name/UDID, Developer Mode and signature checks.

The corrected 0.2/build 3 compiled and development-signed successfully. The built scene manifest and linked Objective-C delegate class were checked. It was installed and launched on the same physical phone; independent process checks confirmed it remained running, and the owner confirmed that the farm was visible and staying open. The installer now checks that the live process survives startup instead of treating launch-command success alone as a pass.

Only the selected phone was updated. No app-data erase, certificate/account switch or other-device action occurred. Private device logs/crash reports remain local. Physical gameplay feel, haptics and performance still require separate play validation; this follow-up establishes installation and visible persistent startup.
