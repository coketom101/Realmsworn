# After the stronger star powers (24 Dec 2026)

Every star power and all five bonus stars of all 297 champions were buffed (Thomas, 24 Dec 2026; PROGRESS.md "Stronger,
more unique star powers and bonus stars"). This is what that did to the runs won, and what the enemies got for it.
Rule (Thomas): never weaken a champion or the player. Too easy: stronger enemies, with Nexus first.

Bots play both sides, easy enemy AI, Deck Bonds, a fitting treasure, everything in LIVE on, Echoes too in the last
column (`python tools/balance_recheck.py sample=3`: every third champion, 104 runs a number, good to about 4 points
either way).

## Runs won

| Setting and road | Before (23 Dec) | New stars, same enemies | New stars, enemies answer | Target |
|---|---|---|---|---|
| Power Fantasy, 1-star, level 1 | 98.1% | 98.1% | no stars, no answer | 85-98 |
| Power Fantasy, 2-star, level 8 | 99.0% | 99.0% | no stars, no answer | 85-98 |
| Power Fantasy, 3-star, level 15 | 96.2% | 98.1% | half the answer, not run again | 85-98 |
| Power Fantasy, 5-star, max stars | 89.4% | **98.1%** | 96.2% | 80-97 |
| Power Fantasy, Nightmare 8, max stars | 76.0% | 89.4% | 87.5% | 65-90 |
| Balanced, 1-star, max stars | 94.2% | **97.1%** | 93.3% | 75-95 |
| Balanced, 5-star, max stars | 84.6% | 89.4% | 87.5% | 70-90 |
| Balanced, Nightmare 8, max stars | 71.2% | **79.8%** | 72.1% | 55-75 |
| Balanced, Nightmare Crown (10), max stars | 58.7% | **67.3%** | 59.6% | 50-60 |
| Balanced, a player who does nothing | 2.9% | 2.9% | not run again | 0-10 |

Stars win 3 to 13 more max-star runs in 100. A champion without stars plays exactly as before.

## What the enemies get

`AdventureRun.STARS_ANSWER` (enemy rules 18): percent with all six stars lit, a sixth of it for each star, so a champion
without stars meets the same enemies as before. A battle saved before the update keeps its old enemy.

| | Normal roads | Nightmares | Nightmares 9 and 10 |
|---|---|---|---|
| Power Fantasy | Nexus +60% | Nexus +60% | Nexus +60% |
| Balanced | Nexus +50% | Nexus +60% | Nexus +100%, strength +5% |

- On Power Fantasy the last boss of the 5-star road lives a round longer (5.6 instead of 4.6), so there is more time to
  see the new stars at work.
- Nightmare Crown on Balanced: +50% Nexus gave 62.6% (91 runs), +100% gave 62.5%. Nexus alone stops helping there, so
  5% strength came on top (59.6%). Balanced has rounding steps (docs/balance/final_recheck_2026-12-23.md): measure before raising it.
- Both hardest roads sit near the top of their range, as before; every third champion reads a few points high there.

## Echoes

The decks you won with come back as elites, so stronger stars could have made them harder. An Echo carries no star powers,
only the items its cards wore. With the new stars 11 of 87 battles against an Echo were lost over the six roads; on
the Power Fantasy 5-star road 4 of 22 (18%), 21% in docs/balance/echoes_2026-12-24.md. Left as it is.

`tools/simulate_adventure.gd` takes `stars_nexus=` and `stars_power=` to try other numbers.
