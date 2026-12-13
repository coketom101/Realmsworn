# Gameplay engagement, round 1: enemies that bite back (2026-12-12)

Thomas asked for an engagement rating of the gameplay out of 10, then to keep improving it until it reaches that
rating. Baseline score 6/10 (battle tension 3, difficulty curve 3.5, route and risk choices 5, battle length 6,
rewards 7.5, battle decisions 7.5, long-term goals 7.5, onboarding 7, meta progression 8, run variety 8.5).

Measured with `python tools/engagement_check.py` (new): the game's default settings (Power Fantasy dials, easy enemy
AI, Deck Bonds, a carried treasure, every champion its own seeds), five stages of a player's journey, every 16th
champion. Low % = your Nexus low point in a battle as a share of where you started it; <50/<25 = battles that took
you below half/a quarter; Hit % = gross Nexus damage taken; Choices = priority steps with two or more different
cards to play. Targets live in tools/engagement_targets.json.

## Before (main 44ccb863)
| Scenario | Stop | Battles | Won % | Round | Low % | <50 % | <25 % | Hit % | Choices |
|---|---|---|---|---|---|---|---|---|---|
| New player, 1-star road | boss | 144 |  | 7.1 | 93 | 1 | 1 | 8 | 9.4 |
| New player, 1-star road | elite | 37 |  | 8.3 | 96 | 0 | 0 | 4 | 8.8 |
| New player, 1-star road | encounter | 303 |  | 6.3 | 95 | 1 | 0 | 5 | 7.4 |
| New player, 1-star road | all | 484 | 97.2 | 6.7 | 95 | 1 | 1 | 6 | 8.1 |
| Early, 2-star road | boss | 144 |  | 7.9 | 94 | 1 | 0 | 6 | 10.9 |
| Early, 2-star road | elite | 81 |  | 6.3 | 90 | 5 | 2 | 12 | 7.3 |
| Early, 2-star road | encounter | 304 |  | 5.3 | 97 | 0 | 0 | 3 | 6.3 |
| Early, 2-star road | all | 529 | 100.0 | 6.2 | 95 | 1 | 0 | 5 | 7.7 |
| Mid, 3-star road | boss | 217 |  | 5.7 | 89 | 4 | 0 | 12 | 9.7 |
| Mid, 3-star road | elite | 104 |  | 5.6 | 96 | 0 | 0 | 4 | 9.3 |
| Mid, 3-star road | encounter | 258 |  | 4.6 | 97 | 1 | 0 | 4 | 7.2 |
| Mid, 3-star road | all | 579 | 100.0 | 5.2 | 94 | 2 | 0 | 7 | 8.5 |
| Late, 5-star road, max stars | boss | 288 |  | 4.2 | 95 | 0 | 0 | 5 | 7.4 |
| Late, 5-star road, max stars | elite | 92 |  | 3.9 | 96 | 0 | 0 | 4 | 6.3 |
| Late, 5-star road, max stars | encounter | 210 |  | 3.5 | 98 | 0 | 0 | 2 | 6.2 |
| Late, 5-star road, max stars | all | 590 | 100.0 | 3.9 | 97 | 0 | 0 | 4 | 6.8 |
| Nightmare, max stars | boss | 252 |  | 4.5 | 91 | 4 | 1 | 10 | 8.3 |
| Nightmare, max stars | elite | 94 |  | 5.0 | 83 | 12 | 4 | 19 | 8.8 |
| Nightmare, max stars | encounter | 433 |  | 4.1 | 92 | 3 | 2 | 9 | 7.3 |
| Nightmare, max stars | all | 779 | 95.8 | 4.3 | 91 | 4 | 2 | 11 | 7.8 |

## After (enemy rules 8, src/adventure/run_pressure.gd)
| Scenario | Stop | Battles | Won % | Round | Low % | <50 % | <25 % | Hit % | Choices |
|---|---|---|---|---|---|---|---|---|---|
| New player, 1-star road | boss | 143 |  | 7.6 | 80 | 9 | 5 | 22 | 10.2 |
| New player, 1-star road | elite | 37 |  | 9.0 | 92 | 3 | 3 | 11 | 9.9 |
| New player, 1-star road | encounter | 302 |  | 6.7 | 92 | 3 | 2 | 9 | 8.1 |
| New player, 1-star road | all | 482 | 90.3 | 7.1 | 88 | 5 | 3 | 13 | 8.8 |
| Early, 2-star road | boss | 144 |  | 8.8 | 89 | 3 | 1 | 13 | 12.3 |
| Early, 2-star road | elite | 82 |  | 6.7 | 81 | 11 | 6 | 21 | 8.3 |
| Early, 2-star road | encounter | 304 |  | 5.5 | 93 | 2 | 2 | 7 | 6.6 |
| Early, 2-star road | all | 530 | 98.6 | 6.6 | 90 | 4 | 2 | 10 | 8.4 |
| Mid, 3-star road | boss | 229 |  | 6.3 | 73 | 20 | 12 | 30 | 11.0 |
| Mid, 3-star road | elite | 107 |  | 5.8 | 90 | 6 | 4 | 11 | 10.1 |
| Mid, 3-star road | encounter | 258 |  | 4.9 | 95 | 2 | 1 | 6 | 8.0 |
| Mid, 3-star road | all | 594 | 90.3 | 5.6 | 85 | 10 | 6 | 16 | 9.5 |
| Late, 5-star road, max stars | boss | 306 |  | 5.4 | 76 | 17 | 13 | 27 | 10.3 |
| Late, 5-star road, max stars | elite | 93 |  | 5.5 | 79 | 16 | 11 | 24 | 10.1 |
| Late, 5-star road, max stars | encounter | 213 |  | 4.3 | 92 | 5 | 3 | 9 | 7.8 |
| Late, 5-star road, max stars | all | 612 | 91.7 | 5.0 | 82 | 13 | 9 | 20 | 9.4 |
| Nightmare, max stars | boss | 244 |  | 5.3 | 75 | 19 | 14 | 30 | 10.0 |
| Nightmare, max stars | elite | 96 |  | 5.9 | 69 | 23 | 15 | 40 | 10.8 |
| Nightmare, max stars | encounter | 421 |  | 4.5 | 80 | 15 | 10 | 23 | 8.4 |
| Nightmare, max stars | all | 761 | 76.4 | 4.9 | 77 | 17 | 12 | 27 | 9.2 |

## What changed
- Elites and bosses play at least Normal AI; encounters too once the road's first two battles are won. A boss meeting a
  run that has outgrown the threat curve (overflow 0.6+) plays Hard. The player's own higher setting still wins.
