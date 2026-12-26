# Personal goals: numbers and balance (25 Dec 2026)

How many of something a goal asks for comes from bot runs of all 297 champions with every star set (4 runs each on the
Undercity with one star and on the Nightmare Ashen Road with all six; 17 champions whose first count hardly ever happened
got another one and were played again). `tools/personal_goals.py --log` turns them into tools/personal_goals/numbers.json.

## Runs won

`python3 tools/balance_recheck.py sample=3`, everything the real game has on, 104 champions each, max stars.

| Road | No goals | Steady goal | Feat | Target |
|---|---|---|---|---|
| Power Fantasy, Nightmare 8 | 90.4% | 91.3% | 95.2% | 65-90 |
| Balanced, Nightmare 8 | 71.2% | 75.0% | 71.2% | 55-75 |
| Balanced, Nightmare Crown (10) | 53.8% | **67.3%** | 60.6% | 50-60 |
| the same, enemy Nexus +50% while you have the gift | 53.8% | 56.7% | 57.7% | 50-60 |
| the same, +90% | 53.8% | 52.9% | not run | 50-60 |

Nightmare 8 on Balanced was played again with 153 champions and the final numbers: 73.9% without goals, 78.4% with a
feat, 75.8% with a feat and 20% more enemy Nexus while you have the gift.

One standard error of a difference is 2 to 4 points. So on Nightmares below Power Fantasy the enemies answer the gift
with more Nexus from the moment it is yours, 20%, and 50% on Nightmares 9 and 10 (`PersonalGoals.ANSWER`, sims
`goal_nexus=` for the latter). The player's gifts were not made smaller. On Power Fantasy more Nexus wins the enemies
nothing (earlier reports), so nothing changed there although it stands a little above its target, as it did before.

## Goals reached (max stars, Nightmares)

| Goal | Power Fantasy | Balanced |
|---|---|---|
| Steady: what the champion counts | 87% | 94% |
| Steady: its tribe | 83% | 86% |
| Feat: as much in one battle | 68% | 83% |
| Feat: the tribe on the board | 92% | 96% |
| Feat: grown to so much Power | 60% | 53% |
| Feat: an elite or boss by Round N | 83% | 63% |

Champions grow less and bosses last longer below Power Fantasy, so there a champion with all six stars needs half of the
Power and has one more round.

Later (3.3): 25% on Nightmares 9 and 10, once Risk it and the choice of boss were on the same roads (release_3.3_2026-12-26.md).
