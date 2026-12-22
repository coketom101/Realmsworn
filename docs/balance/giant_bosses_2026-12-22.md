# Giant bosses: balance (2026-12-22)

`python tools/balance_sweep.py <road> 1 jobs=3 sample=4 enemy_ai=easy dials=power_fantasy bonds treasure=fit spread heroics [giants=sure]`:
one run for each of 72 champions, the same champions and seeds with and without. `giants=sure` puts a giant on every
road; in the game 70% of runs on 2-star roads and harder meet one.

| Road | Runs won, no giants | Runs won, always a giant | Giants beaten | Parts broken (of 3) |
| --- | --- | --- | --- | --- |
| The Undercity (3 stars), level 15, 3 stars | 84.7% | 83.3% | 86.7% | 1.3 |
| Nightmare Ashen Road, level 30, all stars | 45.8% | 44.4% | 57.1% | 1.0 |

- One run more or less won out of 72 is within noise: a giant is a different fight, not a harder road.
- A giant keeps the Nexus, deck and guard of the mid-boss it takes over; its three part powers take the place of the old
  boss's powers. Breaking a part tears half its health off the core, so aiming is never slower than it looks.
- Nothing on the player's side was changed. Levers for later, all in tools/giants_batch1.py: `share` (a part's health),
  `plating`, `tear`, `wear`, and the powers themselves.
- The Nightmare road is low with and without giants: that is the open question of the thread "Balance enemies after the
  overhaul", not of this one.
