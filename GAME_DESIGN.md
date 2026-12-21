# FarmForge · Field to counter

## Working a farm

The first field has 12 corn plots and 12 wheat plots. Walk through a ripe plant to cut it. The pack starts with 12 spaces. The farmer carries earnings underneath the harvest. Only goods use pack space.

Walk onto **Sell** to send the top items to the counter. Buyers take up to four items per order and pay into the till as they receive each one. Collect those payments at the banknote spot. The base checkout sells two units per second when stocked. A hired seller doubles that rate. The counter holds 100 items.

| Product | Price | Supply |
|---|---:|---|
| Corn | $3 | Regrows in 8 seconds |
| Wheat | $4 | Regrows in 10 seconds |
| Flour | $12 | Two wheat per five-second batch at the base mill |
| Carrot | $6 | Regrows in 10 seconds in the north garden |
| Tomato | $8 | Regrows in 12 seconds in the north garden |

The mill's **IN** pad accepts wheat. Pick up flour at **OUT**. It can store 40 units across both kinds, with space for at most 20 finished bags. The driver can supply it and take away finished goods.

Past the north gate, the dark shutter covers a second counter. Hire the garden seller there to open it. This counter buys carrots at $8 each and tomatoes at $10 each. Grain and flour stay in your pack. It holds 36 items and can sell three per second. Both markets can sell at the same time. Pick up each market's proceeds at its own till. The Farm sheet totals both tills.

## Paying in the world

A 0.46-second standing period guards purchases while crossing. The gold strip shows this wait. Bills then fly off the pack in installments about 69 milliseconds apart. The filled area represents the paid fraction, and the displayed price is what remains. Step away to stop, or return with more cash. Opening a menu, leaving the app, changing orientation or switching slots cancels further automatic spending. A newly available tier needs a fresh entry.

**Buy now**, E and the **Farm** menu settle the outstanding balance at once if the wallet covers it. A rejected purchase displays the exact shortfall. The tractor can transfer goods and collect money, but its driver must dismount for automatic funding.

| Purchase | Price by tier | Effect |
|---|---:|---|
| Pack | $25 each | Eight more spaces |
| Hire hands | $45 | Two pickers and a driver, plus a collection pallet with 48 spaces |
| Team training | $50 / $90 / $140 | Speed increases from 3 to 3.75, 4.5 and 5.25 metres per second. Driver capacity rises from 6 to 8, 10 and 12. Pickers cut more often. |
| Hire seller | $65 | A new cashier at the stall and four sales per second |
| Irrigation | $35 / $65 / $95 | Sprinklers and 1.25×, 1.5× and 2× crop growth |
| Mill power | $40 / $75 / $110 | A batch takes 4, 3 and 2 seconds |
| Tractor | $90 | Ride faster and cut a wider swath |
| North garden | $120 | A gate opens onto 24 additional plots. Walk straight through, or use the travel option in Saves. |
| Garden seller | $125 | Opens a vegetable stand in the north garden with a $2 premium per item |

## Team assignments

- **All crops** stocks the counter. Once the garden opens, a picker rotates between wheat, carrots and tomatoes while another covers corn.
- **Stock pallet** puts all three hands on harvest duty. Walk over the boards to collect a load. The crew waits when the boards are full.
- **Corn only** leaves wheat for manual milling.
- **Mill flour** supplies the mill and takes finished bags to the counter.

Changing jobs preserves stock in transit. The team pauses while away. Stored goods keep selling, the mill uses available inputs and plots regrow without an elapsed-time cap. All fields share cash, workers and equipment.

## Longer-term design

The broader design aims for 20 crops, eight livestock species, eleven vehicles, six regions, generic recipes, research, logistics, contracts and automation rules. The original timing targets were a first harvest within 15 seconds and a first sale within 45 seconds, followed by hiring at 3–5 minutes, tractor at 15–25 minutes, manufacturing at 30 minutes and a second region at 60–90 minutes. The current quick-start economy deliberately makes the first team and garden accessible much earlier. Measure discovery and pacing with first-time players before tuning the price curve.
