# Living battlefields: do burning, frozen and flooded lanes favour a side? (22 Dec 2026)

Bot runs with `heroics` on (Ultimates, chains, guards), Deck Bonds and every run its own seeds. Normally about a quarter
of the battles have living ground; `ground_chance=100` puts it in every battle, which shows the effect about three times
as clearly.

| adventures won | without | living ground in every battle |
|---|---|---|
| Nightmare Crown of Ash, level 30, max stars, Balanced (96 runs) | 34.4% | 34.4% |
| the same on Power Fantasy, the default (76 runs) | 32.9% | 31.6% |
| The Crown of Ash, level 30, max stars, Balanced (72 runs) | 83.3% | 79.2% |
| Ashen Road, level 1, no stars, Balanced, easy AI (287 champions) | 78.0% | 70.4% |
| the same after the fix below | 78.0% | 77.0% |
| Ashen Road, level 1, no stars, Balanced, normal AI (287 champions) | 28.6% | 18.1% |
| the same after the fix below | 28.6% | 24.4% |

On Power Fantasy won battles end half a round sooner (4.7 to 4.0 at bosses), because both sides hit harder.

A strong champion gains as much from the ground as its enemies. A brand-new one lost more, nearly all of it at bosses:
harder strikes and leaking damage help whoever has the bigger units. By Thomas's rule nothing was taken from the player:

- the bosses of 1- and 2-star roads keep plain ground (`LivingGround.BOSSES_FROM`);
- other enemies on living ground have 20% less Nexus and 10% smaller stats and effects while the champion has no powers,
  less and less until six powers count for the run (`LivingGround.EASE`).

Measure again with `python tools/balance_sweep.py <adventure> <runs> ... heroics bonds spread ground ground_chance=100`
(`ground_nexus=`, `ground_power=` try other numbers).
