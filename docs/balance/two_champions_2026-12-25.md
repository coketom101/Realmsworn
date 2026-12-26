# Two champions on one adventure: how much tougher the enemies are (2026-12-25)

A pair brings two decks, two sets of star powers and two sets of relics. Every road was played by the same champions on
the same maps with everything the real game has switched on: alone, and with a second champion of the same level.

`python tools/balance_recheck.py only=<scenario> sample=6 cases=now:,<name>:pair=random+pair_nexus=<percent>+pair_power=<percent>`

52 runs a row, so a change under about 10 points on the harder roads is luck.

## Without an answer

| Road | Setting | Alone | Two | Rounds a battle, alone / two |
|---|---|---|---|---|
| Early, 2 stars | Power Fantasy | 96.2% | 100% | 5.5 / 5.3 |
| Mid, 3 stars | Power Fantasy | 98.1% | 100% | 4.8 / 4.7 |
| Late, 5 stars, all stars | Power Fantasy | 100% | 100% | 5.2 / 4.0 |
| Nightmare 8, all stars | Power Fantasy | 94.2% | 100% | 5.1 / 4.1 |
| Normal road, all stars | Balanced | 94.2% | 100% | 6.6 / 5.6 |
| Nightmare 8, all stars | Balanced | 82.7% | 94.2% | 6.3 / 5.6 |

A pair wins more and faster, most with all stars lit.

## With an answer

More Nexus alone brought the length of battles back but hardly the wins: 40% to 60% more changed little on the hardest
Nightmare, where stronger units were needed too. Your side was never made weaker.

| Road | Setting | Answer (Nexus, strength) | Two | Rounds a battle |
|---|---|---|---|---|
| Late, 5 stars, all stars | Power Fantasy | +40%, 0 | 100% | 4.9 |
| Late, 5 stars, all stars | Power Fantasy | +80%, 0 | 100% | 5.7 |
| Nightmare 8, all stars | Power Fantasy | +40%, 0 | 98.1% | 4.9 |
| Nightmare 8, all stars | Power Fantasy | +80%, 0 | 100% | 5.6 |
| Nightmare 8, all stars | Balanced | +60%, +8% | **84.6%** (alone 82.7%) | 6.3 |
| Nightmare 8, all stars | Balanced | +60%, +16% | 86.5% | 6.3 |
| Hardest Nightmare, all stars | Balanced | +60%, +8% | 82.7% (alone 51.9%) | 6.4 |
| Hardest Nightmare, all stars | Balanced | +60%, +16% | 84.6% | 6.3 |
| Hardest Nightmare, all stars | Balanced | +90%, +30% | **55.8%** (alone 51.9%) | 7.0 (alone 6.9) |
| Hardest Nightmare, all stars | Balanced | +140%, +20% | 53.8% | 7.8 |

Chosen (`PairRun.ANSWER`):

| | 1-2 stars | 3-7 stars | Nightmares | Nightmares 9 and 10 |
|---|---|---|---|---|
| Power Fantasy | +35% Nexus | +40% Nexus | +55% Nexus | as other Nightmares |
| Balanced | +35% Nexus | +50% Nexus | +60% Nexus, +8% strength | +90% Nexus, +30% strength |

## Checked on the finished version

With personal goals, Risk it and the choice of two bosses in the game, one champion wins less often on Nightmares than in
the first table. With the numbers above, two champions keep in step:

| Road | Setting | Alone | Two |
|---|---|---|---|
| Early, 2 stars | Power Fantasy | not played again | 100% |
| Late, 5 stars, all stars | Power Fantasy | 96.2% | 98.1% |
| Nightmare 8, all stars | Balanced | 67.3% | 65.4% |
| Hardest Nightmare, all stars | Balanced | 51.9% | 55.8% |

On the late road a won boss battle lasts 4.6 to 5.0 rounds for two and 5.1 alone; the first try there, +50%, was a little
long, so it became +40% (same wins). One run of 52 dragged: two defensive champions (Dorrit and Kessa-9) against a secret
boss, which the bots then lost.

## Does the synergy rating mean more wins?

Not for the bots. On the hardest Nightmare (Balanced, +40% Nexus) every champion played with one of its six best matches
won 82.7% of 52 runs, with one of its six worst 80.8%. The rating says how well two decks fit, and the game's texts say no
more than that. Bots do not build a deck towards a shared plan as a player can, so it may matter more in real play; that is
not measured (`pair=best`, `pair=worst`, `pairlog`).
