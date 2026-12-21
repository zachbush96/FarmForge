# FF-024 independent gameplay review

**Retested through `422870cee8b836532aba7550ce8ce9143782db78`.** The five original findings and a compact Settings issue found during retest were resolved in the tested scenarios.

I tested initial candidate `32e07610d9b35de567b3fb48ffaf59af14f62c83` in a separate checkout with Godot 4.5.2. Each test used a disposable project name, with dedicated slots for relaunch checks. The production scripts and simulation matched the candidate byte for byte. I used synthetic inputs, a muted audio driver and Godot viewport captures on macOS. I left personal saves and devices untouched.

## Gameplay and visual review

| Reference moment | Observation in FarmForge |
|---|---|
| 0:03–0:13 · Harvest and delivery | The farmer swings, cut rows reveal stubble and individual cobs arc onto the rack. A loaded pack bends more at the top on turns. On the Sell footprint, the count fell from 12 to 8 to 5 to 0 as goods flew to the counter. Buyers paid before the last item landed. |
| 0:13–0:18 · Collection and partial hire | The till and pack are separate destinations. Twelve corn generated $36. Focus loss partway through a hire stopped further payments. Returning to the spot paid down the balance to $9, preserved across slot changes. The aqua fill, shrinking wallet and price supported the same reading. |
| 0:35–0:42 · Helpers and pallet | Paying the final $9 brought in three distinct figures with staggered rings and a brief camera shift. Two harvested while the driver moved stock. Remaining on the spot did not buy training. Leaving and re-entering raised capacity to eight per trip. The player can collect directly from the same pallet. |
| 0:51–1:12 · Tall stacks | This version places bills beside produce. A 43-item load with $165 remained in frame in portrait. Both towers fit at near zoom with 40 items and $165 in compact portrait and landscape. Very large loads use representative layers and exact HUD counts. |
| 1:17–1:22 · Area funding | The footage shows partial payment. FarmForge adds a completed opening. I checked that the locked edge blocked entry, then watched the lock rise, rails lower, beds expand and carrots and tomatoes appear in sequence. I steered through the new area and collected both crops. |
| Requested staffing and utilities | The seller raised measured throughput from two to four sales per second. Sprinklers appeared at 1.25× growth. Mill power reduced the recipe to four seconds. Eight wheat went into the input pad and flour came back through the separate output pad. |

## Initial checks

- The station, progression, economy, simulation, regression and cargo suites passed 250, 133, 39, 30, 18 and 53 checks respectively. Runtime asset checks passed for all 48 IDs. The progression stress run covered 25,000 actions and 1,182 reloads.
- The independent 390×844 route passed 44 checks plus six on a new process. I steered with screen touches through the initial harvest, unload and collection. Later fixtures placed the player on target pads and seeded balances or inventory to isolate purchases, worker assignments, driving, a partially funded pack and reload. I explicitly simulated focus loss separately from the harness restoring incidental desktop focus.
- A further 12 checks passed at each of 844×390 and 320×568. Unstaffed checkout sold four wheat in two simulated seconds. Staffed checkout sold 40 for $160 in ten seconds with a visible front buyer and at most 11 concurrent flights. Fixed right-hand controls, canceled drag, tap-to-move, reduced motion and direct pallet pickup worked. These fixed-step tests measure game timing. Device frame rate remains untested.
- Sixteen four-minute crew simulations at 20 ticks per second used base and fully upgraded teams. I exercised the three assignments, frequent changes and pallets full of mixed or incompatible goods. The inventory plus sold inputs matched every harvest and initial unit in all runs, counting two wheat per flour.
- I generated 1,024 JSON farms using the prior `ca5a551` simulation. All passed the old parser, preserved existing state through migration and reopened as version 2. A separate scene fixture caught up four minutes of stored production, credited $102 and 15 flour once, and left a damaged adjacent slot byte-for-byte intact. All 4,103 migration checks passed.

## Findings on the initial candidate

1. **Hidden purchase feedback.** At 844×390 or 320×568, scroll to Mill power and try to buy with $0. The correct $40 shortfall is above the clipped area with the Done button. The purchase is rejected safely, but the tap looks unresponsive.
2. **Compact fixed-stick overlap.** At 320×568, choose a fixed large stick and wide inset. Buy now overlaps about 55×47 points of the stick's bounds. A click in the overlap immediately bought the $45 team. The same controls at 390×844 were separate.
3. **Background progress.** Pausing and resuming the live scene stopped spending as intended but did not advance stock or growth over the interval. Reloading the paused save applied elapsed production. This differs from the Saves page's description.
4. **Crew assignment clarity.** With the garden open and all beds ripe, All crops sold 143 corn and 139 wheat in four minutes at base level, and 247 corn and 235 wheat at maximum level. Neither run gathered a northern crop. The hands stayed in the first field and the driver favored the pallet.
5. **Busy counter visibility.** Roughly 80 wheat could hide the seller behind stock and the striped awning. In a separate staging experiment, moving the seller slightly farther back and lowering the maximum counter stack kept the head visible.

## Retest of `db3b1d9d08530a3b1173c5e39167600a9421226d`

- **Purchases and controls** — On both test sizes the $40 shortfall and Done remained above the scrolled list. The fixed stick cleared both Buy now and Ride for left and right hands. A drag starting at the edge followed the finger. Changing the viewport from portrait to landscape during a drag cleared the touch. Rotating again during a $25 installment left the $6 paid and the $94 wallet unchanged.
- **Staff and stock** — I repeated all 16 crew scenarios. The base all-crops run sold 141 corn, 58 wheat, 27 carrots and 27 tomatoes. With all three utility and training tiers the totals were 246, 102, 48 and 48. Every run balanced. Mill assignments sold flour without raw wheat sales at either tier, including when the pallet was full of corn. The seller remained visible above tall stacks. The repeated 12-check sale, accessibility and pallet scenarios passed at both 844×390 and 320×568.
- **Persistence and tests** — The 4,103 migration checks, stress run and all six suites passed again. Station coverage increased to 259 and cargo to 54. The 48 runtime asset checks passed. In a paused live scene, crop growth now reflected elapsed time on resume.
- **Additional finding** — The outer Settings border still crossed the 320-point viewport with paired controls. Other compact controls and the Farm sheet stayed inside the viewport.

## Final compact layout retest

The only further change in `422870cee8b836532aba7550ce8ce9143782db78` was a smaller font for paired settings. I rerendered the 320×568 and 844×390 fixtures. All 34 checks per layout passed. The Settings sheet including the border fit inside the usable area with default and long labels. Its targets remained at least 44 points high. I rechecked the pinned purchase feedback, stick clearance, edge drag and rotation during payment.

The final revision also passed 259 station and 54 cargo checks. Seven additional live-scene checks simulated a 190-second pause, repeated pause and resume events, early focus return and a disk reload. The result was $65 in sales, six new flour bags, full crop growth, no worker progress during suspension, no extra charge on the partly funded irrigation pad and no duplicate credit.

The checks above cover desktop Godot rendering and simulated mobile layouts. Physical input, haptics, audible playback, signing and iPhone performance remain outside this independent review.
