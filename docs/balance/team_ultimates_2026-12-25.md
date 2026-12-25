# Team Ultimates: win rates with and without them (2026-12-25)

Every road was played twice by the same champions on the same maps with everything the real game has switched on: once with
Team Ultimates left out (`no_team`), once with them.

`python tools/balance_recheck.py only=<scenario> sample=4|8 cases=before:no_team,now:`

| Road | Setting | Runs each | Without | With | Change |
|---|---|---|---|---|---|
| New player, 1 star | Power Fantasy | 78 | 96.2% | 96.2% | +0.0 |
| Early, 2 stars | Power Fantasy | 78 | 96.2% | 96.2% | +0.0 |
| Mid, 3 stars | Power Fantasy | 78 | 94.9% | 96.2% | +1.3 (se 1.3) |
| Nightmare, all stars | Power Fantasy | 39 | 97.4% | 97.4% | +0.0 |
| Hardest Nightmare, all stars | Balanced | 39 | 51.3% | 53.8% | +2.6 (se 4.5) |

- No road moved by more than luck, so the enemies got no answer. The two changes are one run each.
- Not played: the late 5-star road, a normal road with all stars, the 3-star road with all stars, and Nightmare 8. An effect
  under about 5 points on the hardest road would not show in this many runs.
- The Nightmare with all stars was already over its target (65-90%) without Team Ultimates; that is not from this change.
- How often: about 1 battle in 8 that has a second champion in the deck on a normal road, 1 in 25 on a Nightmare, where fights
  are short and both champions seldom stand together. A partner needs 45 points: 60 made the move rarer and won as often.
- Why it is mild: it uses up the Ultimate, so it is a bigger Ultimate and not one more, and the partner has to stay alive.
- If a later change makes pairs common, answer with enemy Nexus (AdventureRun.HEROICS_ANSWER), not by weakening the moves.
