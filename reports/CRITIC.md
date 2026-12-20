# Independent visual review

These subjective scores use the same anchors throughout. Zero means absent or unverified. Half credit means usable in the tested case with visible limitations. Full credit requires the following observations.

| Area | Max | Full credit |
|---|---:|---|
| Art | 20 | Faces, roles, architecture and cargo legible at gameplay scale |
| World | 15 | Cohesive lighting, clear routes and unobstructed focal points |
| Motion | 15 | Grounded movement and synchronized audiovisual response to transactions |
| Interface | 15 | Legible contextual controls, objective, safe areas and tested mobile gestures |
| Loop | 15 | Complete, well-paced manual to automated progression with meaningful decisions |
| Reliability | 10 | Repeated successful transactions, contention recovery and no blocking defects |
| Phone | 5 | Sustained measured 60 FPS on device |
| Persistence | 5 | Verified restart, resource integrity and long offline accounting |

## Baseline c98427e

Reviewed the lead's fresh 1280×720 Godot Compatibility viewport sequence and route telemetry independently. This is synthetic key input with direct purchase and ride handlers. It does not exercise button hit areas, hardware input or discoverability.

1. At frame 31, the white objective disappears into the shed roof. The market and mill signs intersect roofs. At cash0 the farmer overlaps the purple queue and the collection point disappears. Make markers visible above roofs and separate buyers from the collection point.
2. At load1 the bag contains 12 corn and 8 wheat. It reads as one tall yellow bar, almost completely hiding the farmer. At frame 318 the growing crop rows look like pinpricks. Increase crop mass and show a compact mixed load.
3. Ten permanent buttons crowd the right side. The flat floating rectangle, similar pale buildings and straight path give few clues to production. Use a tighter camera with readable landmarks.
4. First corn visible by 2.21 s, first sale by 10.41 s and capacity upgrade at 18.69 s wall time. About seven seconds pass waiting near cash for this upgrade. The welcome message still asks for corn after deposit.
5. At 41.70 s the worker is already hired, far earlier than the design hypothesis on this optimized route. Frames 472 and 502 show red versus blue roles and a status change from harvesting to delivering, but the rigid limbs still look like sliding blocks. Route lap three collects just 12 of 20 as the worker competes for the same rows.
6. The 67.99 s tractor purchase leads to eight wheat in the bag at ride, yet neither driver nor cargo is visible. At production the mill hides almost the entire vehicle. Flour and $1 persisted across restart, and cash rose from $38 to $47 in line with the offline summary. No phone, sustained performance, failure recovery or long offline test in this evidence.

**33/100** in table order 4 + 4 + 3 + 4 + 8 + 7 + 0 + 3. This is a functioning short route with substantial visibility and guidance defects.

## Trade 53d7750 — 37/100

6 + 4 + 5 + 4 + 8 + 7 + 0 + 3. In frame 31 and load0 a compact bundle replaces the solid slab. The farmer remains visible. From market0 to cash0 the buyer order changes and the till is clear of the queue. Counter stock and coins are still very small and pale. First sale by 10.09 s, $3 wallet persisted. Retain.

## Valley 54a8de1 — 44/100

7 + 10 + 5 + 4 + 8 + 7 + 0 + 3. In frame 31 and load0 a tighter camera resolves ears of corn on the backpack and shows coherent paths, fruit trees and clear regrowth. At market0 the roof still conceals most of the farmer, the tree hides a buyer, and the right column covers the mill. Corn and wheat still look alike and the repeating scalloped soil looks mechanical. First sale by 9.73 s, $3 wallet persisted. Market sample fell from 692 to 487 draw calls. Retain, prioritize removing the right column and dealing with roof occlusion.

Both follow-ups are short routes through collection and restart. Unretested late-loop scores carry forward pending a full rerun.

## HUD f1743b7 — 51/100

7 + 11 + 5 + 10 + 9 + 6 + 0 + 3. Frame 31, load0, settings and management show a clear mill, legible full-pack objective, consistent buttons and readable two-column settings at 1280×720. The objective calls the solid pink roof striped. Labels on the terrain remain tiny. The route reached sale by 10.50 s and restored $6. Exit logs report leaked textures, canvas and font allocations. Keep the layout, investigate cleanup.

## Cast a57e169 — 61/100

