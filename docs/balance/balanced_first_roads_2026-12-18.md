# Balanced first roads for new champions (gameplay round 4, 18 Dec 2026)

## Where Balanced stood

Whole roster, 1 run each, `enemy_ai=easy bonds treasure=fit spread`, on main after PR 471:

| Scenario | Won | Target |
| --- | --- | --- |
| Ashen Road (1 star), level 30, max stars | 93.0% | 75-95 |
| Crown of Ash (5 stars), level 30, max stars | 80.1% | 70-90 |
| Nightmare Ashen Road (8), level 30, max stars | 75.6% | 55-75 |
| Hardest Nightmare (Crown, 10), max stars | 52.3% | 50-60 |
| **Ashen Road, level 1, no stars** | **35.2%** | none |

Max-star Balanced sits inside every target. The gap was a fresh champion: on the easiest road it won about one run
in three, and 25 of 287 runs ended in the very first battle. The Balanced enemies step gives 1-2 star adventures enemy
Nexus x1.25 and stats/effects x1.3. Those numbers were tuned for max-star champions, and a level-1 deck can't keep up.

## Change

A dial step may carry `tier_ramp` {tier id: level}. Its own numbers for that tier grow in with the run champion's
level: none at level 1, then a straight line to the full numbers at that level (PowerDials.ramped). Numbers from the
player's DIFFICULTY TIERS panel never ramp. The Balanced enemies step ramps `stars_1_2` to level 15.
main freezes the dials with the run champion's level (main._run_champion_level). simulate_adventure.gd uses its
`level=` argument.

## Numbers (Ashen Road, Balanced, no stars)

| Level | Before | Ramp to 20 | Ramp to 10 | **Ramp to 15** |
| --- | --- | --- | --- | --- |
| 1 | 35.2 (whole roster) | 68.8 | | **71.1 (whole roster)** |
| 5 | | 70.8 | 70.1 | not run (between the two) |
| 10 | | 88.2 | 62.5 | **81.2** |
| 15 | | | | **76.4** |
| 20 | | 77.1 | | 77.1 (full) |
| 30 | | 80.6 | | 80.6 (full) |

Every column except the whole-roster rows is sample=2 (144 champions). Ramping to 10 put the full tier on a level-10
deck, which dropped to 62.5%, below level 1. Ramping to 20 left a bump at level 10 (88%). Ramping to 15 keeps every
level between 70% and 81%. Level 1 on the whole roster: 26 of the 83 lost runs fell to the optional secret boss.
First-battle losses went from 25 to 7.

Unchanged: max-star scenarios (level 30 is past the ramp), every Nightmare tier, 3-star roads and up, and
Power Fantasy (only the Balanced enemies step ramps).
