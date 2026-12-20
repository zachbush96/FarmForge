# Native iOS handoff
Godot 4.5.2 official iOS templates, Xcode and a local authorized development team are required. Set FARMFORGE_GODOT and FARMFORGE_APPLE_TEAM locally, then run `python3 tools/export_ios.py`. The helper restores the tracked blank-team preset even on export failure. Do not run concurrent exports. Generated Xcode files and signing information stay under ignored build/ios.

Open build/ios/FarmForge.xcodeproj in Xcode; choose the local development team and a connected trusted iPhone with Developer Mode enabled. Build and Run. Export uses landscape project orientation, iOS 15 minimum and an original project icon. Change the generic bundle ID locally if the team requires another identifier; do not commit device-specific configuration.

Verified: native project generation and unsigned generic iOS device Debug build. Not verified: signed build, installation, launch, touch hardware, safe areas or physical frame time. A signing identity alone does not establish provisioning success. The phone was unavailable during this session.

Simulator: arm64 build fails because the supplied libgodot.a simulator slice is x86_64 despite its directory name. The tested Apple Silicon host has no Rosetta execution runtime. The x86_64 Simulator target compiles, but cannot execute on the tested host without Rosetta. No Simulator launch is claimed. Godot 4.5 documentation lists Simulator export as unsupported: https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_ios.html