12 + 11 + 9 + 10 + 9 + 7 + 0 + 3. Frames 12, 25–27 and 31 show arm and tool rotation, turning and loaded backpack under a strongly readable hat. At cash0 the eyes, overalls and boots are distinct. Customers still share hairstyles, and at market0 much of the farmer disappears behind the roof. Settings remain readable. First sale by 12.51 s, $6 restored, previous exit warnings absent in this run. Keep, prioritize market visibility and distinguishing crops.

Both are short routes. No audio, tactile response, physical safe-area fit or settings persistence inferred from these frames.

## Cider ab8d6bb — 67/100

15 + 12 + 9 + 11 + 10 + 7 + 0 + 3. Frames 12, 31 and 91 make the differences from Cast clear. Leafy orange corn and tall gold wheat are easy to distinguish, the striped awning now matches the objective, and the smile reads on the return. Load0 shows the full pack and regrowth. Market0 shows corn on the counter and coins at the till, but the awning still hides most of the farmer. A buyer disappears into the tree. The mill and barn look unfinished beside the stall. Tiny world labels and the repeating round soil mounds remain distracting.

Keep this improvement. Prioritize a visible approach to the counter and a distinct mill silhouette. Settings still fit. First sale by 10.14 s, $6 restored. Market sample dropped from 491 to 345 draw calls. This was a short route, with no phone performance credit or new late-game verification.

## Lane cc921a3 — 70/100

15 + 13 + 10 + 12 + 10 + 7 + 0 + 3. The side approach at 10.48 s leaves the whole farmer visible during a transfer, and all three customers are visible. The raised till reads more clearly than the earlier coin pile. Its label still overlaps the farmer at 11.31 s. First corn by 2.19 s, $6 restored in this short route. Retain.

## Harvest 6e1954e — 78/100

17 + 14 + 12 + 12 + 11 + 8 + 0 + 4. Fresh script-generated keyboard movement and mouse clicks on live purchase and Ride buttons. Wall seconds from launch, using first-process events only. The restart monitor also emits events for pre-existing inventory.

- Corn 1.64, full 7.46, deposit 9.98, sale 10.11, collected 10.66, pack upgrade by 19.20. At 30.92 the red barn, flower boxes and mill rotor separate the buildings clearly. Mixed cargo remains difficult to count.
- Worker hired by 43.06, first worker pick 43.71. Frame 814 at 48.84 shows distinct red and straw hats moving through the same rows. Tractor bought by 69.36, driving 72.83. At 74.20 both driver and wheat are visible. The static Tractor label remains over the empty parking spot.
- Mill input 76.27, first flour 81.49. The tractor stays in view beside the mill, with a change in blade orientation and wheat dropping from ten to eight. Wallet $3 and one flour persisted. Desktop capture median 17.21 ms, p95 20.85 ms, 4,620 samples.

Retain. The route still waits at the till for upgrades, and unlocks automation much earlier than proposed. Test with first-time players before changing prices. No physical-device credit.

### Separate gesture checks 3508877

At 1340×620 and 1136×640, emulated touch moved the farmer about one world unit. The fixed-stick menu and management panel fit in both captures. Both logs reported GESTURES_AND_PROTECTION true and PREFERENCES_RESTORED after restart. The JSON parse error accompanies the intentionally invalid slot test. These desktop checks do not verify physical cutouts or tactile response.

## Dispatch 6ba54e6 — 81/100

17 + 14 + 12 + 13 + 13 + 8 + 0 + 4. Keep. Compared with Lane and Harvest, the till caption clears the collecting farmer at 11.38 s and the empty tractor bay has no misleading label at 73.77 s. At 82.38 s the Farm panel clearly marks All crops and offers Corn only and Mill flour alongside the worker status. This capture precedes the scripted mouse click on Mill flour.

Fresh synthetic key and live button route. First worker pick 43.46 s, driving 72.39 s, first flour 81.05 s. Worker took flour at 88.63 s. Frames 1468 and 1510 show the loaded worker walking left from the mill past the tractor. At 92.74 s delivery registered and the counter showed a sack. The farmer still held one flour. Restart retained that flour and $3, with till cash rising from $71 to $98. This alone cannot establish long offline worker behavior or job persistence.

The till caption still overlaps the passing worker in frame 1510. Pacing remains unusually fast on this optimized route. No evidence here of Corn only selection, physical touch or sustained iPhone performance. Desktop frame times sampled through production were 17.05 ms median and 19.67 ms p95.
