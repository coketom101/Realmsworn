# Balanced stars (18 Dec 2026)

Thomas picked "on the Balanced setting, stars make you weaker" from the 18 Dec improvement list. Two causes:

1. Every star power counted as one whole power held toward the enemy's Nexus growth (18% each) and threat (enemy
   stats and effects), while the Balanced star dial plays it at 60% strength and keeps it asleep until Round 3.
2. Champion's Call (the level-15 "Round 1: draw your champion") is a level power, so the Balanced powers dial's
   `wake_round_power 3` kept it asleep until Round 3.

## Before (main, whole roster every 2nd champion, Ashen Road, level 30, Balanced, Easy AI, bonds, treasure, spread)

| stars | 0 | 1 | 2 | 3 | 4 | 6 | all (with bonus stars) |
|---|---|---|---|---|---|---|---|
| runs won | 75.0% | 63.9% | 59.7% | 55.6% | 55.6% | 72.9% | 83.3% |

## The fix (enemy rules 17)

- `RunPressure.balanced_star_discount`: on Balanced (player power below Power Fantasy, not prestige) the n-th star
  power counts `BALANCED_STAR_WEIGHTS[n]` of a power: 0.15, 0.15, 0.15, 0.25, 0.25, 0.4 (the last for any beyond).
  Power Fantasy and up is untouched; battles saved under rules 16 count every star whole.
- Power dial rule `awake_powers` (Balanced powers step: Champion's Call): those powers never sleep. The dial block is
  frozen per battle, so battles saved before replay as they were played.
- Balanced enemy tiers raised where max-star players now won too easily: 5-6 star adventures enemy Nexus x1.1 and
  stats/effects 1.07 -> 1.12; Nightmares 7-8 enemy Nexus 0.85 -> 0.95 (fights ran short); Nightmares 9-10 enemy
  stats/effects 0.65 -> 0.7. The 1-2 star tier was left alone: holding a max-star champion under 90% there would
  have taken a level-1 player with no stars from 29% to 26% of runs won. Its target is now 75-95%.

## After (whole roster, every champion, same settings)

| stars | 0 | 3 | 4 | 5 | 6 | all |
|---|---|---|---|---|---|---|
| runs won | 76.7% | 89.2% | 90.6% | 84.7%* | 89.5% | 93.0% |

\* measured with slightly higher weights for stars 5-6 (0.5, 1.0); the shipped weights give 6 stars 89.5%.
Champion's Call on Round 1 moved the no-star number only from 75.0% (every 2nd champion) to 76.7%.

Balance loop (tools/balance_loop.py) with the shipped numbers: normal max stars 94.4% (round 7.1), 5-star road
77.1% (round 7.1), Nightmare 8 75.0% (round ~7.0), hardest Nightmare 58.5% (round 7.3), passive 6.9%. Deck-outs
under 1%, nothing won by Round 3.
