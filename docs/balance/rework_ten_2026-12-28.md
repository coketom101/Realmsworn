# The ten weakest champions reworked (28 Dec 2026)

Thomas asked for the ten worst champions of the game (27 December) and then: "Ok rework these champions". With all six
stars every champion is strong now (docs/balance/above_eight_2026-12-28.md). These ten were the ones that did worst
before that point: with no stars, one star or three stars, where a player spends the first weeks.

## Why they lost, and what each got

Each lost for a reason of its own kit, so each got an answer on the champion's own card, from its first form on
(tools/champion_rework_list.py). Costs, stats, level-up goals and counters stay, and nothing was taken away.

| Champion | What was missing | New rule on the card |
|---|---|---|
| Smelter Hulda | a hand full of Ingots and nobody to carry them | equipping an Ingot summons a Smelting Apprentice (last form: a Slag Pit Worker) |
| Bridget Kane | guns without anybody to hold them | Round Start: her weakest ally takes a gun from your hand |
| Thorvaxis | 7 mana, and the board was lost by then | his landing deals 2 to all enemies; his later forms bring a Ridge Drake each round |
| Ul-Shen | copied the strongest enemy but left it standing | the enemy he Studies gets -1\|-1 (later -2\|-2) and the copy costs 1 (2) less |
| Cyrene Stillword | silenced, but removed nothing | Round Start: Silence the strongest enemy, and it gets -2\|-1 |
| Lady Ysmeine | no answer to the enemy board | every Crescendo deals 2 (last form 3) to all enemies |
| Orla | every weapon on one unit | the rack arms the strongest and the weakest ally |
| Draxon | Grafts ate his own units | every Graft summons another Scrap Drone |
| Pascal Brightbow | only paid off with the right spell | every spell deals 2 (last form 3) to the weakest enemy |
| Dreadmaw | all attack, and lost the race | every ally that hits the enemy Nexus heals yours by 2 (last form 3) |

Nine of them also have a stronger first star (tools/star_dynamic/rework_ten.py): a unit of their own kind each Round
Start while the board is nearly empty, and for some a little healing or defence. Ysmeine's first star was strong enough.
Draxon's third star also hits the weakest enemy with every Graft.

## Test runs

The rating's own tests (tools/simulate_adventure.gd, bots, the same seeds before and after): "one star" is level 8 and
the first star on an early road, "three stars" the middle of the game, "careless" all six stars with a bot that plays
badly on purpose. Roads won, before and after:

| Champion | One star (of 16) | Three stars (of 16) | Careless, six stars (of 12) |
|---|---|---|---|
| Hulda | 2 → 15 | 9 → 15 | 12 → 12 |
| Bridget | 2 → 14 | 11 → 16 | 12 → 12 |
| Thorvaxis | 3 → 12 | 15 → 15 | 12 → 12 |
| Ul-Shen | 4 → 12 | 13 → 15 | 12 → 12 |
| Cyrene | 3 → 10 | 14 → 15 | 12 → 12 |
| Ysmeine | 15 → 14 | 15 → 16 | 12 → 12 |
| Orla | 1 → 15 | 11 → 15 | 12 → 12 |
| Draxon | 8 → 16 | 9 → 16 | 12 → 12 |
| Pascal | 4 → 11 | 14 → 15 | 12 → 11 |
| Dreadmaw | 1 → 13 | 8 → 16 | 10 → 12 |
| **Together** | **43 → 132 of 160** | **119 → 154 of 160** | **118 → 119 of 120** |

For comparison, 24 champions picked at random won 24 of 50 roads with one star and 43 of 48 with three. A road more or
less for one champion is luck (Ysmeine, Pascal).

## The ratings afterwards

The ten were rated again with all three star sets (12 roads each, Champion ratings run 52236072470). With six stars all of them still
win every Nightmare, so the marks hardly move; every set stays above 8 (lowest 8.1: Thorvaxis' third and Ul-Shen's second).

| Champion | Overall power, sets 1 / 2 / 3 before | after | Early roads won with the own set, before → after | Nightmare without stars, before → after |
|---|---|---|---|---|
| Hulda | 9.5 / 10 / 10 | 10 / 10 / 10 | 38% → 92% | 1 → 2 of 12 |
| Bridget | 9.5 / 10 / 9.7 | 9.7 / 10 / 9.1 | 38% → 92% | 2 → 3 |
| Thorvaxis | 9.1 / 9.5 / 8.1 | 9.5 / 9.5 / 8.1 | 58% → 83% | 2 → 2 |
| Ul-Shen | 8.4 / 8.2 / 10 | 8.8 / 8.1 / 10 | 54% → 83% | 4 → 7 |
| Cyrene | 9.1 / 10 / 8.8 | 9.4 / 10 / 8.9 | 54% → 83% | 5 → 8 |
| Ysmeine | 9.5 / 10 / 10 | 9.5 / 10 / 10 | 96% → 96% | 5 → 9 |
| Orla | 10 / 10 / 10 | 10 / 10 / 10 | 33% → 92% | 3 → 1 |
| Draxon | 9.7 / 10 / 8.5 | 9.7 / 10 / 8.6 | 46% → 100% | 5 → 5 |
| Pascal | 9.5 / 10 / 10 | 9.5 / 10 / 10 | 62% → 83% | 4 → 3 |
| Dreadmaw | 9.5 / 9.1 / 9.7 | 10 / 9.3 / 9.7 | 21% → 88% | 4 → 5 |

"Early roads" are the one- and three-star tests together. "Best to start with" is now the own
set for eight of the ten (Thorvaxis' and Ul-Shen's are as good as level with a spare one); before, it was a spare set for nine.

Orla and Pascal seemed worse on a Nightmare without any stars, so those two were played 48 times each on the same seeds:
Orla 10 before and 8 after (6.0 and 6.1 stops far), Pascal 12 and 15 (7.1 and 8.1 stops far). That is luck for Orla, and she has not
become better there either: a Nightmare without stars stays out of her reach most of the time.

The star power marks (how much the stars add) fall for Ysmeine, Ul-Shen and Cyrene, because the champions are stronger without them.
