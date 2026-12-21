# Farm road independent review

## 2026-12-21 · Integrated freight and town review

**The three initial findings passed retest.** I verified commit `42ad98b200a10d5dd9d9c556b8819612f33c3baa` against game tree `a59a3c9e77662a18fa327f547b986bfc0a8ea578` in the independent checkout. The tests used muted Godot 4.5.2 projects with isolated identities. I found no remaining blocker in the tested routes. This review covers simulated play and rendered desktop phone layouts. It does not certify device performance.

### Earlier failures

| Case | Retest result |
|---|---|
| Three-second save boundary | Either Bank both tills or Express cart alone saved and reloaded correctly at 90 and 180 ticks of 1/30 second. Both services together round-tripped through the release serializer after three seconds at 30, 50, 60, 90, 120 and 144 Hz. The road suite also confirmed recovery of an exact 3.0 timer once and rejection of 3.1. |
| Unattended sales | Ten apples earned $120 during 30 seconds at home, before any return trip. Loading the property again paid nothing extra. Buying Seed research after the sales left the original $120 intact. An offline interval produced the same result. |
| Compact text | The 320×568 screen showed the bank and cart cadence, Workshop duration, and complete pack and belt benefits beside their price controls. A second pass checked partial payments from a migrated farm. All 104 benefit-label samples across 320×568, 390×844, 568×320 and 844×390 had room for every line. |

### New gameplay and persistence

- **Transactions.** Touches on a funded 320×568 fixture hired the manager, built the rail line and opened three stores worth $288 per minute. At the dock, six crates and a two-second countdown changed to zero crates and a $432 shipment receipt. The cash animation moved toward the till. A $3,408 Starter crew purchase on Rainy Lake changed the local count from 0 to 5 of 33 and added two pickers, one truck, the workshop and automatic deposits. Reloading restored the exported count, stores and second farm.
- **Input and layout.** The first synthetic tap on Freight line after a menu rebuild missed the purchase. I repeated the route after allowing the scrolled control to settle and confirming that its full bounds were visible. The completed route passed 713 checks, including rotation and 44-point targets. A separate version 2 migration and three-slot replay passed 150 checks. The original backup was byte-identical and the last $6 paid off the old pack. A draft version 3 fixture from the earlier, unpublished review lacks the new freight and store fields and is rejected. Only the released legacy formats and the current format are covered by the upgrade path.
- **Mid-shipment reload.** I loaded six export crates, sent one overflow crate to local stock, switched future production to local sales and left with 40 milliseconds before departure. After saving and reopening with about 15 milliseconds left, one minute away paid exactly $652 across offline, 30, 60 and 120 Hz runs. This was $432 for exports, $40 for local sales and $180 of manager income. A $155 shop deposit survived, paid nothing early and left $1,705 due. The focused test passed 44 checks, including malformed freight rejection. The repository road suite passed 277 checks.
- **Four-hour production stress.** A funded network alternated between eight properties, three truck modes, export and local sales. The network reached eight managers, 24 shops and a level 3 freight line on every property. Across 198 trips, 402 reloads and 242,539 assertions, the run accounted for 33,725 harvested units, 6,067 batches, 27,643 sales and 2,926 exports included in those sales. A subsequent ten-hour absence paid the eight-hour maximum of $7,678,080 from managers and shops.
- **Four-hour progression.** The separate pacing run started with $4,000, a 28-space pack and the full local purchase plan with stores. It reached 44 farms, 129 merchants, 838 orders and 1,620 purchases, with 48 reloads. The longest purchase gap was 128 simulated seconds. This is an optimized route without menu reading time.

The Town screen used plural labels for single counts. I confirmed the wording correction in the source diff for `cc38560329fd49cfa242a0a6e1a286c238da6977`. The graphical results above apply to the earlier integrated freight revision.

## 2026-12-21 · Initial integrated build (historical)

Reviewed commit `50d165aa6c6a3d5577f4a3d31be4b772d67855d6`, game tree `fc12247ae7d79a74fff35d6a7bbae85bdf08fc28`. Tests used Godot 4.5.2, muted audio, separate project names and disposable fixtures. No personal saves or physical devices were used.

**The initial verdict was to hold this build for a save fix.** I reproduced a valid play sequence that writes a slot the same build refuses to read. The following findings all refer to this revision.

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
