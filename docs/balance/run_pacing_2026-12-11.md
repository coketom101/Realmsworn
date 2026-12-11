# Run pacing: Balanced check (2026-12-11)

tools/balance_loop.py only=normal_max_stars,mid_max_stars,nightmare_8 (level 30, max stars, enemy AI easy, Balanced). Power Fantasy, 1-star Thornwild, 2 runs x 48 champions: 96/96 before and after.

## Before (main 02762913)
| Scenario | Number | Value | Target | |
|---|---|---|---|---|
| Normal adventure, max stars (144 runs) | Adventures won % | 92.4 | 75-90 | OFF |
| Normal adventure, max stars (144 runs) | Average winning round | 7.2 | 7-9 | ok |
| Normal adventure, max stars (144 runs) | Won by round 3 % | 0.0 | 0-3 | ok |
| Normal adventure, max stars (144 runs) | Deck-out losses % | 0.1 | 0-5 | ok |
| 5-star adventure, max stars (96 runs) | Adventures won % | 82.3 | 70-90 | ok |
| 5-star adventure, max stars (96 runs) | Average winning round | 7.6 | 7-9 | ok |
| 5-star adventure, max stars (96 runs) | Won by round 3 % | 0.0 | 0-3 | ok |
| 5-star adventure, max stars (96 runs) | Deck-out losses % | 0.4 | 0-5 | ok |
| Nightmare 8, max stars (96 runs) | Adventures won % | 43.8 | 55-75 | OFF |
| Nightmare 8, max stars (96 runs) | Average winning round | 7.3 | 7-10 | ok |
| Nightmare 8, max stars (96 runs) | Won by round 3 % | 0.0 | 0-3 | ok |
| Nightmare 8, max stars (96 runs) | Deck-out losses % | 0.5 | 0-5 | ok |

## After (this branch)
| Scenario | Number | Value | Target | |
|---|---|---|---|---|
| Normal adventure, max stars (144 runs) | Adventures won % | 99.3 | 75-90 | OFF |
| Normal adventure, max stars (144 runs) | Average winning round | 7.3 | 7-9 | ok |
| Normal adventure, max stars (144 runs) | Won by round 3 % | 0.0 | 0-3 | ok |
| Normal adventure, max stars (144 runs) | Deck-out losses % | 0.1 | 0-5 | ok |
| 5-star adventure, max stars (96 runs) | Adventures won % | 94.8 | 70-90 | OFF |
| 5-star adventure, max stars (96 runs) | Average winning round | 7.6 | 7-9 | ok |
| 5-star adventure, max stars (96 runs) | Won by round 3 % | 0.0 | 0-3 | ok |
| 5-star adventure, max stars (96 runs) | Deck-out losses % | 0.1 | 0-5 | ok |
| Nightmare 8, max stars (96 runs) | Adventures won % | 54.2 | 55-75 | OFF |
| Nightmare 8, max stars (96 runs) | Average winning round | 7.5 | 7-10 | ok |
| Nightmare 8, max stars (96 runs) | Won by round 3 % | 0.0 | 0-3 | ok |
| Nightmare 8, max stars (96 runs) | Deck-out losses % | 0.7 | 0-5 | ok |

Gentle openings, mid-boss recovery and Regen lift the easy and middle roads above their Balanced ranges and bring Nightmare 8 almost into range. Per Thomas's rule (never nerf the player, raise enemies), the enemy side is re-tuned by the thread balancing the Ascent, Deck Bonds and boss phases on top of this change (enemy rules 8).
