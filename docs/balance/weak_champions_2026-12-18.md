# Weak champions and Nightmare deck-outs (18 Dec 2026)

Thomas picked item 4 of the 18 Dec improvement list: buff the weakest champions and fix the Nightmare
first-battle deck-outs, with buffs only (never nerf the player).

## Finding the weak ones

Nightmare Ashen Road, level 30, max stars, Power Fantasy (the default), Easy AI, bonds, treasure, spread, 12 runs
for each of the 15 champions the 13 Dec list and the whole-roster sweep named. Runs won out of 12:

| Sabine | Raskol | Kragmaw | Morel | Thale | Pascal | Hollowmaw | Ondine | Rhoswen | Cyrene | Harrow | Teodric | Jalena | Mabyn | Nyx |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | 3 | 3 | 4 | 4 | 6 | 6 | 7 | 7 | 8 | 9 | 9 | 11 | 12 |

The roster sample won 73.8%. The weakest six lost by attrition, not speed: they won 17% of encounters by Round 3
(roster 31%) and lost 9.4 Nexus a won battle (roster 4.2).

## Deck-outs

Only 12 of 340 lost Nightmare runs ended with an empty deck. The spare deck (rules 7, a refill of the starting deck)
and the Nightmare opening ramp of 10 Dec already fixed the first-battle deck-outs; nothing more was needed.

## The buffs (tools/champion_buffs_list.py, "Gameplay round 2")

- Every one of the six: level 19 gives +5 starting Nexus health, level 22 gives Regen +2 (heal 2 after every battle
  won). This answers the attrition directly.
- Sabine: forms 5|6, 6|7, 8|9; level-ups at 3 and 7 Ruses (were 4 and 10); she now summons two Masks of herself when
  played; her levelled form deals 1 to the enemy Nexus each time a Mask shatters. Her 4-star gave every Mask Elusive,
  which stopped them blocking (and a shattered blocker is what she counts): it now heals your Nexus 1 per shattered
  Mask and keeps the Round Start Mask (tools/star_rewrite_exp1.py). Support units Ball Hostess 4|6, Masked Dancer 3|4.
- Raskol: levelled forms hit the enemy Nexus for 2 and 3 (were 1 and 2); Snow Hare Scout and Ice Cartographer 4|6.
- Kragmaw: forms 6|8, 8|10, 10|12, second level-up one sooner; Cultist, Causeway Stalker, Rubble Gnasher, Gorge Tyrant
  sturdier.
- Morel: forms 3|4, 4|5, 6|7; summons two Spores when played; six deck units sturdier.
- Thale: forms 3|6, 5|7, 7|8; grants every ally Clue when played.
- Pascal: forms 3|6, 4|7, 6|9, second level-up one sooner; four band units sturdier.

Cards that also appear in enemy decks (pack adventures, foes) were left alone (checked by id).

## After (same 12 runs each)

| Sabine | Raskol | Kragmaw | Morel | Thale | Pascal | total |
|---|---|---|---|---|---|---|
| 1 -> 8 | 2 -> 7 | 3 -> 7 | 3 -> 3 | 4 -> 4 | 4 -> 6 | 17 -> 35 of 72 |

Thale and Morel did not move: their decks are small plain units that the Gaslit Veil and Hollowfen enemies also
play, so their bodies can't be raised without making those enemies stronger too. They need a deck rework of their
own (new cards that only they play), left for a later round.

## Hardest Balanced Nightmare

After the AI thread's PR 460 the hardest Balanced Nightmare (Crown of Ash, difficulty 10, whole roster, max stars)
rose from 58.5% to 65.5% won, over its 50-60% target. The Balanced enemies dial's Nightmare 9-10 tier moved to
enemy Nexus 0.77 (was 0.8) and stats/effects 0.74 (was 0.7): 52.3% won, round 6.4-7.4. Enemy stats there sit on a
rounding cliff (0.72 gave 65.2%, 0.74 with Nexus 0.82 gave 49.5%), so tune that tier by its Nexus first.
