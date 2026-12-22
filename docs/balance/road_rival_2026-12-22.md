# The road rival: how hard is the duel, and does it change a run? (2026-12-22)

Simulated players, Balanced dials, level 30, max stars, easy enemy AI, Deck Bonds, a fitting treasure, Ultimates and
Chains on (`heroics`), a rival on every road (in the game it is about half of the fitting ones). 36 champions, one run
each. Command:
`python tools/balance_sweep.py <adventure> 1 sample=8 jobs=3 level=30 stars enemy_ai=easy dials=balanced bonds treasure=fit spread heroics rival=<all|race>`

- `none`: no rival.
- `all`: a rival, and the player picks stops at random, without looking at the race.
- `race`: a rival, and the player always goes where the rival wants to go, whatever the stop is.

| Road | Case | Runs won | Duels lost | The rival's Nexus | Rounds | Elites lost |
|---|---|---|---|---|---|---|
| Undercity (3 stars) | none | 33 of 36 | - | - | - | 6 of 61 |
| | all | 32 of 36 | 8 of 41 | 71 | 7.0 | |
| | race | 29 of 36 | 7 of 40 | 36 | 6.0 | |
| Crown of Ash (5 stars) | none | 27 of 36 | - | - | - | 2 of 39 |
| | all | 28 of 36 | 14 of 43 | 80 | 7.1 | |
| | race | 24 of 36 | 13 of 41 | 44 | 5.5 | |
| Nightmare Ashen Road | none | 27 of 36 | - | - | - | 7 of 50 |
| | all | 30 of 36 | 2 of 32 | 99 | 7.7 | |
| | race | 25 of 36 | 4 of 29 | 57 | 6.2 | |

- A rival you pay no attention to leaves the runs won where they were (90 of 108 with one, 87 without): the duel costs
  some, the power, gold and rest it pays give them back.
- The duel is a real fight: harder than an elite on the 3- and 5-star roads, easier than one on the Nightmare (elites
  there grow more). On the 5-star road it is lost a third of the time, which is the most of any battle there; a revive
  gives another try. Most of it is the match-up: replayed eight times each, 10 of 20 duels were won seven or eight
  times, and one champion lost all eight.
- Racing for every single stop wins fewer runs (78 of 108). That is the road, not the rival: on the Crown the same walk
  without the duel also won 24. A player who always follows the rival passes by the rest and the battles they need. What
  racing buys is a rival with about half the Nexus, a shorter duel and 10 gold a stop.

## What was changed on the way
All on the rival's side, but for the gold.
- Their Nexus: 0.8 of the road's strongest elite down to 0.55. Little effect on who wins, but shorter duels.
- Powers and relics: at most 3 (4 on Nightmares) instead of 3 / 4 / 5; at most 4 items (they used to wear 6 or 7).
  Replays of the Crown's duels: 25% lost with everything, 24% without the items, 17% without the powers, 17% with
  neither the cards nor the items they took.
- They set their eye on elites less often (weight 4 to 2) and on healers more (1 to 2).
- You win 10 gold for getting to a stop first.

## Power Fantasy (the default setting)
On boosted power settings battles past the road's threat top get harder (src/adventure/run_pressure.gd), and a 3-star
elite there also starts with 2 more gems and hits harder. As an elite, the rival got both on top of their haul.
Replayed duels on the Crown of Ash (each four times): 48% lost, against 33% for the last boss. Without the elite's gems
and Power: 23%; also without two of their powers: 17%; without the Ultimate: 18%. So the duel is a kind of its own there
(`"rival"` in RunPressure.apply): it grows with the overflow and plays at least Normal, and no more.

Whole roads after that, 38 champions, one run each, the command above with `dials=power_fantasy`:

| Road | Case | Runs won | Duels lost | The rival's Nexus | Rounds |
|---|---|---|---|---|---|
| Crown of Ash (5 stars) | none | 34 of 38 | - | - | - |
| | all | 34 of 38 | 3 of 38 | 174 | 4.2 |
| Nightmare Ashen Road | none | 25 of 38 | - | - | - |
| | all | 26 of 38 | 1 of 28 | 220 | 4.6 |
