# Native preflight, 2026-12-20

Xcode 27.2 with iPhoneOS SDK 27.2, official Godot 4.5.2 editor and local iOS template archive present. One valid Apple Development identity matched a team during preflight. No provisioning profiles found in the standard Xcode and MobileDevice profile folders. The physical iPhone was unavailable in devicectl. No signing or provisioning changes made. No physical performance result.

From repository root run `tools/native.sh --check` for editor and team selection, then `tools/native.sh` alone after importing assets. The latter uses the existing export helper and a two-job unsigned generic iOS build. Keep the ignored build directory and logs private. See docs/IOS_RELEASE.md for Xcode installation. Use the trusted connected phone and Personal Team, enable Developer Mode, and run from Xcode. Preflight does not establish build, provisioning or launch success.

## Integrated build

The lead ran tools/native.sh on game source 6ba54e680de56b86e7392e594977f23d5a3e8bf8. Native export completed, the blank-team preset was restored, and the unsigned generic Debug build succeeded. The output contains the application executable and game pack. Built Info.plist reports UIInterfaceOrientationLandscapeLeft. Device discovery still reported the iPhone unavailable. No provisioning, signing or device installation claimed.
