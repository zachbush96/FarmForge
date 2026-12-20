# Known issues
- Native Xcode project generation and unsigned generic device build pass. Signed installation/launch remains unverified; physical phone was unavailable.
- Simulator arm64 build fails: official 4.5.2 template contains x86_64 simulator code. Host lacks Rosetta. See docs/IOS_RELEASE.md.
- Region travel is an unlockable theme preview sharing layout/economy, not independent regional persistence.
- Offline stored market stock, crop growth and mill batches run analytically without elapsed-time caps. Workers pause offline; full offline logistics/worker simulation remains unimplemented.
- Single worker uses direct movement on obstacle-free terrain. Multiple workers, reservations and rich scheduling remain unimplemented.
- Only corn, wheat and flour are connected. Most master-spec content, audio, animals, logistics, research and full accessibility remain unimplemented.
- Real touch/controller behavior, safe areas, settings persistence, progression timing and physical-device performance require QA.
- Saves validate schema and bounds and replace atomically; backup recovery and migration beyond version 1 remain unimplemented.
