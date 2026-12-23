# Wild monsters: bot runs (2026-12-22)

About one in ten battle stops has a monster that attacks both sides and pays its power to whoever lands the last hit
(src/engine/monster.gd). The question: does it make runs harder? To see it at all, a monster was forced into every battle
stop that can have one (`monsters_chance=100`), so the real effect is about a tenth of what the tables show. One run per
champion, the same seeds in both rows.

    python tools/balance_sweep.py <adventure> 1 spread heroics bonds jobs=3 <setting> [monsters monsters_chance=100]

## Adventures won

| Road | Setting | Champions | Without | A monster in every battle |
|---|---|---|---|---|
| The Ashen Road, level 1 | Balanced, easy enemy (`dials=balanced level=1 enemy_ai=easy`) | 297 | 241 (81%) | 240 (81%) |
| The Ashen Road, level 1 | Balanced, normal enemy (`... enemy_ai=normal`) | 297 | 108 (36%) | 110 (37%) |
| Nightmare Crown of Ash, 6 stars | default power, easy enemy (`level=30 stars enemy_ai=easy treasure=fit`) | 99 | 24 (24%) | 36 (36%) |

## Who gets the monster

| Road | Battles with one | of them won | Slain by you | Slain by the enemy |
|---|---|---|---|---|
| Ashen Road, easy enemy | 945 | 98.5% | 72% | 10% |
| Ashen Road, normal enemy | 689 | 91.0% | 66% | 23% |
| Nightmare Crown of Ash | 475 | 73.5% | 54% | 6% |

- No sign that it makes runs harder, for new champions or strong ones, so no enemy number was changed for it. On the
  Nightmare it looks like a small help (a 99-run sample is about 5 points either way for each row): the monster takes a
  bite out of enemies far bigger than you, and its power is worth having.
- The stronger the enemy's play, the more often it takes the monster from you: 10% against the easy one, 23% against the
  normal one.
- Battles last about 0.3 rounds longer with one on level 1.
- These runs were made just before the last stand joined the game; its final round is untouched by monsters (the monster
  holds back). The low Nightmare numbers on the default power are the same without monsters and belong to the balance thread.

## Cost on the screen

`tools/battle_board_perf.gd` at 1920x1080, the same table with and without a monster: idle frame 99.3 and 98.9 ms on the
software renderer, video memory about 1.5 MB more.
