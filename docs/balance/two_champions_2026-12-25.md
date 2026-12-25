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