- Enemy units hit harder without lasting longer: Power x1.2 in every adventure battle (Combat side `power_mult`
  `unit_power` -> pf `power_bias`, read by Combat.base_stat for Power only).
- Past the top of AdventureRun's threat curve (8 powers held on normal roads) the enemy keeps growing: stats +30%,
  Power +50%, effects +30%, Nexus +50% per step of overflow (one step = 5 more powers), up to 1.5 steps. Nightmares
  have a softer table and add no Nexus while their opening ramp holds.
- Only when the player's side is boosted (Power Fantasy, Heroic, Mythic, or the classic levels above Normal). The
  Balanced setting is tuned for close fights by tools/balance_loop.py; with pressure its max-star normal runs fell
  from 83% to 10%, so it is left alone. Prestige runs, guided runs and battles saved before rules 8 are unchanged.

## Result
Bosses now take a real bite at every stage (low point 73-80% instead of 89-95%; under half in 9-20% of boss fights
instead of 0-4%), max-star fights last about 5 rounds instead of under 4, and normal roads are still won 90-99% of
the time. Max-star Nightmare Ashen Road went from 96% to 76%. Encounters stay light (low point 92-95%): the next round
looks at what makes plain fights matter without inflating them.

# Round 2: rewards always help (2026-12-12)

