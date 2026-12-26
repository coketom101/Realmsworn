# Balance before version 3.3 (2026-12-26)

Personal goals were measured before Team Ultimates, Risk it for more and the choice of the final boss were on the same
main, so the whole roster played the balance scenarios again. Every scenario: 297 champions, one run each, everything the
real game has on (`live`), the champions' own maps (`spread`). GitHub workflow "Balance re-check", runs 51900031486 (all
scenarios) and 51907177460 (the hardest Nightmare, one feature off at a time). One standard error is about 3 points.

- **before**: without the additions of 3.3 (`no_risk no_bosses no_goals no_team no_tide`)
- **now**: with them; **pair**: with a random partner (two champions on one adventure)

| Setting | Road | Before | Now | Pair | Goal |
|---|---|---|---|---|---|
| Power Fantasy | New player, 1 star | 97.6% | 97.6% | 100% | 85-98 |
| Power Fantasy | Early, 2 stars | 97.3% | 97.3% | 99.3% | 85-98 |
| Power Fantasy | Mid, 3 stars | 96.0% | 97.3% | 96.3% | 85-98 |
| Power Fantasy | Late, 5 stars | 97.0% | 96.3% | 99.3% | 80-97 |
| Power Fantasy | Nightmare 8 | 90.2% | 91.2% | 99.0% | 65-90 |
| Balanced | Normal road | 94.3% | 90.2% | 94.3% | 75-95 |
| Balanced | 5 stars | 86.2% | 90.9% | 93.3% | 70-90 |
| Balanced | Nightmare 8 | 69.0% | 65.3% | 66.7% | 55-75 |
| Balanced | Nightmare Crown (10) | 57.6% | **48.5%** | **48.5%** | 50-60 |
| Balanced | A player who does nothing | 3.4% | 1.3% | 5.7% | 0-10 |

## The hardest Nightmare on Balanced

It had lost nine points. The same runs with one thing changed (all 297 but for the last parts, 249 champions):

| Change | Runs won | Difference |
|---|---|---|
| as it was | 49.0% | |
| enemies don't answer a goal's gift (`goal_nexus=0`) | 57.0% | +8.0 |
| **they answer with 25% more Nexus instead of 50%** | **52.2%** | +3.2 |
| no personal goals | 50.2% | +1.2 |
| no Risk it | 60.2% | +11.2 |
| the road's own final boss only | 49.0% | 0 |
| no Turn the tide | 43.0% | -6.0 |
| no Team Ultimates | 48.2% | -0.8 |

- `PersonalGoals.ANSWER` nightmare_top went from 50 to 25. A gift should never make a road harder than leaving it.
- Risk it costs these bots eleven points because they take every bet while healthy. A player can say no, the page names the
  price, and on the hardest roads saying no is often right. Not changed.

## Left as they are
- Power Fantasy runs a point or more over its goals in places, and a pair more so. More enemy Nexus hardly moves that
  setting (docs/balance/after_overhaul_2026-12-22.md), and it is meant to feel powerful.
