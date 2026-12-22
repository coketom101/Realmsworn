# Recruit your enemies: bot runs (2026-12-22)

Question: is recruiting a beaten elite (its captain joins the deck) a fair alternative to the elite's loot (a power or a
relic)? Each road was played by the same 36 champions with the same seeds, once taking the loot every time and once
recruiting every time.

    python tools/balance_sweep.py <adventure> 1 sample=8 jobs=3 level=30 stars enemy_ai=easy dials=balanced bonds treasure=fit spread heroics [recruit]

| Road | Loot every time | Recruit every time | Elites recruited | Battles with a recruit in the deck where it was played |
|---|---|---|---|---|
| The Ashen Road (1 star) | 35 of 36 (97%) | 36 of 36 (100%) | 16 | 35 of 42 |
| The Crown of Ash (5 stars) | 27 of 36 (75%) | 29 of 36 (81%) | 38 | 60 of 106 |
| Nightmare Ashen Road | 27 of 36 (75%) | 27 of 36 (75%) | 44 | 114 of 147 |
| All three | 89 of 108 (82%) | 92 of 108 (85%) | 98 | 209 of 295 |

- The two are level: three runs of 108 is inside the noise of a sample this small. So the choice is about your deck, not
  about which button is stronger, and no enemy number was raised for it.
- Battles take as long as before (within 0.5 rounds for every kind of battle).
- "Played" counts the captain's unit by its plain name, so a deck that also holds plain copies of it reads a little high.
- The bots take the choice blindly. A player who recruits when the power fits and loots when it does not should do a
  little better than either column.
- With `heroics` the Crown of Ash sits below its engagement target (80-97%) with the loot as well. That is the overhaul's
  enemy increase, which its own balance thread is looking at; nothing here changes it.
