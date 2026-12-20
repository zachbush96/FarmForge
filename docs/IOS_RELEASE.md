# Native iOS handoff

On the build Mac, from the repository root, run the following commands.

```sh
export FARMFORGE_GODOT="$HOME/Applications/FarmForgeTools/Godot.app/Contents/MacOS/Godot"
"$FARMFORGE_GODOT" --headless --path game --import
tools/native.sh --check
tools/native.sh
open build/ios/FarmForge.xcodeproj
```

Use the official Godot 4.5.2 export templates. The script selects the single matching development team or accepts FARMFORGE_APPLE_TEAM from your local environment. The helper temporarily writes the team for export and restores the blank preset. Run one export at a time. Keep the resulting project, logs and signing settings local. Regeneration replaces the exported project.

1. Connect and unlock the phone. Trust this computer if prompted. Enable Developer Mode in Settings → Privacy & Security if required, then restart and confirm.
2. In Xcode sign in under Settings → Accounts. Select the FarmForge target → Signing & Capabilities, enable automatic signing and choose your Personal Team. If the bundle identifier is unavailable, use a unique local identifier.
3. Select the connected phone as the run destination and press Command-R. Approve any normal developer trust prompt under Settings → General → VPN & Device Management. Return to FarmForge.
4. Check landscape launch, edge insets, movement while tapping controls, farm purchases, haptics, background/resume and restart before accepting the build. Measure frame times on the phone.

An unsigned generic build cannot be installed as-is. No signed install or phone launch has been verified. The earlier arm64 Simulator attempt failed with the template's x86_64 simulator slice. Use the device path above.
