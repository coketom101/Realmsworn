# Card-game champions re-check, 2026-12-10

Thomas asked to check the 20 Expansion 1 champions built on 2026-12-08 from broad Magic, Hearthstone and Yu-Gi-Oh style
mechanics (tools/champions63/<name>.py, PR 263). His rule: buffs only. He chose "weak ones plus level-ups and hints".

## How it was measured

`python tools/balance_sweep.py <adventure> <runs> ... power=story enemy=weaker forms only=<the 20>` on main 4de0dca2
(before) and this branch (after):

- Nightmare Ashen Road, level 30, all stars, 12 runs each. Control: the 40 base champions, 4 runs each: 119/160 (74%),
  first level-up in 80% of battles, second in 57%.
- Ashen Road, level 1, 10 runs each. Control: the 40 base champions, 4 runs each: 109/160 (68%).
- `-v` runs (where and how each run was lost), `tools/champion_matchups.gd games=4` (Play local vs the 40 base
  starting decks) and `stars=0/3/6` runs for Mabyn.

## Results (Nightmare wins, level-ups first / second, fresh wins)

| Champion | NM before | NM after | Levels before | Levels after | Fresh before | Fresh after |
|---|---|---|---|---|---|---|
| Mabyn | 0/12 | 1/12 | 84% / 74% | 95% / 89% | 5/10 | 7/10 |
| Kragmaw | 2/12 | 4/12 | 63% / 29% | 76% / 40% | 5/10 | 8/10 |
| Pascal | 4/12 | 4/12 | 88% / 72% | 84% / 72% | 7/10 | 10/10 |
| Ondine | 4/12 | 5/12 | 51% / 12% | 75% / 54% | 5/10 | 7/10 |
| Raskol | 2/12 | 5/12 | 85% / 82% | 84% / 78% | 7/10 | 7/10 |
| Cyrene | 4/12 | 7/12 | 90% / 86% | 90% / 87% | 8/10 | 8/10 |
| Brea | 4/12 | 7/12 | 84% / 71% | 88% / 72% | 8/10 | 9/10 |
| Ilyo | 5/12 | 7/12 | 71% / 39% | 79% / 57% | 7/10 | 10/10 |
| Aurenne | 8/12 | 8/12 | 79% / 31% | 79% / 31% | 5/10 | 5/10 |
| Sorrel | 8/12 | 8/12 | 90% / 59% | 94% / 64% | 5/10 | 5/10 |
| Ivo | 2/12 | 8/12 | 75% / 51% | 78% / 64% | 7/10 | 9/10 |
| Merrit | 10/12 | 10/12 | 78% / 40% | 78% / 40% | 5/10 | 5/10 |
| Maelis | 10/12 | 10/12 | 85% / 73% | 85% / 73% | 7/10 | 8/10 |
| Orsolya | 10/12 | 10/12 | 91% / 76% | 91% / 76% | 8/10 | 8/10 |
| Hilde | 10/12 | 10/12 | 87% / 83% | 87% / 83% | 9/10 | 9/10 |
| Dace | 12/12 | 11/12 | 82% / 22% | 85% / 47% | 6/10 | 6/10 |
| Halja | 11/12 | 11/12 | 43% / 4% | 43% / 4% | 7/10 | 7/10 |
| Wilmot | 11/12 | 11/12 | 88% / 80% | 88% / 79% | 7/10 | 7/10 |
| Hettle | 12/12 | 12/12 | 79% / 70% | 79% / 70% | 7/10 | 7/10 |
| Aurick | 12/12 | 12/12 | 88% / 83% | 88% / 83% | 10/10 | 10/10 |

All 20: Nightmare 141/240 (59%) -> 161/240 (67%); fresh 135/200 (68%) -> 152/200 (76%).

Play local against the 40 base starting decks after the changes: Kragmaw 84%, Ondine 74%, Raskol 73%, Pascal 69%,
Mabyn 67%.

## Why they lost

- Pascal: One More Time and Shout for More Reprised "your last spell", which was themselves; the copy cost 0, so the
  AI cast free copies and drew the whole deck (deck-outs by round 5-9).
- Ivo: Spillover took its card out of the deck (Spill over 4-6, twice per summon, more on every Surged card).
- Mabyn, Kragmaw, Ilyo, Ondine: died by round 2-4 (small early units; Kragmaw cost 5 and only kills when he attacks;
  Amalgam waited for two dead followers).
- Raskol, Brea, Cyrene: no way to finish, so long battles ended with them out of cards.
- One early Nightmare stop (a1) stalls slow decks into deck-outs for base champions too: an adventure matter, not
  changed here.

## What changed

- Battle rules 6 (Combat.SPILL_RULES; saved battles keep their rules): Reprise passes over Reprise spells; Spillover
  plays a copy and the deck card stays (cards that Spill over themselves are never picked, or the chain would never
  end); Amalgam works with one fallen follower.
- Kit buffs (tools/champions63): forms +1|+1 for Mabyn, Ilyo, Ondine, Pascal; own starting-deck units +1|+1 for Mabyn,
  Kragmaw, Ondine, Ivo, Pascal, Ilyo, Brea, Raskol; Raskol's and Brea's levelled forms and Cyrene's hit the enemy Nexus;
  Kragmaw costs 4 and kills the weakest enemy follower when summoned; Ilyo's Palm Strike deals 2; Pascal Reprises 1
  cheaper, Wave Crash deals 3 and Salt Spray 2; deck swaps Mabyn Turn the Page -> Bookbinder, Kragmaw Taste of Ruin ->
  Cave-In, Ilyo Centre Yourself -> Practice Dummy, Raskol Shift the Ground -> Ice Cartographer.
- Level 18 rewards (tools/champion_buffs_list.py): +2 own units for Brea, Raskol, Ivo, Pascal.
- Level-ups: Halja 2 / 3 different Key Shards (was 3 / 4), Ondine 1 / 3 Amalgams (2 / 4), Dace 5 / 10 edge plays
  (6 / 14), Kragmaw 3 / 6 Ruined (4 / 9), Ilyo second at 4 moves (5).
- Hints: SURGE on/off chip, SnareChip, EDGE marks on the edge cards of the hand.

## Still open

- Mabyn stays the weakest at Nightmare with all stars (1/12; the star count makes no difference: 0/12 with none),
  although she wins 7/10 fresh runs and 67% of Play local games. A mechanic change may be needed.
- Halja's second level-up is rare with the AI, which casts its Key Shards rather than holding them.