`simulate_adventure.gd rewards=skip` skips every reward. With round 1 in, max-star runs on the 5-star road won 100%
skipping every reward and 92% taking them: AdventureRun grew enemies on every power you held (Nexus 18% per power,
stats through the threat curve, and round 1's overflow), so at max stars each reward made the enemy stronger than it
made you. Now, while pressure applies, enemies grow on `RunPressure.counted_powers`: the powers the run started with
(state `start_powers`) plus every power reward offered since, taken or skipped (stats `power_offers`; shop powers and
Oath offers never count). Taking a reward can no longer make a fight harder. Balanced and old saves count as before.

| Stage | Taking rewards | Skipping every reward |
|---|---|---|
| New player, 1-star (36 runs) | 92% | 67% |
| 3-star, level 15 (144 runs) | 92% | 81% (round 1 alone: 92% vs 100%) |
| 5-star, max stars (36 runs) | 94% | 75% (round 1 alone: 92% vs 100%) |

OVER became stats 0.4, Power 0.7, effects 0.3, Nexus 0.6, Hard bosses from overflow 0.8.

## After round 2 (every 16th champion)
| Scenario | Stop | Battles | Won % | Round | Low % | <50 % | <25 % | Hit % | Choices |
|---|---|---|---|---|---|---|---|---|---|
| New player, 1-star road | boss | 143 |  | 7.6 | 80 | 9 | 5 | 22 | 10.2 |
| New player, 1-star road | elite | 37 |  | 9.0 | 92 | 3 | 3 | 11 | 9.9 |
| New player, 1-star road | encounter | 302 |  | 6.7 | 92 | 3 | 2 | 9 | 8.1 |
| New player, 1-star road | all | 482 | 90.3 | 7.1 | 88 | 5 | 3 | 13 | 8.8 |
| Early, 2-star road | boss | 144 |  | 8.7 | 90 | 3 | 1 | 12 | 12.2 |
| Early, 2-star road | elite | 82 |  | 6.7 | 81 | 11 | 6 | 21 | 8.3 |
| Early, 2-star road | encounter | 304 |  | 5.5 | 93 | 2 | 2 | 7 | 6.6 |
| Early, 2-star road | all | 530 | 98.6 | 6.5 | 91 | 4 | 2 | 10 | 8.4 |
| Mid, 3-star road | boss | 229 |  | 6.2 | 74 | 18 | 11 | 29 | 10.6 |
| Mid, 3-star road | elite | 107 |  | 5.6 | 91 | 5 | 2 | 10 | 9.4 |
| Mid, 3-star road | encounter | 258 |  | 4.9 | 94 | 3 | 1 | 6 | 8.0 |
| Mid, 3-star road | all | 594 | 88.9 | 5.5 | 86 | 9 | 5 | 16 | 9.2 |
| Late, 5-star road, max stars | boss | 317 |  | 5.4 | 72 | 24 | 16 | 32 | 10.2 |
| Late, 5-star road, max stars | elite | 99 |  | 5.6 | 71 | 26 | 18 | 33 | 11.2 |
| Late, 5-star road, max stars | encounter | 213 |  | 4.3 | 92 | 5 | 2 | 9 | 7.9 |
| Late, 5-star road, max stars | all | 629 | 86.1 | 5.0 | 78 | 18 | 12 | 24 | 9.6 |
| Nightmare, max stars | boss | 241 |  | 5.3 | 76 | 18 | 12 | 27 | 9.9 |
| Nightmare, max stars | elite | 100 |  | 6.0 | 68 | 24 | 18 | 40 | 11.9 |
| Nightmare, max stars | encounter | 417 |  | 4.5 | 81 | 13 | 9 | 22 | 8.3 |
| Nightmare, max stars | all | 758 | 76.4 | 4.9 | 78 | 16 | 11 | 26 | 9.3 |

# Round 3: plain fights come out faster (2026-12-12)

The probe now also prints `entry`: the run's Nexus when a battle starts, as a share of its maximum. After rounds 1-2 you
started 91-99% of battles at nearly full health, and plain encounters cost about 5-8% of your Nexus. Harder-hitting
units barely touched them (encounter Power x3 moved the low point only from 93% to 90% on two champions): the enemy
simply came out too slowly to threaten. One extra starting mana gem in encounters after the road's first two wins
(two past the threat top, RunPressure.ENCOUNTER_GEMS) moved the new player's encounters from 92% to 86% low point and
max-star encounters from 94% to 85%, with wins still 83-99% on normal roads.

## After round 3 (every 16th champion)
| Scenario | Stop | Battles | Won % | Round | Low % | <50 % | <25 % | Hit % | Choices |
|---|---|---|---|---|---|---|---|---|---|
| New player, 1-star road | boss | 138 |  | 7.6 | 81 | 9 | 4 | 22 | 10.2 |
| New player, 1-star road | elite | 33 |  | 8.9 | 93 | 0 | 0 | 10 | 10.0 |
| New player, 1-star road | encounter | 299 |  | 6.7 | 86 | 7 | 3 | 15 | 8.1 |
| New player, 1-star road | all | 470 | 87.5 | 7.1 | 85 | 7 | 3 | 17 | 8.8 |
| Early, 2-star road | boss | 145 |  | 8.7 | 89 | 3 | 2 | 12 | 12.2 |
| Early, 2-star road | elite | 82 |  | 6.7 | 81 | 11 | 6 | 21 | 8.3 |
| Early, 2-star road | encounter | 305 |  | 5.7 | 91 | 3 | 2 | 10 | 7.0 |
| Early, 2-star road | all | 532 | 98.6 | 6.7 | 89 | 4 | 3 | 12 | 8.6 |
| Mid, 3-star road | boss | 229 |  | 6.2 | 74 | 18 | 11 | 29 | 10.6 |
| Mid, 3-star road | elite | 106 |  | 5.5 | 91 | 5 | 3 | 10 | 9.4 |
| Mid, 3-star road | encounter | 259 |  | 4.9 | 93 | 4 | 1 | 7 | 8.0 |
| Mid, 3-star road | all | 594 | 90.3 | 5.5 | 86 | 10 | 5 | 16 | 9.2 |
| Late, 5-star road, max stars | boss | 311 |  | 5.3 | 72 | 23 | 15 | 31 | 9.9 |
| Late, 5-star road, max stars | elite | 95 |  | 5.7 | 76 | 22 | 14 | 28 | 11.2 |
| Late, 5-star road, max stars | encounter | 219 |  | 4.5 | 85 | 11 | 7 | 16 | 8.1 |
| Late, 5-star road, max stars | all | 625 | 83.3 | 5.1 | 77 | 19 | 12 | 25 | 9.5 |
| Nightmare, max stars | boss | 243 |  | 5.3 | 76 | 17 | 12 | 27 | 9.8 |
| Nightmare, max stars | elite | 100 |  | 5.5 | 67 | 26 | 20 | 42 | 10.1 |
| Nightmare, max stars | encounter | 420 |  | 4.4 | 77 | 16 | 10 | 26 | 8.2 |
| Nightmare, max stars | all | 763 | 79.2 | 4.8 | 75 | 18 | 12 | 29 | 8.9 |

## Round 4: no champion left behind

Under rules 8 the whole roster won 90.1% of runs on the 3-star road (Undercity, level 15, 3 stars, 2 runs each), but the
spread widened: the ten weakest (Calliope, Ulla, Kethra, Haru, Aldwin, Juno, Kyo, Hulda, Merrit, Sorrel) won 37/80 runs
(46%) against 76/80 (95%) before rules 8, nearly all lost at the final boss.

- **Second wind** (src/adventure/run_pressure.gd `second_wind`): a battle retried with a revive is fought without the
  pressure (no AI floor, Power bias, overflow or extra gems) and from at least half your Nexus (SECOND_WIND_NEXUS).
  The first try keeps its bite and the loss still costs the revive. The ten: 46% -> 74%. Whole roster: 95.6% (549/574).
- **Buffs** (tools/champion_buffs_list.py, buffs only): Ulla (sturdier forms and bears, level-ups 4/9, her Round Start
  also grants +1|+2 from level 1, Snow Hare and Barrow Keeper Slumber), Calliope (forms +1, level-ups 3/8, puts a random
  enemy to Sleep when summoned, Last Lullaby costs 4, Hall of Puppets 7|8), Sorrel (forms and three units +1 Health,
  level-ups 2/5). 16 runs each: Ulla 10/16 (12/16 before rules 8), Calliope 11/16 (14/16), Sorrel 15/16.

After round 4 (every 16th champion, tools/engagement_check.py):

| Scenario | Stop | Battles | Won % | Round | Low % | <50 % | <25 % | Hit % | Choices |
|---|---|---|---|---|---|---|---|---|---|
| New player, 1-star road | boss | 138 |  | 7.6 | 81 | 9 | 4 | 22 | 10.2 |
| New player, 1-star road | elite | 33 |  | 8.9 | 93 | 0 | 0 | 10 | 10.0 |
| New player, 1-star road | encounter | 299 |  | 6.7 | 86 | 7 | 3 | 15 | 8.1 |
| New player, 1-star road | all | 470 | 87.5 | 7.1 | 85 | 7 | 3 | 17 | 8.8 |
| Early, 2-star road | boss | 145 |  | 8.7 | 90 | 2 | 1 | 12 | 12.3 |
| Early, 2-star road | elite | 82 |  | 6.6 | 82 | 9 | 6 | 20 | 8.1 |
| Early, 2-star road | encounter | 305 |  | 5.7 | 91 | 3 | 2 | 10 | 7.0 |
| Early, 2-star road | all | 532 | 100.0 | 6.7 | 89 | 3 | 2 | 12 | 8.6 |
| Mid, 3-star road | boss | 229 |  | 6.3 | 77 | 15 | 8 | 26 | 10.8 |
| Mid, 3-star road | elite | 106 |  | 5.6 | 91 | 5 | 3 | 10 | 9.4 |
| Mid, 3-star road | encounter | 259 |  | 4.9 | 93 | 4 | 1 | 7 | 8.0 |
| Mid, 3-star road | all | 594 | 98.6 | 5.5 | 87 | 8 | 4 | 15 | 9.3 |
| Late, 5-star road, max stars | boss | 318 |  | 5.2 | 77 | 17 | 12 | 26 | 9.7 |
| Late, 5-star road, max stars | elite | 93 |  | 5.6 | 79 | 19 | 9 | 25 | 11.1 |
| Late, 5-star road, max stars | encounter | 224 |  | 4.5 | 86 | 9 | 5 | 15 | 8.3 |
| Late, 5-star road, max stars | all | 635 | 97.2 | 5.0 | 81 | 15 | 9 | 22 | 9.4 |
| Nightmare, max stars | boss | 258 |  | 5.3 | 78 | 15 | 10 | 25 | 9.9 |
| Nightmare, max stars | elite | 109 |  | 5.7 | 70 | 21 | 14 | 39 | 10.3 |
| Nightmare, max stars | encounter | 437 |  | 4.5 | 78 | 15 | 9 | 25 | 8.3 |
| Nightmare, max stars | all | 804 | 84.7 | 4.9 | 77 | 16 | 10 | 27 | 9.1 |

## Round 5: bosses on the early roads and in Nightmares

After round 4 the 2-star road's boss fights ran 8.7 rounds and your Nexus never fell below 90% (the boss came out too
slowly; the Power bias barely reached you), and Nightmare fights ended in 4.9 rounds with the boss taking you under
half in only 15% of fights.

- **Boss gems** (RunPressure.BOSS_GEMS): a boss on a 2-star road or harder, in a run still under the threat top,
  starts with one more mana gem. Not on the 1-star road: there it dropped a new player's runs won from 88% to 79%.
- **Nightmares** (NIGHTMARE_OVER): overflow Power 0.25 -> 0.5 and Nexus 0.3 -> 0.6 (longer fights), and a boss Power
  bias of 1.25 on top of the normal 1.2 (`boss_bias`; 1.35 moved the low point no further and lost more runs).

