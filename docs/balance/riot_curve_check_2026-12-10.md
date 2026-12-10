# Riot curve check (patch-notes research idea 8)

Compares the shape of our player units with the original game's collectible followers, from Riot's public Data Dragon card files (sets 1-9). Only per-cost aggregates are kept; no card, name or text is copied. Made by `python tools/riot_curve_check.py` (cache outside the repo).

Riot followers: 853. Our player units: 2192.

Plain ratio = Riot followers with no rules text, scored by our own card_curve scorer (stats + our keyword values) as a share of our curve. Our ratio = the median card_curve ratio of our player units.

| Cost | Riot followers | Riot median P+H | Riot with keyword | Riot plain (n) ratio | Our units | Our median P+H | Ours with keyword | Our ratio |
|---|---|---|---|---|---|---|---|---|
| 0 | 4 | 3.5 | 50% | - | 0 | - | - | - |
| 1 | 105 | 3 | 43% | (21) 0.82 | 407 | 3 | 62% | 1.15 |
| 2 | 180 | 4 | 46% | (14) 0.96 | 628 | 5 | 58% | 1.10 |
| 3 | 168 | 5 | 40% | (19) 0.86 | 511 | 6 | 62% | 1.11 |
| 4 | 137 | 7 | 39% | (10) 0.85 | 350 | 8 | 76% | 1.17 |
| 5 | 94 | 8.5 | 49% | (10) 0.96 | 167 | 10 | 84% | 1.20 |
| 6 | 71 | 10 | 49% | (5) 0.80 | 81 | 12 | 89% | 1.25 |
| 7 | 37 | 11 | 73% | (3) 0.95 | 33 | 14 | 97% | 1.28 |
| 8+ | 57 | 13 | 63% | (1) 0.96 | 15 | 17 | 100% | 1.34 |

## Reading

- Riot's plain followers sit at a median 0.91 of our curve across costs, so our curve line is close to the original's own baseline.
- Cost 2: our median Power+Health is 5 against 4 (+25%).
- Cost 7: our median Power+Health is 14 against 11 (+27%).
- Cost 8+: our median Power+Health is 17 against 13 (+31%).
- Our player units sit a median +31% over the original's plain baseline (meant: player cards are "high and strong"; Power Fantasy is never cut for this).
- Cost 6+ is 6% of our units against 19% of the original's followers: big units are rarer in our pools.
