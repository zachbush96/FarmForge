# Direct local Xcode handoff

This project uses the owner's local Godot and Xcode tools. No third-party signing service, TestFlight, paid enrollment step or signing-secret export is part of this path.

## Prepare without installing

From a reviewed clean project checkout on the build Mac:

```sh
python3 tools/local_phone.py prepare
python3 tools/local_phone.py status
```

Preparation runs the current Godot iOS export and unsigned native build, then attempts development signing with an existing local identity/profile. Xcode-managed profiles retain automatic signing. No device registration or installation occurs in preparation. If no usable profile exists, the helper records an unsigned-ready state and leaves owner provisioning as a separate step.

The current session also allowed Xcode to update this app's profile using the existing team/account and certificate, without registering any device. See the dated [readiness report](../reports/PHONE_READY.md) for the actual signed result; never infer signing success merely from an unsigned build.

Generated projects, logs, profile details, target identifiers and state stay under ignored `build/`. A verified signed app is staged privately outside the synced project directory; its exact path is recorded in `build/local-phone-state.json`. The public repository contains no generated app, profile, certificate, account or device identifier. Regeneration replaces the generated Xcode project, so preserve deliberate local edits before rerunning preparation.

## Only after the owner says the named phone is ready

Connect and unlock that phone. Use Xcode's Devices and Simulators window to finish normal pairing/trust if required. Enable Developer Mode in Settings → Privacy & Security and restart/confirm only if prompted. An Apple account or keychain approval must be completed by the owner; do not bypass it, change accounts, buy membership or select another device.

```sh
python3 tools/local_phone.py install \
  --confirmed-phone-ready --device-name "Exact name from the owner's handoff"
```

The helper requires a unique paired, connected, physical iPhone with that exact name and the prepared identity. It verifies Developer Mode, the unchanged game tree, strict code signature, embedded profile expiry, existing certificate authorization, bundle/team entitlements, iPhone family, OS minimum, app version and the selected phone's inclusion. It reuses the prepared app when valid. If signing needs renewal, Xcode may update provisioning/register only the selected confirmed phone as the run destination. Stop at any owner approval prompt; keep the existing bundle identifier and team.

Only then does it install and launch FarmForge. It never erases app data or installs on another device. If an interrupted install has an uncertain outcome, check installed apps on the selected phone before repeating it. If installation succeeded but launch needs developer trust, finish that prompt and launch; do not reinstall blindly.

Run a physical landscape movement, purchase/cancel, station, haptics, background/resume and restart check after launch. Desktop fixtures and signing do not establish phone input or performance. The earlier arm64 Simulator template-slice limitation is separate from this physical-device path.

## Finder metadata

Strict verification rejects resource forks/FinderInfo on generated apps. Following [Apple QA1940](https://developer.apple.com/library/archive/qa/qa1940/_index.html), the helper removes only those attributes from its generated product, then creates a fresh private copy using `ditto --norsrc --qtn`. Quarantine and unrelated source metadata are preserved. Strict signature verification is still required on the staged app.

## UIKit scene lifecycle

The Godot 4.5.2 export uses an older application delegate. Recent UIKit runtimes can trap apps that do not adopt scene lifecycle. The export hook compiles `native/ios_scene.mm` into the existing generated plugin stub as Objective-C++, adds a single-scene manifest, attaches the engine-owned window and forwards active/background events. This keeps the engine and game save format unchanged. The generated project is disposable; maintain the original adapter/export hook instead of making an untracked Xcode-only fix. See the physical build 3 follow-up in the readiness report.
