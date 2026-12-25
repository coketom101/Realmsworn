# One extra a battle: does it change who wins? (2026-12-25)

Chains, Portents and living ground now take turns along a road instead of meeting in one battle (src/adventure/spotlight.gd).
Chains were on in every battle and are now on in about one battle in five to eight, so both the player and the enemy lose
something. Simulated players with everything the real game has on, every sixth champion (52 runs a row), the same maps
before and after. Perfect timing is left out of both rows, because it is being removed from the game.

`python tools/balance_recheck.py sample=6 "cases=before:no_spotlight+no_timing+guardlog,now:no_timing+guardlog" out=<folder>`

## Runs won

| Road | Target | Before | Now |
|---|---|---|---|
| Power Fantasy: new player, 1-star road | 85-98 | 98.1% | 98.1% |
| Power Fantasy: early, 2-star road | 85-98 | 98.1% | 100.0% |
| Power Fantasy: mid, 3-star road | 85-98 | 96.2% | 96.2% |
| Power Fantasy: late, 5-star road, max stars | 80-97 | 94.2% | 94.2% |
| Power Fantasy: Nightmare 8, max stars | 65-90 | 86.5% | 84.6% |
| Balanced: normal adventure, max stars | 75-95 | 96.2% | 98.1% |
| Balanced: 5-star adventure, max stars | 70-90 | 88.5% | 84.6% |
| Balanced: Nightmare 8, max stars | 55-75 | 59.6% | 65.4% |
| Balanced: hardest Nightmare, max stars | 50-60 | 46.2% | 46.2% |
| Balanced: a player who does nothing | 0-10 | 3.8% | 3.8% |

One run is 1.9 points here, so changes of a few points are luck. Four rows sit just outside their target (the easiest roads of both levels
a little above, the hardest Nightmare a little below); they did before as well, so nothing about the
enemies was changed.

## Boss guards

Chains used to break a guard fastest. Where nobody chains the guard is 5 long (a boss) or 4 (a mid-boss) instead of 8 and 6.
Share of battles in which it broke at least once:

| Road | Mid-boss before | Mid-boss now | Final boss before | Final boss now |
|---|---|---|---|---|
| Balanced, hardest Nightmare | 82% | 81% | 69% | 72% |
| Power Fantasy, 5 stars | 89% | 88% | 67% | 71% |
| Power Fantasy, 3 stars | 88% | 92% | 83% | 82% |
| Balanced, 5 stars | 90% | 87% | 73% | 70% |
| Power Fantasy, Nightmare 8 | 84% | 85% | 61% | 67% |
| Balanced, Nightmare 8 | 84% | 85% | 79% | 81% |
| Balanced, normal road | 89% | 91% | 73% | 74% |

## Battles by their one extra (average of a run, forty seeds, every stop of the road)

| Road | Talk only | Chains | Portent | Living ground | Mission | Wild monster |
|---|---|---|---|---|---|---|
| 1 star | 6.9 | 1.3 | 0.95 | 1.0 | 0.9 | 0.75 |
| Nightmare Crown | 10.9 | 2.9 | 2.5 | 2.6 | 2.25 | 1.75 |

"Talk only" includes every boss, and the first stretch of the road.
