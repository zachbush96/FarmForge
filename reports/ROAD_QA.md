# Farm road independent review

## 2026-12-21 · Initial integrated build

Reviewed commit `50d165aa6c6a3d5577f4a3d31be4b772d67855d6`, game tree `fc12247ae7d79a74fff35d6a7bbae85bdf08fc28`. Tests used Godot 4.5.2, muted audio, separate project names and disposable fixtures. No personal saves or physical devices were used.

**Hold this build for a save fix.** I reproduced a valid play sequence that writes a slot the same build refuses to read. The following findings all refer to this revision.

### Findings and reproduction

1. **A three-second timer can make a slot unreadable.** Buy Bank both tills, or hire the home team and buy Express cart. Advance the simulation 90 times by `1.0 / 30.0` seconds. Serialize the snapshot with the normal `JSON.stringify` call used by `farm.save_game`, parse it and call `restore` on a fresh simulation. The internal clock of 2.99999999999999911 writes as 3.0. The strict upper bound in `road.read` rejects the slot. I reproduced this with either service alone at frames 90 and 180. The 60 and 120 Hz samples at three seconds loaded. Exercise the release serializer, tolerate the boundary on recovery and ensure that exactly one cycle settles.
2. **Leaving a farm delays automatic deposits and can reprice prior sales.** From a $4,000 wallet, buy Copper Orchard and Auto deposit. Send 10 apples to Sell and immediately go home. After 30 seconds of play at 60 Hz, sales and wallet growth both remain zero. Returning to the orchard immediately pays $120. If the player buys Seed research at home after the 30 seconds, the same stock pays $130 on return, excluding the research expense. Staying at the orchard for the original interval, awake or asleep, earns $120. The property settles its stock on the next visit. Check that unattended stock uses the price in effect at sale time and the bank delivers on its advertised cadence without requiring a trip.
3. **Compact benefits lose their last words.** On a 320×568 portrait viewport with a 20-point top inset, open Map and select Tools. The highlighted price panel cuts off the end of the bank's three-second promise and the scope of the pack, cart and belt. A later Workshop tier can lose part of its timing. This also appeared with the real menu purchase path on a migrated farm. The 390×844 portrait and landscape samples had room. Verify the descriptions at the narrowest width after wrapping, including the two-line payment state.

### Interaction and presentation

- Synthetic screen touches on the rendered 320×568 game opened a version 2 fixture. The backup matched its source byte for byte. The fixture kept three carrots, a $111 garden till and $19 already paid on the old $25 pack. Choosing Moonrise Heights, hiring two pickers, and purchasing a truck, workshop and automatic bank cost $3,806. Paying the remaining $6 upgraded the pack from 108 to 116 and left $188.
- The same session switched through all three slots. The other two opened independently. Returning to the first restored the staffed property, pack, garden cash and route controls. Hold and Sell fresh worked. The first $50 perfume payment brought the wallet to $238. The fixture passed 145 interaction and layout checks.
- A separate late-game fixture used synthetic capital to open 42 properties. At a $21,348 wallet it showed the $14,165,262 early price for farm 43. Two Older farms taps paged through ownership. Paying $14,224 toward a third picker left $7,124 in the wallet and $56,896 due. Visiting six other properties and returning left the scene child count and cast count unchanged. All 202 checks passed.
- The selected postcard, matching lavender crop, crop icon on the order bar and distinct truck made the current farm and next action easy to identify. The narrow price panel remained readable even when a deposit was split into two lines. An initial size survey covered 320×568, 390×844, 568×320 and 844×390. Its direct simulation setup skipped the visual crew refresh and produced four actor lookup errors. I used that survey for screen inspection only. Purchases through the game scene in the two runs above had no script errors. These are desktop phone-size fixtures.

### Production and investment

The repository's four-hour pacing model began each run with $4,000 and 28 pack spaces. Purchases include deeds. Each run performed 48 JSON reloads. Times represent simulated play and omit time spent reading menus.

| Strategy | Properties | Purchases | Orders | Sales | First move | Longest purchase gap |
|---|---:|---:|---:|---:|---:|---:|
| Walk and reinvest | 42 | 983 | 675 | 52,967 | 204 s | 249 s |
| Automated with early purchases | 33 | 759 | 443 | 26,255 | 372 s | 244 s |
| Finish each local ladder | 36 | 1,109 | 779 | 57,382 | 495 s | 171 s |

The active run still had purchasing opportunities in minute 240. Manager payments accounted for $42,658,901 of $110,600,190 in new earnings. The longest pause between purchases exceeded four minutes on two routes.

An independent four-hour simulation used a funded eight-property network covering all eight crops. It alternated Smart, Sell fresh and Hold, mixed manual deliveries with truck loads, reserved land in installments, changed research and hired managers. It checked crop counts, workshop inputs, finished goods, storage limits, order progress, tills and wallet balances. The run logged 198 visits, 33,711 cuts, 5,912 batches and 27,771 sales. A separate ten-hour absence paid exactly eight hours of manager income, $3,179,520. Across the full exercise, 402 release-format reloads and 184,511 assertions passed. This test isolates accounting under load. Its starting capital does not measure player progression.

The existing simulation, regression, economy, progression, cargo and road suites passed 30, 18, 39, 160, 61 and 199 checks respectively. The progression stress case also completed 25,000 actions and 1,182 reloads. These passing runs do not cover the three failure cases above.
