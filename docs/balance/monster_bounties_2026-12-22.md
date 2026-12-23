# Monster bounties: how hard is a hunt? (2026-12-22)

Simulated players on the hunt's own road (mode `base:mode_hunt`: about eight stops, the monster half way and again in its
lair), Ultimates and Chains on (`heroics`), another monster every run. Command:
`python tools/balance_sweep.py base:mode_hunt 1 jobs=2 sample=6 level=30 stars power=story enemy=weaker heroics tool=<right|wrong|never> [rank=N]`

- `right`: the player brings the tool the monster fears.
- `wrong`: a wrong one, crossed out in the first fight, then the right one to the lair.
- `never`: wrong ones only.
- `rank=N`: a monster already slain N times.

| Player | Case | Monsters slain | Rounds a monster fight takes | Battles lost |
|---|---|---|---|---|
| Level 30, max stars, Power Fantasy | wrong | 47 of 50 | 5.5 | 29 |
| | right, slain 3 times before | 45 of 50 | 5.4 | 48 |
| Level 30, max stars, Balanced (*) | wrong | 43 of 44 | 7.4 | 10 |
| Level 10, 2 stars, Power Fantasy (*) | right | 30 of 30 | 6.3 | 13 |
| | wrong | 30 of 30 | 6.8 | - |
| | never | 30 of 30 | 6.8 | 12 |
| The same players on Gearhaven Undercity (*) | no hunt | 26 of 30 | - | 16 |

(*) measured before the right tool's wound was raised from a twelfth to a ninth of the monster's Nexus.

- A hunt is won about nine times in ten, and a lost one costs only the way: clues and crossed-out tools stay. Battles are
  lost on the way (almost all to the monster itself), so revives do get used.
- The right tool is a help, not a must. It takes the monster's hide power away, and its two cards wound it for a ninth of
  its Nexus each. Coming too early costs a longer fight and pays 50% (two clues) or 25% (three clues) more.
- A monster that comes back is harder each time (Nexus +20%, bite +10%) and pays 25% more, up to five times.
- The samples are small: 30 to 50 hunts a row, so a difference of three or four hunts means nothing.

Knobs: NUMBERS in tools/bounties_batch1.py (`sighting`, `lair`, `bite`, `rank_*`), WEAK for the right tool's wound.