| Stage | Boss low point before -> after | Boss fights under half | Runs won |
|---|---|---|---|
| 2-star road | 90% -> 81% | 2% -> 13% | 100% -> 98.6% |
| 3-star road | 77% -> 72% | 15% -> 19% | 98.6% -> 95.8% |
| Nightmare, max stars | 78% -> 70% | 15% -> 26% | 84.7% -> 77.8% (fights 4.9 -> 5.1 rounds) |

The 1-star and 5-star roads are unchanged. Full probe after round 5:

| Scenario | Stop | Battles | Won % | Round | Low % | <50 % | <25 % | Hit % | Choices |
|---|---|---|---|---|---|---|---|---|---|
| New player, 1-star road | boss | 138 |  | 7.6 | 81 | 9 | 4 | 22 | 10.2 |
| New player, 1-star road | elite | 33 |  | 8.9 | 93 | 0 | 0 | 10 | 10.0 |
| New player, 1-star road | encounter | 299 |  | 6.7 | 86 | 7 | 3 | 15 | 8.1 |
| New player, 1-star road | all | 470 | 87.5 | 7.1 | 85 | 7 | 3 | 17 | 8.8 |
| Early, 2-star road | boss | 147 |  | 8.8 | 81 | 13 | 3 | 21 | 12.0 |
| Early, 2-star road | elite | 83 |  | 6.5 | 81 | 10 | 7 | 21 | 8.1 |
| Early, 2-star road | encounter | 303 |  | 5.7 | 91 | 3 | 2 | 10 | 7.0 |
| Early, 2-star road | all | 533 | 98.6 | 6.7 | 87 | 7 | 3 | 15 | 8.5 |
| Mid, 3-star road | boss | 232 |  | 6.3 | 72 | 19 | 13 | 32 | 11.2 |
| Mid, 3-star road | elite | 106 |  | 5.5 | 92 | 3 | 1 | 8 | 9.3 |
| Mid, 3-star road | encounter | 259 |  | 4.9 | 93 | 4 | 2 | 7 | 8.0 |
| Mid, 3-star road | all | 597 | 95.8 | 5.6 | 85 | 9 | 6 | 17 | 9.5 |
| Late, 5-star road, max stars | boss | 318 |  | 5.2 | 77 | 17 | 12 | 26 | 9.7 |
| Late, 5-star road, max stars | elite | 93 |  | 5.6 | 79 | 19 | 9 | 25 | 11.1 |
| Late, 5-star road, max stars | encounter | 224 |  | 4.5 | 86 | 9 | 5 | 15 | 8.3 |
| Late, 5-star road, max stars | all | 635 | 97.2 | 5.0 | 81 | 15 | 9 | 22 | 9.4 |
| Nightmare, max stars | boss | 265 |  | 5.5 | 70 | 26 | 17 | 35 | 10.2 |
| Nightmare, max stars | elite | 101 |  | 5.7 | 66 | 27 | 19 | 43 | 10.6 |
| Nightmare, max stars | encounter | 442 |  | 4.7 | 75 | 19 | 12 | 30 | 8.7 |
| Nightmare, max stars | all | 808 | 77.8 | 5.1 | 72 | 23 | 15 | 33 | 9.4 |

## Round 6: route choices and plain fights on harder roads

**Do routes matter?** `simulate_adventure.gd route=safe|greedy|smart` walks the map by stop type instead of at random
(safe: healers and shops first, elites last; greedy: elites, treasure and powers first, healers last). Every 4th
champion, default settings:

| Road | Route | Runs won | Powers at the boss | Boss low point | Boss fights under half | Entry Nexus |
|---|---|---|---|---|---|---|
| 3-star | safe | 95.8% | 6.6 | 66% | 27% | 98% |
| 3-star | greedy | 94.4% | 9.3 | 73% | 20% | 92% |
| 5-star | safe | 97.2% | 13.0 | 75% | 20% | 97% |
| 5-star | greedy | 97.2% | 15.9 | 81% | 16% | 91% |

Both routes win about as often, but they play differently: the elite road arrives tired with about three more powers
and an easier boss, the safe road arrives fresh and meets a harder boss. The choice is a real trade-off; no change.

**Plain fights on 3-star and 5-star roads** (RunPressure.ROAD_ENCOUNTER): after the road's first wins their enemies
start with one more mana gem (not on 1-2 star roads or in Nightmares). 3-star encounter low point 93% -> 92%, 5-star
86% -> 83%. A Power bias of 1.1 and 20% more enemy Nexus were tried first and changed nothing but fight length.

## Round 7: Nightmares checked over the whole roster

Round 5 was tuned on every 16th champion (Nightmare Ashen Road at max stars: 78% of runs won). Over all 287 champions
(one run each) it was 66.6%, against 76.3% before round 5: the losses moved to the mid-boss. Whole-roster sweeps of
NIGHTMARE_OVER (power / nexus / boss_bias):

| Setting | Runs won |
|---|---|
| Before round 5: 0.25 / 0.3 / none | 76.3% |
| Round 5: 0.5 / 0.6 / 1.25 | 66.6% |
| 0.35 / 0.6 / 1.1 | 68.6% |
| 0.35 / 0.3 / 1.25 | 70.7% |
| **Kept: 0.25 / 0.45 / 1.1** | **71.8%** (boss fights 5.7 rounds) |

Lesson: sample=16 probes favour strong champions on the hardest road; check Nightmare changes over the whole roster.

## Round 8: whole-roster checks of the other roads

| Road (default settings) | Before rules 8 | Now |
|---|---|---|
| 5-star road, max stars (Crown of Ash, level 30) | | 96.5% of runs won |
| 1-star road, level 1 (Ashen Road), before this round | 99.0% | 77.4% |
| 1-star road, level 1, after this round | 99.0% | **90.6%** |

A new player's first road lost most of its runs in plain fights: a level-1 champion has no revive, so second wind
never helps. On roads under 2 stars (RunPressure.first_road, not Nightmares) plain fights now keep the player's AI
level and get no extra gems; their Power bias and the boss's AI floor stay. Its encounter low point is back to 95%
(the new-player target now allows up to 96% there, and bosses under half from 8%), the boss still takes you to 79%.

## Round 9: battle variety

`simulate_adventure.gd variety` counts, per stop type, the battles against an enemy (foe or enemy deck) already met
earlier in the same run, and the enemy personalities met. On the 3-star road (every 8th champion) 11 of 118 boss
fights (9%) were a repeat: Undercity's extra mid-boss (the Valve Master) plays the final boss's own deck, Rift Below's
Rift Herald the same, and the mid-boss pools (src/adventure/run_pacing.gd) could bring the secret boss's deck.
Encounters repeated in about 3% of fights and personalities were well mixed (aggressive, control, midrange, combo,
defensive, equipment, landmark), so only bosses needed a change.

