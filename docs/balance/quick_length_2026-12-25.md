# Quick length of adventures (2026-12-25)

`python tools/balance_recheck.py cases=full:,quick:short` with everything the game has on: every 6th champion once (52 runs a row; 78 for the 1-star road). The standard error of a change is about 2 on normal roads and 5 to 7 on Nightmares.

| Setting | Road | Full length | Quick, same enemies | Quick, as shipped |
|---|---|---|---|---|
| Power Fantasy | The Ashen Road, 1 star, new player | 97% | 100% | 100% |
| Power Fantasy | Crown of Ash, 5 stars, max stars | 98% | 100% | 100% |
| Power Fantasy | Nightmare: The Ashen Road, max stars | 90% | 100% | 98% |
| Balanced | Crown of Ash, 5 stars, max stars | 92% | 96% | 96% |
| Balanced | Nightmare: The Ashen Road, max stars | 75% | not run | 90% |
| Balanced | Nightmare: Crown of Ash, max stars | 56% | 92% | 71% |

Nightmare enemies grow with every win, and a quick road ends before they have grown, so its enemies get more from the start (ShortRoad.HARDER): +30% Nexus and +10% strength on Power Fantasy, +50% and +20% on Balanced. A quick run stays the easier one, with four battles to lose instead of a dozen or more, and pays 30 to 55% of the rewards. The numbers can be tried with `short_nexus=` and `short_power=`.

## After the perfect timing taps were taken out (25 Dec, main 81d044c5)

Enemy Nexus went down for everybody that day (docs/balance/no_taps_2026-12-25.md), so both lengths were played again with the numbers above, 52 runs a row (`python tools/balance_recheck.py sample=6 cases=full:,quick:short`):

| Setting | Road | Full length | Quick |
|---|---|---|---|
| Power Fantasy | Crown of Ash, 5 stars, max stars | 100% | 100% |
| Power Fantasy | Nightmare: The Ashen Road, max stars | 94% | 98% |
| Balanced | Crown of Ash, 5 stars, max stars | 90% | 88% |
| Balanced | Nightmare: The Ashen Road, max stars | 77% | 85% |
| Balanced | Nightmare: Crown of Ash, max stars | 50% | 69% |

Quick runs came out where they were, so ShortRoad.HARDER stays as it is.
