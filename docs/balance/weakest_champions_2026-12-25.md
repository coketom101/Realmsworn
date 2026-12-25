# Help for the weakest champions (25 Dec 2026)

Thomas agreed to strengthen the champions whose own star set rates lowest. The ratings of 24 December marked 30 of 297
with a D (below 4.0 of 10). Only upwards: nobody is weakened, no enemy was changed.

Bots, the game's own settings (Power Fantasy), level 30, every star: Nightmare: The Ashen Road and Nightmare: Crown of
Ash, the two roads the ratings are made from.

## Why they lost

- **An empty board.** In nearly every lost battle they had no or too few units by Round 2 to 6. Their stars all worked,
  but they made units bigger that were not there. Kinds of champion: one lone fighter, equipment without bearers,
  counters that need units first.
- **An empty deck.** Four lost battles they were winning, their Nexus nearly untouched, because they drew their last
  card: Madame Zell in every run she lost, Quenna in nearly every one, the Unburdened in half, Livia in some.

## What changed

One to three clauses for each champion on top of its stars (tools/star_dynamic/lifts.py):

1. A unit of its own kind each Round Start, or whenever its mechanic works (a Barrow Cub for Ulla, an Iron Whelp every
   5th Might for Ulfra).
2. A second clause that turns those bodies into pressure or protection.
3. A deck that refills when 8 or fewer cards are left, for the four above.

Zell needed more: her Fortunes chain (each plants the next, and an enemy who draws one draws again), and every Empty
Chair among them drew her a card. With a full hand those cards were burned, up to 20 in one enemy draw. The Empty Chair
now draws only when there is room in her hand. Her two spare sets win as often as before (22 and 17 of 24 runs).

## Runs won

The same 12 runs (6 a road, same seeds) before and after: 109 -> 290 of 360 in all. The champions were picked because
they did badly in those very runs, so a part of the rise is luck evening out; new rating runs will say how much.

| Champion | Before | After |
|---|---|---|
| Ulla Barrowmother | 1 | 10 |
| Durga Scale-Smith | 1 | 7 |
| Garrow Thane | 3 | 6 |
| Nim | 2 | 10 |
| Orvanne, the Last Echo | 2 | 9 |
| Gilda Rivetbright | 6 | 11 |
| Warlord Ulfra Gorehelm | 5 | 8 |
| Brother Benedikt of the Lightforge | 2 | 10 |
| Dr. Ignatius Pike | 3 | 9 |
| Smelter Hulda | 4 | 8 |
| Silas Crowe | 3 | 11 |
| Saint Odile the Bellwarden | 3 | 10 |
| Ada Vance | 2 | 9 |
| Kaz Moreno | 2 | 7 |
| Madame Zell | 5 | 12 |
| Kenzo Matsuda | 3 | 11 |
| Grady Burke | 4 | 9 |
| Queen Nefrekka | 3 | 7 |
| Treasurer Livia Coinwright | 6 | 9 |
| Hinako Sorano | 3 | 12 |
| Ixa Thrumm | 3 | 11 |
| Quenna Halloway | 4 | 12 |
| Vosk the Overclocker | 4 | 11 |
| Bridget Kane | 4 | 7 |
| The Unburdened | 6 | 10 |
| Hrafa Stormstride | 7 | 10 |
| Marshal Ottavia Linewright | 5 | 11 |
| Kessa-9 | 5 | 9 |
| Kilnmother Hadda | 4 | 12 |
| Hrodna Skullbreaker | 4 | 12 |

## Ratings on a kept scale

Until now a mark was a champion's place in the roster of the day, so a tenth of the champions was always rated D,
however strong. The roster as measured on 24 December is the scale now (tools/champion_ratings_scale.json): a champion
that gets better climbs and nobody else moves. When a balance change moves the whole game, rate everybody again and run
`python3 tools/champion_ratings.py build <files> rescale`.

Everybody was rated again on the evening of 25 December, with the battle changes of that day in, and the scale taken
afresh (297 champions, three star sets, 12 runs a test: 49,896 runs). The 30 lifted champions, own star set:

| Champion | 24 December | Now | Letter |
| --- | --- | --- | --- |
| Ulla Barrowmother | 1.3 | 4.0 | C |
| Durga Scale-Smith | 1.9 | 4.3 | C |
| Garrow Thane | 2.2 | 3.7 | D |
| Nim | 2.4 | 5.1 | C |
| Orvanne, the Last Echo | 2.5 | 5.4 | C |
| Gilda Rivetbright | 2.7 | 8.0 | A |
| Warlord Ulfra Gorehelm | 2.8 | 4.2 | C |
| Brother Benedikt of the Lightforge | 2.9 | 6.4 | B |
| Dr. Ignatius Pike | 3.0 | 4.5 | C |
| Smelter Hulda | 3.0 | 3.5 | D |
| Silas Crowe | 3.1 | 6.3 | B |
| Saint Odile the Bellwarden | 3.2 | 5.2 | C |
| Ada Vance | 3.2 | 5.8 | B |
| Kaz Moreno | 3.3 | 4.6 | C |
| Madame Zell | 3.3 | 9.6 | S |
| Kenzo Matsuda | 3.4 | 6.8 | B |
| Grady Burke | 3.5 | 5.3 | C |
| Queen Nefrekka | 3.5 | 5.2 | C |
| Treasurer Livia Coinwright | 3.5 | 5.7 | B |
| Hinako Sorano | 3.6 | 6.2 | B |
| Ixa Thrumm | 3.6 | 7.6 | A |
| Quenna Halloway | 3.7 | 7.3 | A |
| Vosk the Overclocker | 3.7 | 6.6 | B |
| Bridget Kane | 3.7 | 5.3 | C |
| The Unburdened | 3.8 | 6.2 | B |
| Hrafa Stormstride | 3.8 | 5.8 | B |
| Marshal Ottavia Linewright | 3.8 | 6.5 | B |
| Kessa-9 | 3.9 | 4.3 | C |
| Kilnmother Hadda | 3.9 | 7.1 | A |
| Hrodna Skullbreaker | 3.9 | 6.4 | B |

28 of the 30 are out of D. Garrow and Hulda climbed but stay there. With a fresh scale a tenth of the roster is rated D
again by definition, so other champions stand there now although nothing of theirs was changed: Sol (1.3), Mae (1.9), Ostrag (2.2),
Mirabel (2.4) and Sythrix (2.5) are the lowest.
