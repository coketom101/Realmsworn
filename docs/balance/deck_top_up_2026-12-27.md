# Your deck never runs out (27 Dec 2026)

Thomas: boss fights outlast the deck of champions with no way to fill it; keep the players' decks topped up at all
times; the enemies must still run out. Before, 10 cards of the starting deck came back once a battle. Now they come back
every time (Combat rules 9, side config `top_up`).

Bots, the game's default features (`live`), every tenth champion, one run each, the same champions and maps before and
after:

| Road | Runs won before | after | Battles lost before | after | of them to an empty deck, before | after |
| --- | --- | --- | --- | --- | --- | --- |
| Power Fantasy, Crown of Ash (5 stars), level 15, 2 stars | 32 of 32 | 32 of 32 | 17 | 14 | 3 | 0 |
| Balanced, Crown of Ash, level 20, 3 stars | 21 of 32 | 21 of 32 | 54 | 50 | 3 | 0 |
| Balanced, Nightmare Crown, level 30, all stars | 17 of 32 | 17 of 32 | 76 | 76 | 2 | 0 |
| Power Fantasy, Nightmare Crown, level 30, 3 stars | 20 of 32 | 22 of 32 | 94 | 80 | 8 | 0 |
| Balanced, Ashen Road, a player who does nothing | 2 of 20 | 2 of 20 | 68 | 69 | 0 | 0 |

- No enemy number was changed. The samples are small: they show that the roads did not become easy, not differences of a
  few percent.
- Most of the deck-outs were at elites (long fights of 10 rounds and more), not at bosses. Bots beat the bosses of these
  roads in 4 to 7 rounds on average, against 100 to 210 Nexus; 6 to 25 in a hundred of the ones they won took 8 rounds or more.
- The longest won battle grew from 30 to 53 rounds (one elite, two sides that could not hurt each other); it ends when
  the enemy's deck is empty.
