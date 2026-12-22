# Perfect timing: what the enemies get for it (22 Dec 2026)

Rule (Thomas): raise the enemies, never lower the player. A tap is worth +10% (at least 1) when good and +25% (at least 2)
when perfect, on your blows and off the enemy's. The bots tap as a middling player would: 35% perfect, 40% good, 25% missed
(`timing`); `timing=0,0` never taps.

All runs on main eaa4e992 with `heroics`, Balanced, Deck Bonds, Easy AI, every run its own seeds; the two max-star rows
also carry a fitting treasure (`tools/balance_loop.py`).

| adventures won | off | taps, enemies unchanged | taps, enemies answer | on, never taps |
|---|---|---|---|---|
| Nightmare 8, max stars (96 runs) | 81.2% | 87.5% | 84.4% (Nexus +4%, power +2%, used) | 74.0% |
| | | | 72.9% (Nexus +5%, power +5%, too much) | |
| Ashen Road, level 1, no stars (96 runs) | 82.3% | | 90.6% | 82.3% |
| Ashen Road, max stars (144 runs) | 95.8% | | 97.9% | |

The table is for Balanced. On Power Fantasy (the default, `power=story enemy=weaker`) the answer is Nexus only, as the
balance pass after the overhaul found that enemy strength is what costs wins there and Nexus hardly any. 100 champions, one
Nightmare 8 run each with max stars, `bonds treasure=fit spread heroics`:

| Power Fantasy, Nightmare 8, max stars | won |
|---|---|
| off | 43% |
| taps, enemies Nexus +4% (used) | 51% |
| on, never taps, enemies Nexus +4% | 42% |

- The answer (`AdventureRun.TIMING_ANSWER`) is only in battles that started with timing on, and grows with the powers that
  count for the run like the one for Ultimates: a brand-new champion meets the same enemies as before.
- It takes back about half of what middling taps gain on the Nightmare. Someone who leaves it on and never taps has harder
  Nightmares on Balanced, and about the same ones on Power Fantasy; the game points out the off switch after five fights without a tap.
- 96 runs are good to about 8 points either way; the runs share their seeds, so the columns compare better than that.
- Most of the Balanced numbers are above their target ranges with timing off as well, and Power Fantasy's Nightmare is low. That is the wider balance work after the
  overhaul, not changed here.
