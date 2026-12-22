# Ten champions of the small regions (2026-12-22)

Bots on both sides. Small samples: read them as "clearly weak" or "clearly fine", not as exact rates.

## Nightmare Ashen Road (level 30, all stars, Story power, weaker enemies, Ultimates and Chains on)
`python tools/balance_sweep.py base:adv_nightmare_ashen_road 4 level=30 stars power=story enemy=weaker heroics spread forms only=<ids>`

| | first pass (5 runs each) | final (4 runs each) |
|---|---|---|
| Averil | 1 | 3 |
| Berengar | 5 | 4 |
| Cosimo | 4 | 4 |
| Dominy | 2 | 4 |
| Eirlys | 5 | 4 |
| Gudrun | 0 | 4 |
| Maddoc | 4 | 3 |
| Mudge | 2 | 3 |
| Osbert | 5 | 3 |
| Wendell | 1 | 4 |
| All | 29 of 50 (58%) | 36 of 40 (90%) |

The roster itself wins this road in 42 to 73% of bot runs, depending on the sample, so with every star the ten are on
the strong side. Before stars they are ordinary: The Ashen Road at level 1 was won by 9 of 10.

## What moved
- Five weak ones were lifted through their stars only (Averil, Dominy, Gudrun, Mudge, Wendell).
- Gudrun won none of her first ten runs: she broke a guard once in four rounds. Her 1-star now batters by itself every
  Round Start. Two of her abilities gave Rally when a guard broke, which a broken guard already gives; they stun all enemies now.
- Maddoc won battles in Round 1 at first: his beasts start at the bottom of the deck and one bursts out at a time.

## Against the 40 base champions (Play local rules, before the last lifts)
Dominy 78%, Averil 85%, Gudrun 78%, Cosimo 80%, Eirlys 95%, Osbert 80%, Maddoc 100%, Mudge 98%, Wendell 88%, Berengar 92%.
Other recent champions: 48 to 98%.
