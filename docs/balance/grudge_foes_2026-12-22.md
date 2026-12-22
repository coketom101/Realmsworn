# Grudge foes: how hard is a foe that comes back? (2026-12-22)

Simulated players, Balanced dials, level 30, max stars, easy enemy AI, Deck Bonds, a fitting treasure, Ultimates and
Chains on (`heroics`), a grudge foe on every map (in the game it is about half of the fitting runs). Command:
`python tools/balance_sweep.py <adventure> 1 sample=4 jobs=3 level=30 stars enemy_ai=easy dials=balanced bonds treasure=fit spread heroics grudge=<case>`

## On another road (an elite in place of a normal battle), 72 champions, one run each

| Road | Case | Runs won | Grudge battles lost | Normal elites lost (no grudge) |
|---|---|---|---|---|
| The Ashen Road (1 star) | none | 71 of 72 | - | 2 of 30 |
| | an elite, 1 win | 71 of 72 | 3 of 38 | |
| | the final boss, 3 wins | 69 of 72 | 3 of 41 | |
| Crown of Ash (5 stars) | none | 54 of 72 | - | 8 of 72 |
| | an elite, 1 win | 57 of 72 | 4 of 37 | |
| | the final boss, 3 wins | 55 of 72 | 5 of 35 | |
| Nightmare Crown | none | 22 of 72 | - | 39 of 110 |
| | the final boss, 3 wins | 25 of 72 | 3 of 27 | |

A grudge foe is lost to about as often as a normal elite of the same road, and the runs won stay within the noise of one
run per champion (a run or three either way). On the Nightmare it is easier than the elites there.

## On its own road (the final boss itself), Crown of Ash, 36 champions (`sample=8 jobs=4`)

| Case | Runs won | Final boss battles lost | Its rounds | Its Nexus |
|---|---|---|---|---|
| none | 31 of 36 | 16 | not split out | not split out |
| 1 win (one stolen power) | 31 of 36 | 16 | 7.1 | 134 |
| 3 wins (two stolen powers, +30% Nexus) | 32 of 36 | 18 | 8.3 | 174 |

Longer and a little closer, not a wall. No number was changed after these runs. The simulated players do not plan for the
stolen power, and a person who lost to this foe before knows its deck, so real results should be a little better.