RunPacing.cast now keeps every mid-boss off the enemies of the run's final and secret bosses and of the mid-bosses
before it (RunPacing.enemy_of), choosing from the pool's other bosses. Boss repeats: 11/118 -> 0/119. Runs won and
the probe numbers are unchanged within noise (3-star road 94.4%).

## Round 10: long-term goals

`python tools/progression_pace.py [runs=150] [players=200] [focus=1|3] [old]` plays fresh profiles through the real
content (level track, star prices, run rewards and first wins, Journey legs, Ascent first clears, Weekly Cache,
prestige tiers) with a simple player (hardest road its stars allow, Nightmares at 6 stars and level 30, win chances
from the whole-roster sweeps) and tags each run with the new things it brought.

Runs to each goal, one champion played (median of 200 players):

| Goal | Run |
|---|---|
| Stars 1 / 3 / 6 | 1 / 2 / 7 |
| Level 10 / 20 / 30 / 40 / 50 | 3 / 8 / 14 / 23 / 34 |
| Journey legs 1-4 | 1, 2, 3, 6 |
| Ascent 5 / 10 / 20 | 6 / 12 / 44 |
| Prestige Bronze / Silver / Gold / Diamond | 7 / 15 / 24 / 35 |

The road is quick to the stars and then long through prestige. The holes were the level track (22 of 49 levels gave
nothing: 11, 13, 17, 19, 22-23, 26-29, 31, 34, 36-37, 39, 41-43, 46-49) and a champion at level 50 with Diamond,
which had nothing left at all.

Longest dry spell (runs in a row with nothing new):

| | One champion | Three in turn |
|---|---|---|
| Before | median 4, worst 18 | median 7, worst 15 |
| After | median 2, worst 4 | median 2, worst 5 |

Changes: the 22 empty levels pay currencies once (gemstones and stardust 20 / 30 / 40 by band, wild fragments
2-3 from level 26, a nova crystal at 29, 39 and 49, a Pet Treat at 13 and 23), old saves are paid once for levels
already passed, and XP past level 50 fills Mastery ranks (every 2000 XP: 40 gemstones, 40 stardust, 4 wild
fragments, a nova crystal every fifth rank), about one per won late-road run. No battle power changes: currencies feed
relic levels, treasures, Marks, bonus stars and prestige prices.

## Round 11: route choices

Undercity (3-star road), level 15, 3 stars, every 8th champion, `route=safe|greedy|smart`:

| | Elite route won | Safe route won | Elite fight costs | Boss costs (elite / safe) |
|---|---|---|---|---|
| Before | 93.8% | 100% | 2.2 Nexus | 4.1 / 7.1 |
| After | 95.8% | 97.9% | 3.2 Nexus (5 elite battles lost) | 3.8 / 7.8 (7 / 20 boss battles lost) |

