# Day and night: how much harder are the nights? (22 Dec 2026)

Bot runs of `python tools/balance_recheck.py` (from the balance branch, PR 501, with its enemy fixes in): every feature
the real game has on, each champion its own map, every third or fourth champion of the roster. "Day" is the same run
without nights. The change is measured over the same champions and maps; a change under about twice its error is noise.

| Setting | Road | without nights | with nights | change | wanted |
|---|---|---|---|---|---|
| Power Fantasy (default) | early, 2 stars (78 champions) | 97.4% | 93.6% | -3.8 (error 3.4) | 85-98 |
| Power Fantasy | mid, 3 stars (78) | 94.9% | 93.6% | -1.3 (3.9) | 85-98 |
| Power Fantasy | late, 5 stars, max stars (104) | 90.4% | 87.5% | -2.9 (3.5) | 80-97 |
| Power Fantasy | Nightmare, max stars (104), first numbers | 77.9% | 68.3% | -9.6 (5.2) | 65-90 |
| Power Fantasy | Nightmare, max stars (104), as shipped | 77.9% | 71.2% | -6.7 | 65-90 |
| Balanced | 5 stars, max stars (104) | 88.5% | 88.5% | 0.0 (3.6) | 70-90 |
| Balanced | hardest Nightmare (difficulty 10), max stars (104), as shipped | 43.3% | 47.1% | +3.8 (5.3) | 50-60 |

- On Power Fantasy nights cost a few points, most in Nightmares; on Balanced the better pay makes up for them. The bots
  walk at random and never think about the hour (they rest at a camp only when they need the healing), so a player who
  picks which nights to walk should do better.
- The hardest Nightmare on Balanced is under its target without nights as well (45% in PR 501's own report), so that is
  not the nights' doing. Two features merged since are not in these runs: the last stand and battles with a mission.
- Fewer or shorter nights were not needed. What Nightmares felt was enemy strength, not health (as PR 501 found), so the
  strongest night effect (The Witching Hour, +1 Power for the whole enemy board every round) stays below Nightmares,
  Black Sky gives Fearsome without the extra Power, and the Nexus-healing one is on in Nightmares too.
- By Thomas's rule nothing was taken from the player: nights only add to enemies, and pay for it.

Numbers: `DayNight.HARDER` (Nexus and strength, Power Fantasy and Balanced apart), `FOE_CHANCE`, `GOLD`; effects and foes
in tools/night_batch1.py. Try others with simulate_adventure.gd `night night_nexus= night_power= night_foes=`.
