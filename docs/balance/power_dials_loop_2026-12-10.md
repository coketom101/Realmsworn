Balance loop, Balanced preset (2026-12-10, after phase 5 tuning)

Every champion at level 30 with max stars, the AI on Easy for both sides, `python tools/balance_loop.py` (scenarios and
ranges in tools/balance_targets.json; the hardest Nightmare plays every champion, the others every 2nd-4th). Power
Fantasy is not tuned here. The only number still outside its range: normal adventures won by Round 3 (3.7%), from a
few fast Nexus-damage champions (Ottoline 7, Vosk 5, Aurick 3, Dagny 3); a bigger enemy Nexus barely moves it.

| Scenario | Number | Value | Target | |
|---|---|---|---|---|
| Normal adventure, max stars (136 runs) | Adventures won % | 88.2 | 75-90 | ok |
| Normal adventure, max stars (136 runs) | Average winning round | 7.6 | 7-9 | ok |
| Normal adventure, max stars (136 runs) | Won by round 3 % | 3.7 | 0-3 | OFF |
| Normal adventure, max stars (136 runs) | Deck-out losses % | 1.5 | 0-5 | ok |
| 5-star adventure, max stars (92 runs) | Adventures won % | 87.0 | 70-90 | ok |
| 5-star adventure, max stars (92 runs) | Average winning round | 7.6 | 7-9 | ok |
| 5-star adventure, max stars (92 runs) | Won by round 3 % | 1.5 | 0-3 | ok |
| 5-star adventure, max stars (92 runs) | Deck-out losses % | 1.7 | 0-5 | ok |
| Nightmare 8, max stars (92 runs) | Adventures won % | 55.4 | 55-75 | ok |
| Nightmare 8, max stars (92 runs) | Average winning round | 7.7 | 7-10 | ok |
| Nightmare 8, max stars (92 runs) | Won by round 3 % | 1.2 | 0-3 | ok |
| Nightmare 8, max stars (92 runs) | Deck-out losses % | 1.0 | 0-5 | ok |
| Hardest Nightmare, max stars (272 runs) | Adventures won % | 57.0 | 50-60 | ok |
| Hardest Nightmare, max stars (272 runs) | Average winning round | 7.4 | 7-10 | ok |
| Hardest Nightmare, max stars (272 runs) | Won by round 3 % | 1.9 | 0-3 | ok |
| Hardest Nightmare, max stars (272 runs) | Deck-out losses % | 0.8 | 0-5 | ok |
| A player who does nothing (68 runs) | Adventures won % | 5.9 | 0-10 | ok |

Before phase 5 (same scenarios, 9 Dec): normal 72.7% won, round 6.9, 5.7% by Round 3, 7.0% deck-outs; hardest 49.2%, 5.9% by Round 3.
