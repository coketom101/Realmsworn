# The Encroaching Dark: how much harder is a dark road? (2026-12-22)

Simulated players, Power Fantasy (`power=story enemy=weaker`), Ultimates, Chains and Perfect timing on, 40 champions, every
champion on run seeds of its own. Command:
`python tools/balance_sweep.py <adventure> <runs> sample=8 level=30 stars spread heroics timing power=story enemy=weaker [dark=0|1|2] [dawn=1|2]`
(`dark`: Dusk, Night, Midnight; `dark_curse=<id>` after it plays one curse only; `dawn`: with the land's lasting perk.)

First numbers (enemy Nexus +10/20/30%, Walking Shadows from Round 1, No Grave Holds from Round 3):

| Road | plain | Night | Midnight | Midnight with perk II | Night's land, freed |
|---|---|---|---|---|---|
| Frostmere (3 stars, level 15) | 52 of 52 | 49 of 52 | 48 of 52 | - | 52 of 52 |
| Crown of Ash (5 stars) | 37 of 40 | 31 of 40 | 29 of 40 | 39 of 40 | - |
| Nightmare Ashen Road | 16 of 40 | 14 of 40 | 15 of 40 | - | - |

One curse at a time on the Crown (Night): Walking Shadows 29 of 40, No Grave Holds 31, Starless Hour 33. The Nexus was
not what cost runs (+30% or +22% at Midnight: 29 and 28 of 40), the curses that put units on the enemy board early were.

What changed: Walking Shadows waits for Round 3, No Grave Holds for Round 4, and the Nexus of Power Fantasy goes up by less.
With that (Nexus +14% at Midnight), 80 runs each on the Crown: 72 of 80 plain (90%), 62 of 80 at Midnight (77.5%). The Nexus
was then set a little lower still: +5/7/10% on Power Fantasy, +4/7/10% below it.

- A dark road is meant to be the harder choice: it pays 25 to 60% more, offers one more choice in every reward, and the
  first two levels have one curse only. No road has to be played while the Dark holds it.
- The lasting perks more than make up for it: the second rank took Midnight on the Crown to 39 of 40.
- The Nightmare's 40% without any Dark is the overhaul's own problem, handled in the balance thread.
