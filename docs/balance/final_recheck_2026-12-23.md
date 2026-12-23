# Last balance check before the release (23 Dec 2026)

Every feature of 22 and 23 December is in main: this is the whole game as it will ship. Bots play both sides, easy enemy
AI, Deck Bonds, a fitting treasure, everything in LIVE on (`python tools/balance_recheck.py sample=3`: every third
champion, 104 runs a number; good to about 4 points either way).
Rule (Thomas): never weaken a champion or the player. Too easy: stronger enemies, on Power Fantasy with Nexus only.

## Runs won

| Setting and road | Before this check | Now | Target |
|---|---|---|---|
| Power Fantasy, 1-star, level 1 | 100% (everything on), 99.0% (what a new player has) | 98.1%, measured as a new player | 85-98 |
| Power Fantasy, 2-star, level 8 | 98.1% | 99.0%, measured as a new player | 85-98 |
| Power Fantasy, 3-star, level 15 | 96.2% | unchanged | 85-98 |
| Power Fantasy, 5-star, max stars | 89.4% | unchanged | 80-97 |
| Power Fantasy, Nightmare 8, max stars | 76.0% | unchanged; 77.8% of all 297 | 65-90 |
| Balanced, 1-star, max stars | **99.0%** | 94.2% | 75-95 |
| Balanced, 5-star, max stars | 84.6% | unchanged | 70-90 |
| Balanced, Nightmare 8, max stars | 71.2% | unchanged | 55-75 |
| Balanced, Nightmare Crown (10), max stars | 58.7% | unchanged; 55.9% of all 297 | 50-60 |

"Balanced, player does nothing" is won 2.9% of the time (0-10). The Nightmare Crown on Power Fantasy, which has no
target, is up from 34% to 47% (100 runs): the last stand and the monsters help.

## A finished stronghold (every room at level 5, about fifty adventures)

| Setting and road | No stronghold | Finished, no answer | Finished, with the answer | Target |
|---|---|---|---|---|
| Power Fantasy, 5-star | 89.4% | **99.0%** | 95.2% | 80-97 |
| Power Fantasy, Nightmare 8 | 76.0% | 86.5% | 81.7% | 65-90 |
| Balanced, 5-star | 84.6% | 88.5% | not run again | 70-90 |
| Balanced, Nightmare 8 | 71.2% | **77.9%** | 72.1% | 55-75 |
| Balanced, Nightmare Crown (10) | 58.7% | **70.2%** | 55.8% | 50-60 |

The answer is `AdventureRun.KEEP_ANSWER`: enemy Nexus +60% on Power Fantasy, +70% on Balanced for a finished one, less for
what is still a ruin. How it was found:
- Balanced: +30% gave 75.0% and 69.2% (Nightmare 8, Crown), +60% gave 72.1% and 60.6%. 4% more strength on top of +30%
  changed nothing (69.2%), so it is Nexus alone.
- Power Fantasy, 5-star: +33% gave 97.1%, +70% gave 95.2%.

## Balanced, 1- and 2-star roads
The strength answer to Ultimates and Chains goes from +24% to +48% there (row `easy`; +36% changed nothing, +48% gave
94.2%; +45% Nexus instead of +20% gave 99.0%). It grows with the star powers a champion holds, so a new one never sees it.

## Power Fantasy, the first two roads
Won 98 and 99 times in 100, at the line of 98 (one or two lost runs of 104). Nexus does not move them (up to +70% tried on the
2-star road: 98.1%), and more strength is what this setting is not for. They are a new player's first roads, played by a
bot that never misreads a card, so they stay as they are. The check now plays them with only the features open by then
(assets/intro/features.json), not with everything.

## Harder and shorter roads

| | Power Fantasy | Balanced |
|---|---|---|
| The Dark at Midnight, 5-star | 84.6% | 70.2% |
| The Dark at Midnight, Nightmare 8 | 69.2% | 57.7% |
| The Dark at Midnight, Nightmare Crown | not run | 38.5% |
| Bounty hunt, right tool, max stars (60 runs) | 98.3% (rank 3: 98.0%) | 95.0% |
| Heist, loudest plan, max stars (60) | 98.3% | 93.3% |
| Grand heist, loudest plan, max stars (60) | 91.7% | 76.7% |
| Heist, loudest plan, level 10 with 2 stars (60) | 100% | not run |
| Heist, loudest plan, level 5 without stars (37) | 43% | 30% |

Left as they are. The Dark is meant to be harder and can be passed by; a hunt is the pay-off of several adventures; a
heist's risk is the bag you lose, which is real for a new champion and in the grand heists.

## A freeze the bots found
One hunt never finished. Vrell's Hive drones hand their keywords to every ally when they die, stacks included, so a
swarm with Brood doubled its stacks with every death: after a few rounds one Broodling held billions, and "summon a
Broodling per stack" ran for ever at Round End. Stacks now stop at 999 (`Combat.MAX_STACKS`, tests/suites/runaway_stacks.gd).

These runs were made just before the bug sweep (PR 512) joined; it changed how the AI reads random amounts, not its choices
otherwise.

Not measured: prestige runs, the Ascent, Heroic and Mythic power, forged relics.
