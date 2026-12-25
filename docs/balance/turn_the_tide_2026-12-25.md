# Turn the tide: how often, and does it make runs easier? (2026-12-25)

A comeback goal (src/engine/turn_tide.gd) appears when you start a round badly behind; doing it draws 1 and gives 3 mana
back. Measured with `tools/simulate_adventure.gd` and everything the real game has on (`live`), on The Ashen Road
Nightmare, level 30, all stars, weak-player bots (`enemy_ai=easy bonds treasure=fit spread`), 30 champions (shard 5/10),
the same runs with goals and with `no_tide`.

| Setting | Won with | Won without | Goals | Done |
|---|---|---|---|---|
| Balanced | 25/30 | 23/30 | 80 (2.7 a run) | 48 |
| Power Fantasy | 29/30 | 30/30 | 15 (one in two runs) | 7 |

- The difference is within luck at this size (30 runs: about 10 points either way on Balanced), so no enemy number changed.
  Should a bigger check show a real lift on Balanced, answer with enemy Nexus, not with a smaller reward.
- First numbers were too shy (Nexus at most 55% full, or a board twice yours): one goal in ten Power Fantasy runs, and
  "defeat 2" was done 2 times of 11. The line for "badly behind" is higher now, and the goals ask for one unit unless
  their board has four or more.
- Not measured: how it feels to a person. Bots count the goal as worth a card and its mana, no more.