Before, elites were no harder than plain fights (plain fights get gems after the road's second win, elites got none)
and each elite's power offer grew the enemy for the rest of the road, so taking elites was a trap. Now an elite on a
3-star road or harder starts with 2 more gems and Power bias 1.35, its power offer counts half toward the enemy's
growth, and normal-road bosses carry a small extra bias (1.12) so the safe route meets the hardest boss. On the
5-star road (max stars) the elite route now wins more than the safe one (92.7% vs 89.6%). The 2-star road was left
alone: its elites already cost a level-8 champion 6.4 Nexus, and the extras made it 9.1 with twice the elite losses.
Nightmares are unchanged. The full engagement check is level with main (same targets off by a point as before).

## Round 12: unlocks that are felt

Before, a new profile opened 19 base champions at the start, 9 more at one win, then about 380 at its second win (every
Expansion 1, Worlds Beyond, Astralab, Hellbreak, Forgotten and Void War champion) and nothing after; the results page
never said a win had opened anything. Now:

- The results page names what the run unlocked (UNLOCKED) and what the next wins open (NEXT, "Win 1 more adventure to
  unlock ...").
- Thomas chose to spread the packs over the first ~15 wins: from win 3 to win 16 every win opens one region or set
  (assets/unlocks/unlock_ladder.json). Profiles that had already won 2 adventures keep everything.

Opening rounds (full engagement check, every battle): your side had nothing it could play in round 1 in 3-7% of
battles and in round 2 in none, so early rounds that feel slow are pacing (banners, passes), not empty hands; that is
the game feel thread's area.

## Round 13: a play in round 1

| Road | Nothing to play in round 1 (before) | After |
|---|---|---|
| New player, 1 star | 34% | 3% |
| Early, 2 stars | 35% | 4% |
| 3 stars and up | 0-4% | 1-3% |

Low-star champions have one mana in round 1 and their 20-card starting decks hold 3-6 one-cost cards, so a third of
openings had nothing to do (the 2-star power's extra gem is why higher stars did not). Under the boosted presets your
opening hand now swaps its costliest card for the first one-mana unit, landmark or untargeted spell from the top of
the deck when it has none (enemy rules 9; Balanced untouched). Win rates and Nexus numbers moved within sample noise.

## Round 14: late fights a little longer

Max-star runs on the 5-star road ended fights in 4.8 rounds on average (target 5-8) and won every probe run. Past the
threat top their enemies now grow Nexus a bit faster (RunPressure.OVER nexus 0.6 -> 1.0). Crown of Ash, every 4th
champion: 5.1 rounds, 95.8% won, 9.7 choices a battle (was 9.0). Whole roster (287 champions, one run each): 94.8% won,
boss fights 5.8 rounds, elites 6.0, encounters 4.9. More enemy Power was tried in earlier rounds and only made fights
shorter; Nexus alone adds about a third of a round without sponge fights because the overflow only starts past the
threat top.

## Round 15: goals within reach

The results page now also lists up to two quests or achievements the run moved that are at least half done (ALMOST,
"Win 5 battles: 4 / 5"), next to the quests it finished. With the UNLOCKED/NEXT rows (round 12) and Mastery
(round 10), every run ends naming something the next run gets you.

## Round 17: 2-star bosses bite

| Frostmere (2 stars, level 8) | Boss low point | Boss under half | Won |
|---|---|---|---|
| Before | 84% | 9% | 100% (probe), 97.9% (whole roster) |
| After (+1 boss gem) | 78% | 16% | 97.2% (probe), 97.6% (whole roster) |

A Power bias of 1.15 on these bosses was tried first and moved nothing, the same as in earlier rounds: an extra mana
gem brings the boss's threats out a round sooner, which is what makes it bite. The 1-star road is left alone.

## Round 18: Nightmare bosses bite

| Nightmare Ashen Road, max stars | Boss low point | Boss under half | Won |
|---|---|---|---|
| Before | 76% | 19% | 79.2% probe / 71.8% whole roster |
| After (+1 boss gem after the ramp, boss bias 1.25) | 72% | 24% | 81.9% probe / 72.5% whole roster |

The extra gem alone moved the low point two points; with the bigger bias the boss fights are where Nightmare runs are
decided again, without fewer runs won. The 5-star road was re-checked over the whole roster (94.8% won): no change.

## Round 19: smarter plain fights

| Undercity (3 stars, level 15) | Encounter rounds | Low point | Choices | Won by round 3 | Runs won |
|---|---|---|---|---|---|
| Before (Normal AI) | 4.9 probe / 4.7 whole roster | 93% | 8.1 | 36% | 95.1% whole roster |
| After (Hard AI) | 5.2 probe / 5.0 whole roster | 91% | 8.8 | 33% | 94.8% whole roster |
| Frostmere (2 stars, level 8), before | 5.5 probe / 5.5 whole roster | 92% | 6.5 | 20% | 97.6% whole roster |
| Frostmere, after | 5.8 probe / 5.8 whole roster | 90% | 6.9 | 19% | 96.5% whole roster |

Plain fights on 3-star roads were the softest part of a run: more Nexus, Power or gems had only made them a little
longer or shorter (rounds 6 and 14). An enemy that plays well does both: it blocks and trades, so fights last longer
and ask more of your turns, and it hits harder without a stat change. Encounters after a road's first two wins now
play Hard AI on 2-star roads and harder, until the run is past the threat top (5-star road at max stars), where
overflow already grows them; Hard there took 5 more of 72 probe runs and made fights no longer. Nightmares and the
1-star road are unchanged.

## Round 20: elites open with a move

| Frostmere (2 stars, level 8) elites | Enemy did nothing in round 1 | Low point (probe) | Rounds (whole roster) | Nexus lost (whole roster) | Runs won (whole roster) |
|---|---|---|---|---|---|
| Before | 52% | 83% | 6.9 | 4.7 | 96.5% |
| Round-1 play swap only | 37% | 83% | | | |
| Swap + 1 gem, no Power bias | 6% | 79% | 7.1 | 5.6 | 95.1% |

A third of 2-star elite decks hold no card one mana can play, so the hard fight of the stretch often opened on an
empty table. Elites and bosses now get the same round-1 play swap as you (enemy rules 10), and 2-star elites start
with one more gem in place of their 1.2 Power bias (with both, the probe lost 7 more runs of 72). Bosses already
played in round 1 in 99% of fights; plain fights keep their gentle openings. Undercity (3 stars, level 15), whole
roster: 94.8% -> 94.4% won.

Plain fights get the swap too (their smaller gentle hands stay): the enemy did nothing in round 1 of 48% of the 1-star
road's plain fights, now 25% (the rest have no one-mana play in their deck), 2-star 25% -> 17%, 1-star bosses 37% -> 11%.
Ashen Road at level 1, whole roster: 90.6% of runs won, the same as before.

## Round 21: battle trials carry risk

| Probe (every 4th champion) | No trials | Every trial (before) | Every trial (after) |
|---|---|---|---|
| Frostmere (2 stars) runs won | 93.1% | 94.4% | 88.9% |
| Undercity (3 stars) runs won | 90.3% | 93.1% | 90.3% |
| Undercity elites under half | 6% | | 12% |

A battle trial (an optional harder fight for 30/50 gold) added one enemy power. Taking every trial won as many runs as
taking none, or more, because the gold bought power, so the risk choice cost nothing. A trial's enemy now also starts
with one more gem and 15% more Power (enemy rules 11). Taking them is now a real trade: Nexus and some runs for gold.
Runs that skip trials are unchanged. The sim takes every trial with `trials`.

## Round 23: gold that matters to the end

| Probe | Shops: wares affordable | Gold entering the final boss (median) | Runs won without / with blessings |
|---|---|---|---|
| Frostmere (2 stars) | 3.4 of 7.0 | | 93.1% / 95.8% |
| Undercity (3 stars) | 4.2 of 7.3 | 85 | 90.3% / 93.1% |
| Crown of Ash (5 stars) | 4.4 of 7.4 | 82 | 98.6% / 97.2% |

Shops are a real choice (about half of what they show is affordable), but gold earned after the last shop had no use,
and the stop before most final bosses is a healer. A healer now also sells one blessing: 4 more max Nexus, healed at
once, for 40 + 10 gold per star of the road. Gold kept to the end still buys something, and a healer mid-road weighs
a shop's wares against a sturdier Nexus.


## Round 24: every reward helps

A sim that skipped every reward won more runs than one that took them (Frostmere 98.6% vs 93.1%). Skipping one reward
kind at a time (sim flag `skipkind=`, 72-144 runs per probe) found two causes:

| Probe, runs won | Take all | Skip all | Skip cards | Skip supports | Skip items | Skip powers |
|---|---|---|---|---|---|---|
| Frostmere (2 stars), before | 93.1% | 98.6% | 95.8% | 95.8% (with items) | | 95.8% |
| Undercity (3 stars), before | 90.3% | 91.7% | 94.4% | 98.6% | 91.7% | 84.7% |

1. The enemy Nexus grew 6% for every support champion held and 2% for every card item in the deck. A run gains 16-38
   items (card rewards bring two copies with an item each), so taking them grew the enemy 30-75% on roads below the cap.
   Now (enemy rules 12, boosted presets) that growth comes with wins, at the pace a run that takes them gathers them
   (RunPressure.SUPPORTS_PER_WIN, ITEMS_PER_WIN by road), plus what the run started with.
2. Champion's Call (level 15) and the other "draw a champion" effects took the first champion card in the deck, and a
   support champion in hand stopped the draw: a support crowded your own champion out. Adventure battles now name the
   run's champion (and duo partner) as the side's lead, and those draws pick it first (Combat "lead", is_lead).

Fix 2 made every 3-star road fight easier with the same enemy Nexus (Nexus lost: encounters 2.6 -> 1.6, elites
4.8 -> 3.0), so 3- and 4-star roads give the enemy back that bite: bosses take the 2-star road's extra gem, encounter
and elite enemies hit 60% harder (LEAD_BIAS; Health untouched) and elites start with one more gem; Nightmare bosses
one more gem after the ramp.

| Probe, after | Take all | Skip all | Main (take all) |
|---|---|---|---|
| Frostmere (2 stars) | 94.4% | 91.0% | 93.1% |
| Undercity (3 stars) | 93.1% | 83.3% | 90.3% |
| Crown of Ash (5 stars) | 97.2% | | 98.6% |
| Nightmare Ashen Road | 83.3% | | 81.9% |

Taking rewards now wins clearly more runs than skipping them, and the roads keep main's tension (Undercity lowest
Nexus over all fights 84% vs 82%, Nightmare bosses 74% vs 72%).

## Round 25: Nightmares keep their bite

Round 24's fix (your champion drawn before a support) lifted the whole roster's max-star Nightmare Ashen Road from
72.5% to 80.8% of runs won. Once a Nightmare's opening ramp is over, its enemies now hit harder (enemy rules 13,
RunPressure.NIGHTMARE_LEAD_BIAS: encounter and elite Power x1.3, bosses x1.15; Health untouched).
Whole roster (287 champions, one run each): 70.7% won.

## Round 26: longer fights at the top

Past the threat top, max-star fights ended in 5.0 rounds on the 5-star road and 4.6 in Nightmares (target 5-8). Under
enemy rules 14 the enemy Nexus there grows faster with overflow (RunPressure.LONGER_NEXUS: normal 1.0 -> 1.5,
Nightmare 0.45 -> 1.3), and Nightmare encounter/elite Power bias eases from x1.3 to x1.2.

| | Before | After |
|---|---|---|
| Probe Crown of Ash rounds / runs won | 5.0 / 97.2% | 5.3 / 97.2% |
| Probe Nightmare rounds / boss low | 4.6 / 71% | 5.1 / 70% |
| Whole roster Nightmare runs won | 70.7% | 70.7% |
| Whole roster Nightmare rounds (boss / encounter) | 5.4 / 4.8 | 6.1 / 5.2 |

The 5-star road's whole roster had risen to 97.2% of runs won (94.8% before round 24, bosses costing 4.7 Nexus), so
from rules 14 roads of 5 stars and more also give encounter and elite enemies the 3-star road's harder hits
(LEAD_BIAS, elites one more gem): probe Crown of Ash 91.7% won with every late target in band, whole roster 92.0%.

## Round 27: the Ascent climb, and a sim fix

The sim picked the last option of every event, and a wayfarer event on the 7-star Blood Pits road ("a second
reading") locks its last option behind a flag: the run stalled there, so Blood Pits read 50% won. The sim now takes
the last option it can pick; Blood Pits at level 50 with max stars wins 91.7% (every 4th champion).

The Ascent climb (every 4th champion, max stars, each level on the road where it counts):

| Level | Road | Level 30 | Level 50 |
|---|---|---|---|
| A0 | Nightmare Ashen Road | 70.7% (whole roster) | 86% |
| A5 | Undercity (3 stars) | 94% | |
| A10 | Crown of Ash (5 stars) | 69% | 83% |
| A15 | Blood Pits (7 stars) | | 67% |
| A16 | Nightmare Ashen Road | | 33% |
| A20 | Nightmare Ashen Road | 8% | 17% |

Under Power Fantasy the climb used to be near 100% on its 3- and 5-star roads (December 11 balance pass); with the
engagement rounds every stretch now has teeth. The step at A16 is where Nightmares start to count (Thomas's chosen
roads), so it stays.

## Round 28: a quicker first road

On a new player's first road (level 1, the 1-star Ashen Road) a level-1 deck needed 7.5 rounds for a boss and 8.8 for
an elite, with 37% / 49% of those fights going 8+ rounds: the first hour dragged. Under enemy rules 15 their enemies
have a fifth less Nexus (RunPressure.FIRST_ROAD_NEXUS) and hit a little harder (FIRST_ROAD_BIAS boss x1.1, elite
x1.25), so the danger stays. A boss Power bias of 1.25 cost the whole roster 3 points of runs won, so it is 1.1.

| Whole roster, level 1 | Before | After |
|---|---|---|
| Runs won | 91.3% | 90.9% |
| Boss fights: rounds / 8+ rounds | 7.5 / 37% | 7.1 / 31% |
| Elite fights: rounds / 8+ rounds | 8.8 / 49% | 8.2 / 36% |
| Probe boss low point | 80.1% | 81.1% |

Half the road's losses come at the optional hidden boss (the secret branch that replaces the final boss; its preview
shows the enemy, and it pays an epic relic and a legendary power). It stays a real risk.

## Balanced stays untouched (enemy rules 16)

Round 24's your-champion-first draws also reached the Balanced preset, which is tuned on its own (tools/balance_loop.py):
its hardest Nightmare went from 55.1% to 64.1% of runs won (target 50-60). From enemy rules 16 the lead applies only
to boosted player power (Power Fantasy and up, RunPressure.applies). Balanced hardest Nightmare: 55.1% again, every
other Balanced target as before.

## Round 29: shops that ask something

New sim flag `offerlog` prints every reward offer and shop visit. Reward offers vary well from run to run (two runs of
the same champion share 11% of their power options, 6% of cards, 2% of relics and supports). Shops did not ask much
late in a run: a 5-star run at max stars came in with ~146 gold, bought 68% of about 7 wares and could buy everything
in 25% of shops (3-star road 11%, 2-star and 1-star roads never).

On 3-star roads and harder (boosted power only, `RunPressure.showpiece`) every shop now also shows a SHOWPIECE: an
epic-or-better power at 1.5x the road's price for its rarity (90 gold for an epic). Buying it means skipping most of
the rest; the enemy grows by half a power offer (`SHOWPIECE_COUNTS` 0.5; a full offer made buying it a slight trap,
5-star 88.9% won vs 90.3% never buying).

| Road (every 4th champion) | never buy it (`noshow`) | buy it first (`showfirst`) | default (buy in order) |
|---|---|---|---|
| 3-star, level 15 | 93.1% | 91.7% | 93.1% |
| 5-star, max stars | 90.3% | 90.3% | 90.3% |
| Nightmare, max stars | | | 80.6% |

Late shops where you can buy everything: 25% -> 10% (8.3 wares a shop). Every probe target is still in range.

## Round 30: event choices and where late runs end (checks, no rule change)

New sim flags `event=first` and `event=random` take the first or a random event option the run can pick, instead of
the last (always the free "walk on"). With story events on (`stories`, as in the real game), every 4th champion:

| Road | walk on (last) | first option (usually paid) | random option |
|---|---|---|---|
| 3-star, level 15 | 93.1% | 93.1% | 93.1% |
| 5-star, max stars | 90.3% | 93.1% | 88.9% |

All within two runs of 72: paid options are worth about their cost and none is a trap, so events stay as they are.

Where 5-star max-star runs lose battles (revives included, 72 runs): the final boss 25, other bosses 10, elites 23
(two late elites 21 of them), plain fights 11. The final boss is the wall and the elite route stings: no change.

## Round 32: healers that train

Sim `offerlog` now also prints HEAL lines (Nexus in and after) and FOE lines (the enemy at each battle stop).

Enemies vary well between runs (two runs of the same champion share 13% of their enemies; the same enemy at the same
stop 27% of the time, mostly the fixed final boss). Healers did not: with boosted power you heal most damage back
inside the battle (Lifesteal, heals), so you reached a healer already at full Nexus most of the time:

| Road | healer visits | Nexus coming in | already full |
|---|---|---|---|
| 1-star, level 1 | 27 | 97% | 85% |
| 2-star, level 8 | 46 | 89% | 57% |
| 3-star, level 15 | 33 | 93% | 64% |
| 5-star, max stars | 94 | 97% | 86% |

A healer now also lets you TRAIN instead of resting (`AdventureRun.train`, boosted power only via
`RunPressure.healer_train`, not in the guided adventure): choose one of two card upgrades and keep your Nexus as it is.
The sim trains when resting would give back under half the healer's amount (`healer=heal` / `healer=train` force one).

| Road (every 4th champion) | always rest (before) | always train | train when nearly full (default) |
|---|---|---|---|
| 2-star, level 8 | 93.1% | 95.8% | 95.8% |
| 5-star, max stars | 90.3% | 87.5% | 93.1% |

Training at every healer loses runs late, while reading your Nexus wins more: a real choice. Full probe after:
1-star 91.7%, 2-star 95.8%, 3-star 93.1%, 5-star 93.1%, Nightmare 79.2% of runs won; the only misses are the two
known ones (1-star boss low point 81.0 vs 80, 2-star encounter low point 92.1 vs 92).

## Round 33: feats you can steer by

Feats (wins under a self-set limit, paid once per adventure: 5 gemstones per star) were only seen after a run.
Two new ones reward the risky road: **Elite Hunter** (won after beating 3 or more elites) and **Daredevil** (won
after winning 2 or more battle trials). The run panel now lists the feats still in reach with their progress
(`RunRecords.live`: "Feats in reach: Unbroken, Elite Hunter 1/3 elites, Daredevil 0/2 trials"), so a run has goals of
its own that pull on route choices. No battle or reward numbers change.

## Round 34: one road feature at a time

A brand-new player met every road system in the first run: battle trials on the map, Oaths after elites, on top of
powers, relics, items, supports, shops, healers and events. A profile on the new-player unlock ladder (the champion
ladder Thomas chose, `unlock_ladder` "on") now meets them one at a time (`src/progression/intro_features.gd`):
battle trials from the 2nd adventure won, Oaths from the 3rd. The run carries `intro_wins`; older profiles, the
sandbox, shared run codes, tests and sims carry none and have everything as before. The win that opens a feature
shows a NEW ON THE ROAD line on the results page. No numbers change.

## Round 36: fights that drag (no change)

`simulate_adventure.gd ... rounds` now also counts won battles of 11+ rounds, and `draglog` prints each one's log.
Every 4th champion, Frostmere (2 stars, level 8): bosses 8.4 rounds, 24% of them 11+; elites 13%; encounters 3%.
Saltspire, the other 2-star road: bosses 6.3 rounds, 4% 11+. Nearly every long fight was Frostmere's final boss, the
Rime Matron (Ysolde's control deck, Frostbite spells, a Rime Thrall every round, about 40 Nexus): attacks were blocked
or chilled round after round. Tried on 8 champions x 2 runs (bosses 6 of 32 at 11+ before):

| Try | Boss 11+ |
|---|---|
| Both sides +1/+0 for all allies every Round Start from Round 9 | 6 of 32 |
| Both sides +2/+0 from Round 8 | 8 of 32 |
| Her base Nexus 14 -> 11 (40 -> 31) | 5 of 32 |
| Her Rime Thralls only on her attack rounds | 7 of 32 |

None broke the stall, so nothing changed. She is the road's wall to break, and a person may do it faster than the
sim's player; this needs a playtest.

## Round 37: what a stop does, on the stop

The map's TRAVEL card (a tap on an open non-battle stop) showed only the stop's kind and name; the details were in
the hover box, which phones don't have. The card now says what the stop does in one sentence
(`src/progression/stop_guide.gd`: shop, healer with its heal and train, event, trader, power, relic, item, support,
removal with its count, upgrade, treasure, gold). On the new-player unlock ladder a kind of stop the player has never
entered is marked NEW TO YOU (profile `seen_stops`). No numbers change.

## Round 38: are the long fights dull? (no change)

`draglog` now also prints each long fight's Nexus trail (yours/the enemy's at each round start), and the sim passes the
enemy's `ai_weights` to its AI as the game does. The Rime Matron's fights are not stalls: in the 13 fights of 11+
rounds (8 champions x 2 runs on Frostmere) only 14 of 194 rounds had no card played and no attack, and 152 had an
attack. They are attrition fights against a frostbite control deck: attacks are blocked or frozen, boards trade, and
the end often comes in one burst once your board outgrows hers. Three more tries left them as long and were reverted:
her phase power growing her allies instead of freezing (11-15 rounds), a deck with half the frostbite (11-13), and an
enemy that presses harder after 3 rounds with no Nexus change (no change). Battle length on every road is in its
target range; this one boss is the long climax of the 2-star road.


## Round 39: the Rime Matron hunts (Frostmere final boss)

Rounds 36 and 38 found that the 2-star road's long fights were nearly all one boss, the Rime Matron, and that her
deck (Ysolde's frostbite control starter) was the cause: Nerra's deck at the same Nexus and powers took 6.7 rounds.
She now hunts instead of walling: her own enemy deck `base:foe_rime_matron` (content/base/decks/boss_decks.json:
frost beasts, two Ysolde, two Frozen Grasp; under the card curve line), boss power "Matron's Hunt" (from Round 3 a Rime
Thrall each Round Start, two more at half health), second phase "The Winter Hunt" (summon a Thrall, Round Start: her
strongest ally +1|+0), aggressive, Nexus 14 -> 11. New content ids only: saved runs keep their own map copy with the
old deck and powers, and the Pale Sovereign keeps the old ones. Pictures reuse the old icons. Balanced Frostmere sees
the same boss (Frostmere is not in the Balanced targets).

| Frostmere, level 8, 1 star, whole roster (287) | before | after |
|---|---|---|
| runs won | 94.8% | 94.8% |
| boss fights: round | 8.3 | 6.9 |
| boss fights of 8+ rounds | 49% | 27% |
| boss fights: your Nexus lost | 4.5 | 6.9 |
| battles lost at the Rime Matron | 8 | 18 (revives carry the runs) |

Probe (early road): boss round 6.9, low 69%, under half 26%, under a quarter 12%, all in target. Her fights of 11+
rounds (quarter roster) fell from 31 to 12.
