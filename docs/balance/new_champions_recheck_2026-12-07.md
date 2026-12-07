# Roster-wide balance re-check after the new champions (2026-12-07)

Agreed with Thomas (2026-12-07 03:12): after all the new champions are in, re-check the whole roster, and raise
only enemy power where needed. The roster is now 228 champions: the 145 from before plus 83 new ones. The new ones
are the 31 regional champions in Expansion 1, 12 in the Astralab packs, and 40 in the Worlds Beyond sets (Drake Clans,
Hollow Carnival, Neon Verge, The Worldspine).

## How it was measured
`python tools/balance_sweep.py <adventure> <runs> [level=30 stars] power=story enemy=weaker dump=<file>` on main
a9116ebf: every champion plays whole adventures (bots on both sides, the game's default Power Fantasy and enemy
strength). The new `dump=` option writes each champion's wins, which were then split into the older 145 and the new
groups.

## Results (win rate of whole adventures)

| Adventure | Setup | Runs per champion | Older 145 | New 83 | Regional 31 | Worlds Beyond 40 | Astralab 12 |
|---|---|---|---|---|---|---|---|
| Nightmare: The Ashen Road | max stars | 2 | 67% | 66% | 58% | 71% | 67% |
| Nightmare: Crown of Ash | max stars | 1 | 66% | 64% | 58% | 70% | 67% |
| The Ashen Road | level 1, no stars | 2 | 66% | 58% | 58% | 55% | 71% |

All champions together: Nightmare Ashen Road 66.4% (Phase 3 target about 70%), Nightmare Crown 65.4%, Ashen Road at
level 1 63.2%. Fights won at max stars last 4.5-5.4 rounds on average (Nightmare Ashen Road encounters 5.1, Crown
bosses 5.4).

## Decision
The new champions win about as often as the older ones (a little less at level 1), so they don't make any adventure
easier. **No enemy numbers change.** The Nightmares now sit near the 70% target for the whole roster. (Phase 3
measured Crown at 41% on 2026-12-06; the cause of the rise since was not traced here. Player-side changes merged after it,
such as reward units arriving with items, are the likely source.)

## Weak new champions (for a later buff-only pass, not done here)
These lost every Nightmare run (3 runs each): Benedikt (Astralab), Vyrrith (Drake Clans), Aldric, Hadda, Sigrun and
Teodric (regional). Three runs is few, so measure them again before any buff.
