# Stronghold: what a finished keep does to win rates (2026-12-22)

40 champions, one run each on their own seeds, level 30, all stars, Power Fantasy, Weaker enemies, Ultimates and perfect
timing on (`python tools/balance_sweep.py <adventure> 1 sample=8 level=30 stars spread heroics timing power=story
enemy=weaker [keep=5]`).

| Road | No stronghold | Every room at level 5 |
| --- | --- | --- |
| Crown of Ash (5 stars) | 37 of 40 (92.5%) | 40 of 40 (100%) |
| Nightmare: Ashen Road | 16 of 40 (40%) | 22 of 40 (55%) |

- `keep=5` is the end of the road: 600 stone, about fifty adventures. Most players stand in between for a long time.
- Three more wins of 40 on Crown of Ash are within what 40 runs can tell apart, and Nightmares were below their target
  range before, so enemies get no answer to the stronghold. The re-check before the release should include `keep=5`; if
  roads with 5 stars stay above 97%, answer with enemy Nexus (never by taking perks away).
- Extra choices (one more card, item and power) are the smaller part for the bot, which picks among them simply. A person
  gets more out of them.
