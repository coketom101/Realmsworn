# Enemies after the overhaul (22 Dec 2026)

Question: did the enemy increase that came with Ultimates and Chains (`AdventureRun.HEROICS_ANSWER`) go too far?
Yes, in one place: Nightmares on Power Fantasy, the game's default setting. It had been tuned on Balanced only. And by the
evening Balanced needed more, because later features help the player.

## How it was measured
`python tools/balance_recheck.py`: one run per champion, each with its own map, easy enemy AI, Deck Bonds, a fitting
treasure. "Before" leaves out everything of 22 December; the other columns play with `live`: Ultimates, Chains, Break the
boss, Portents, the Hunter, story events, gilded cards and a grudge foe in half of the runs (giants, recruits, fusion and
perfect timing joined for the final table). Bots play both sides. With about 100 champions a rate is good to about 4
points either way, a change between two columns to about 4 to 5.

## What was found (every third champion, 96 runs a number)

| Runs won | Before | As merged | Live, no enemy increase | Target |
|---|---|---|---|---|
| Power Fantasy, 5-star road, max stars | 88.5% | 83.3% | 90.6% | 80-97 |
| **Power Fantasy, Nightmare 8, max stars** | **76.0%** | **51.0%** | **67.7%** | **65-90** |
| Balanced, 5-star road, max stars | 83.3% | 83.3% | 88.5% | 70-90 |
| Balanced, Nightmare 8, max stars | 74.0% | 77.1% | 81.2% | 55-75 |

- On Power Fantasy the enemies already grow with the run (src/adventure/run_pressure.gd). Their own chains and the bosses'
  Ultimates hit with that growth, so the extra strength came on top of an answer that was already there.
- Most of the extra losses were at bosses: the Nightmare's first mid-boss won 12 battles in the 96 runs before and 45 as
  merged. In 9 of 10 lost battles read there with no enemy increase, it had its Ultimate ready by Round 4.

## What moves a Power Fantasy Nightmare (104 runs each, the ten new champions included)

| Enemy increase | Runs won | Average round |
|---|---|---|
| before the overhaul | 79.8% | 5.4 |
| Nexus +20%, strength +0% | 72.1% | 5.1 |
| Nexus +35%, strength +0% (used) | 72.1% | 5.3 |
| Nexus +20%, strength +6% | 63.5% | 5.0 |

Strength costs wins at once, Nexus only makes the fight longer. The same choice on the other roads (104 runs each):

| Power Fantasy road | Before | Nexus +20%, strength +10% (as merged) | Nexus +35%, strength +0% (used) | Target |
|---|---|---|---|---|
| 1-star, level 1 | 91.3% | 86.5% | 90.4% | 85-98 |
| 2-star, level 8 | 93.3% | 97.1% | 94.2% | 85-98 |
| 3-star, level 15 | 100% | 91.3% | 95.2% | 85-98 |
| 5-star, max stars | 93.3% | not run on this roster | 88.5% | 80-97 |

## The change
Only enemy numbers (`HEROICS_ANSWER`, extra Nexus / extra strength once a champion holds about six powers):

| | Normal roads | Nightmares to 8 | Nightmares 9 and 10 (`nightmare_top`) |
|---|---|---|---|
| Power Fantasy and up | +20% / +10% -> **+35% / +0%** | +20% / +18% -> **+35% / +0%** | the same |
| Balanced | +20% / +10% -> **+20% / +24%** | +20% / +18% -> **+20% / +48%** | +20% / +18%, as before |

Balanced had to go up because the features that joined later that day (giants, recruits, fusion, perfect timing, the last
stand) all help the player: its Nightmare 8 reached 89%, its 5-star road 94%.

## Final numbers, evening of 22 December
Every third champion (104 runs) unless it says everyone. Features joined while this ran, so each row says what was on:
A = up to perfect timing, B = also the rival, battlefields and the last stand, C = also missions (everything in main).

| Setting and road | Runs won | Target | With |
|---|---|---|---|
| Power Fantasy, 1-star, level 1 | 94.2% | 85-98 | A |
| Power Fantasy, 2-star, level 8 | 98.1% | 85-98 | A |
| Power Fantasy, 3-star, level 15 | 97.1% | 85-98 | A |
| Power Fantasy, 5-star, max stars | 96.2% (89.4% with A) | 80-97 | C |
| Power Fantasy, Nightmare 8, max stars | 83.7% (72.1% of all 297 with A) | 65-90 | C |
| Power Fantasy, Nightmare Crown (10), max stars | 33.7% (37.5% before the overhaul) | none set | A and the rival |
| Balanced, 1-star, max stars | 96.2% (100% before the change) | 75-95, just over | C |
| Balanced, 5-star, max stars | 87.5% (94.2% before the change) | 70-90 | C |
| Balanced, Nightmare 8, max stars | 69.2% (61.6% of all 297 with B, 51.5% without the last stand) | 55-75 | C |
| Balanced, Nightmare Crown (10), max stars | 55.8% (45.2% without the last stand) | 50-60 | B |

- Balanced stands on rounding steps: on the Nightmare Crown 8 points less strength (18% -> 10%) takes it from 45% to 80%,
  on Nightmare 8 +34% gives 82.7% and +48% gives 59.6% (the same 104 champions). Tune the Crown by its Nexus.
- The Nightmare Crown on Power Fantasy was this hard before 22 December too; nobody has set a target for it.
- "The Crown of Ash" (5-star) and "Nightmare: Crown of Ash" (difficulty 10) are different roads; reports mix them up easily.

## The ten new champions
They won 36 of 40 Nightmare runs in their own report. At these settings they won 9 of 10 (only Mudge lost), against 72%
for everyone: the champions are strong at full stars, it is not the test. Not changed (never nerf the player).

## Repeating it before the release
1. Give every feature that is on by default its flag in LIVE (tools/simulate_adventure.gd).
2. `python tools/balance_recheck.py sample=3 out=/tmp/recheck` (about 45 minutes on four cores) and look for OFF.
3. For a road that is OFF, or close to it, `only=<scenario> sample=1` plays everyone. Samples of every third champion read
   high on Nightmares (82% where everyone gives 72%).
4. Try numbers without editing code: `cases=now:,try:heroics_nexus=25+heroics_power=0`. On Power Fantasy, Nexus first.

Not measured: prestige runs, the Ascent, Heroic and Mythic power.
