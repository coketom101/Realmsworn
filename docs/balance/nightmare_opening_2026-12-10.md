# Nightmare opening battles (10 Dec 2026)

Thomas asked to fix "the early Nightmare stop that runs slow decks out of cards" (found by the 10 Dec re-check of the
card-game champions, which saw base champions lose there too). Rules: never weaken the player, keep the power
fantasy, enemies must still feel like a Nightmare.

## What was wrong

Sims: `python tools/balance_sweep.py base:adv_nightmare_ashen_road 2 level=30 stars power=story enemy=weaker forms`
(all 272 champions, 2 runs each), plus 12-seed samples of every 8th champion (simulate_adventure.gd `shard=k/32`).
balance_sweep now prints `out of cards at:` (deck-out losses per stop) and simulate_adventure.gd `-v` names the
enemy Nexus left, the foe and the enemy deck left for every lost battle.

- Nightmare Ashen Road, max stars: 70.4% of runs won, 613 battles lost, **188 by running out of cards, 157 of them at
  the first battle** (a1 "Roadside Ambush"), with 28-48 of the player's own Nexus left.
- That battle is the forced fight right after the opening power, so it is played with the bare 20-card starting deck.
  But a max-star champion holds 13+ star and level powers, and Nightmare enemy Nexus grows 8% per power held (cap
  150%): the stop's 8 Nexus x 1.9 + 4 became 42-47. Later battles have a bigger deck (card rewards give 2 copies).
- Worst rolls there were the slow foes: Hollow Archive (control hex: mills one card every Round Start) and Glacier
  Court (control frost: Frostbite + Stun every Round Start), then Sun Priests (defensive) and Spiteful Courtiers.
  Every other foe there could also wall a slow deck with that much Nexus.

## The fix (enemy rules version 5, AdventureRun.ENEMY_TUNING 5)

1. **The Nightmare Nexus growth comes in over the first wins** (AdventureRun.NIGHTMARE_RAMP): capped at 50% before
   the run's first win, 100% after one, the normal 150% after two. Enemy stats, effect numbers, mana gems and powers
   are untouched, so the Nightmare threat is all there from the first stop. Runs with few powers are below the cap
   anyway. Battles saved under rules 4 keep their numbers; prestige runs keep theirs (their own enemy table). An
   adventure can change it with `ramp_start` / `ramp_per_win` in enemy_scaling or enemy_scaling_from.
2. **A Nightmare's opening battles never roll a slow foe** (Foes.SLOW_PERSONALITIES control/defensive,
   Foes.opening_stops: battle stops reachable from the start without another battle). Rolled at run start into the
   run's own map, so saved runs keep theirs. Later stops still roll them.

Tried first: ramp 50 + 25 per win (first-battle deck-outs in the sample 63 -> 46), then the foe rule on top (-> 38).
+50 per win gave the same deck-out fix (38) and keeps the third battle on as before (sample 270/408 vs 272/408).

## Results

| Nightmare Ashen Road, max stars | runs won | deck-out losses | at the first battle |
|---|---|---|---|
| before (whole roster) | 383/544 (70.4%) | 188 | 157 |
| after, ramp +25 per win (whole roster) | 409/544 (75.2%) | 60 | 27 |
| 12-seed sample before | 259/408 | 89 | 63 |
| 12-seed sample after (shipped, +50 per win) | 270/408 | 56 | 38 |

In the whole-roster run the ramp was still +25 per win; the shipped +50 gave the same deck-out numbers in the sample
with later battles a little harder, so expect about 74-75%.

## The Crown of Ash

The Nightmare Crown of Ash had the same wall at its two opening battles (a1/a2, both reachable from the start): its
stops already start at 10 x 2.2 + 6 = 28 Nexus, so even 50% growth left 42. Its content now sets
`enemy_scaling_from {"5": {"ramp_start": 0, "ramp_per_win": 100, "prestige": false}}`: no growth before the first
win (28, near Ashen Road's opening 28-29), 100% after one, the full 150% after two (its mid-boss c1 comes after one).

| Nightmare Crown of Ash, max stars, 12-seed sample | runs won | deck-out losses | at a1/a2 |
|---|---|---|---|
| before | 245/408 (60.0%) | 147 | 127 |
| shared ramp only (50 / +50) | 248/408 | 116 | 93 |
| shipped (0 / +100) | 263/408 (64.5%) | 86 | 58 |

The other Nightmares (Hollowfen, Gauntlet, the pack Nightmares) take the shared ramp; their first battles start at
7-10 authored Nexus, below Ashen Road's.

The first-battle deck-outs left are a few champions that burn through their own 20-card deck by round 4-10 against
any foe (sample: Hollowmaw, Jalena, Thale, Cyrene, Teodric, Nyx, Rhoswen, Sabine, Morel); that is the champions'
own draw/toss engines, for the champion re-check thread (buffs only).
