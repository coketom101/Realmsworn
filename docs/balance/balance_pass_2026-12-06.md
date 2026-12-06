# Phase 3 balance pass (2026-12-06)

The last step of the gameplay overhaul before its release. Thomas's rule: nothing on the player's side gets weaker;
where fights are too easy the enemy side gets stronger. Targets: fights of 2-5 minutes (about 4-7 rounds, not turn
one and not 8-10 round drags), max-star Nightmare near 14 of 20 wins (70%), Normal adventures still feel strong.

## How it was measured
`python tools/balance_sweep.py <adventure> <runs> [level=30 stars] power=story enemy=weaker` (new): every one of the 145
champions plays whole adventures through tools/simulate_adventure.gd, bots on both sides (player bot Normal, enemy
bot Normal unless the stop sets its own), Power Fantasy Story and enemy strength Weaker (the game's defaults), split
over 4 Godot processes. "Max stars" = level 30 with every constellation star. Rounds are counted on battles won.
Before = main after the kit audit (PR 163), 2 runs a champion (290 runs); after = this branch, 1 run (145 runs).

## Results

| Adventure | Setup | Wins before | Wins after |
|---|---|---|---|
| Nightmare Ashen Road (difficulty 8) | max stars | 24.5% | 66.9% |
| Nightmare Crown (10) | max stars | 10.0% | 40.7% |
| Nightmare Hollowfen (7) | max stars | 14.5% | 43.4% |
| Nightmare Gauntlet (9) | max stars | 14.8% | 42.1% |
| Ashen Road (1 star) | max stars | 99.7% | 99.3% |
| Undercity (3 stars) | max stars | 95.2% | 91.0% |
| Crown of Ash (5 stars) | max stars | 97.6% | 98.6% |
| Blood Pits (7 stars) | max stars | 57.2% | 64.1% |
| Ashen Road | level 1, no stars | 65.5% | 66.9% |
| Undercity | level 1, no stars | 19.7% | 11.0% |

Fight length, max stars (average round of battles won; share over by round 3):

| Adventure | Stop | Before | After |
|---|---|---|---|
| Ashen Road | encounter | 4.2 (44%) | 4.6 (38%) |
| Ashen Road | boss | 4.9 (36%) | 5.3 (30%) |
| Undercity | encounter | 3.7 (59%) | 4.3 (45%) |
| Undercity | boss | 4.5 (35%) | 4.8 (29%) |
| Crown of Ash | encounter | 4.5 (45%) | 4.6 (38%) |
| Crown of Ash | boss | 4.7 (32%) | 5.2 (25%) |
| Nightmare Ashen Road | encounter | 5.0 | 5.2 |
| Nightmare Hollowfen | encounter | 3.7 (61%) | 4.3 (50%) |

Level-1 champions take 6-8 rounds a fight on Ashen Road (unchanged: the new Nexus growth follows powers held).
Watch: a level-1 champion with no stars on Undercity (3 stars) fell from 19.7% to 11.0% for the bots (powers
gained during the run now grow the enemy Nexus faster, so fights there run long). If players feel it, lower
ENEMY_SCALING per_power (13 was tried: Ashen Road level 1 64%) in a version 4.

Running out of cards (battles lost by a deck-out): Nightmare Hollowfen 210 of 305 before, 57 of 268 after; Crown of
Ash 9 of 11 -> 8 of 10; Nightmare Ashen Road 24 of 171 -> 22 of 173. Deck-outs are now mostly 15+ round stalls.

## What changed
1. **Enemy rules version 3** (src/adventure/adventure_run.gd, ENEMY_TUNING 3; battles that started under version 2
   keep version 2's numbers, tests/suites/enemy_tuning3.gd).
   - Why Nightmares were too hard: star powers and level powers count as "powers held", so a max-star champion starts
     a run holding about 9 and met version 2's top threat (enemy stats x2.5, effects x1.9, 4 gems) from the first stop.
     Kael lost the first Nightmare fights in round 2. NIGHTMARE_THREAT is now {start 2, per 5, max 1.2, stats 0.58,
     effects 0.42, gems 2}: top enemy stats x1.7, effects x1.5, 2 extra gems; it still grows further than THREAT.
     Tried on Nightmare Ashen Road before choosing: x2.5 top 43%, x2.0 51%, x1.75+3 gems 56%, x1.65 77%, x1.6 76%.
   - Normal adventures: the enemy Nexus grows faster with your strength, ENEMY_SCALING per_power 8 -> 18, max 150 ->
     200 (the validator and studio limit). Nightmares keep 8/150 (NIGHTMARE_SCALING): their fights were already 5 rounds.
     Tried 13/220 too (encounters 4.5 rounds).
2. **Milling foes** (tools/foes_batch1.py): the Hollow Archive played eight milling cards (about 20 of your cards
   discarded) and milled 2 a round on top. Foe decks now hold no milling cards; Torn Pages and Hollow Archive mill 1
   a round and deal 1 / 2 to your Nexus instead; The Blank Page mills 2 (was 3). Re-running the script also redrew
   all 90 foe decks from today's card pool (same rules, highest deck ratio 1.040 under the 1.045 line).
3. **Two copies per card reward** (Thomas's idea): card rewards and shop cards add 2 copies
   (AdventureRun.CARD_COPIES; boss loot stays one). The reward prompt says so and shop cards show "CARD x2".

## Flags from other threads
- Deep (stronger with 20-card decks): player side, left strong on purpose.
- Omen/Riddle draws and deck-outs: the big source was the milling foes (fixed above); two copies per reward grows decks.
- Quick Attack and Tough slightly under their card cost: left for a later rules version (buff only).
- Normal adventures ending in about 3 rounds: now 4.3-5.3 on average at max stars; a third still end by round 3.
- Whole adventures with 20-card decks: simmed here for every champion.

## Weakest champions at max stars (lost their Nightmare runs in the sims)
Aldwin, Celestine, Mirabel, Morvath, Rev Eternus, Brask, Grizelda, Torment King, Garrow, Halvard, Vaeth. A buff-only
champion pass could look at them.
