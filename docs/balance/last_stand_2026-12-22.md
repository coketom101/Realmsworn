# Last stand: bot runs (2026-12-22)

Once an adventure, a battle you would lose becomes one final round (src/engine/last_stand.gd). Two questions: how often
is that round won, and what does it do to the adventures won? 40 champions, one run each, the same seeds in every row.

    python tools/balance_sweep.py <adventure> 1 sample=8 jobs=4 level=30 stars enemy_ai=easy bonds treasure=fit spread heroics <power setting> [laststand] [might=N]

Power Fantasy (the default) is `power=story enemy=weaker`, Balanced is `dials=balanced`.

## How much stronger is "powered up"?

Nightmare Ashen Road, all six stars, Power Fantasy:

| Power and damage in the final round | Last stands won |
|---|---|
| as before (x1) | 7 of 30 (23%) |
| **half again (x1.5), chosen** | **18 of 30 (60%)** |
| doubled (x2) | 21 of 30 (70%) |

On Balanced at x2 the bots won 11 of 12 on that road and 15 of 18 on the Crown of Ash, which is no gamble any more. At
x1.5 a last stand is a little better than a coin flip, and most begin with the enemy's Nexus nearly full. Bringing two
fallen allies back as well was tried on Balanced (14 of 18 on the Crown of Ash), changed nothing and was dropped.

## Adventures won

| Road | Setting | Without | With | Last stands won |
|---|---|---|---|---|
| Nightmare Ashen Road, 6 stars | Power Fantasy | 20 of 40 (50%) | 24 of 40 (60%) | 18 of 30 |
| Nightmare Ashen Road, 6 stars | Balanced | 33 of 40 (83%) | 38 of 40 (95%) | 9 of 12 |
| The Crown of Ash, 6 stars | Balanced | 37 of 40 (93%) | 37 of 40 (93%) | 13 of 19 |
| The Ashen Road, level 1, no stars | Power Fantasy | not run | 40 of 40 | 4 of 4 |

- On the default setting it helps where it should: that Nightmare was below its target (65-90%) before it.
- It costs the player nothing, so no enemy number was changed for it. On the Balanced Nightmare the with column is over
  the target. Raising those enemies while the stand is unspent was tried: Nexus and power +6/+4% gave 38 of 40 and
  +10/+10% gave 37 of 40, inside the noise of 40 runs, so it was left out. The next Balanced pass should measure with
  `laststand` on.
- 40 runs is a small sample (about 7 points either way at these rates).
- The bots play everything and attack; a person who plans the round should win more of them.
