# Ascent, Deck Bonds, boss phases and treasures together (2026-12-11)

Thread "Balance the Ascent, Deck Bonds and boss phases". The systems that had just merged (the Ascent, PR 326;
Deck Bonds, PR 324; boss phases, PR 327; distinct stars, PR 325; treasures, PR 322), measured together on top of the
run pacing PR 332 (mid-boss recovery, Regen, mid-boss pools, enemy rules 7). Thomas's rule: never weaken champions
or the player; tune enemies.

All numbers: `tools/balance_sweep.py <adventure> 2 sample=4` (72 champions x 2 runs) unless noted, level 30, every
star, `enemy_ai=easy`, a carried treasure (`treasure=fit`) and Deck Bonds on (`bonds`), the game's defaults.
"Power Fantasy" = `power=story enemy=weaker`, "Balanced" = `dials=balanced`.

## Tools

- `simulate_adventure.gd` `bonds` turns Deck Bonds on (the game's default setting; sims had them off), and with
  `rounds` prints the bond tiers runs ended with, battles lost per stop type and per stop. `balance_sweep.py` adds
  them up ("battles lost by stop type", "most battles lost at", "Deck Bonds at run end").
- `spread` gives every champion its own run seeds. Before, every champion played seeds 1..runs, so a whole sweep met
  the same one or two maps and foe rolls. One hard roll then looked like a "wall": in the True Nightmare Crown one late
  elite roll (Blood Moon Duke with the Kingsguard effect) took 196 of 341 lost battles. With shared seeds Balanced
  NM Crown read 41.5%. With `spread` it read 59.2% on the same build.
- The Balanced loop (`tools/balance_targets.json`) now plays with `bonds treasure=fit spread`.

## What the new systems add (Power Fantasy, True Nightmare Crown, shared seeds, sample 2)

| | won |
|---|---|
| bare (no Bonds, no treasure) | 69.8% |
| Deck Bonds + treasure | 74.0% |

Deck Bonds add a few points, not an outlier. The most common bonds at run end are Tough I, Kinship I, Quick Attack I
and Regeneration I. Tier III is rare (Tough III 35 of 288 runs, Kinship III 31). Boss phases don't make a boss a
wall: Nightmare final bosses lost 10-17 battles in 288 runs.

## Balanced (on top of PR 332, Bonds + treasure, spread)

| scenario | before | after (this PR) | target |
|---|---|---|---|
| normal (Ashen Road, 1 star) | 97.9% | 84.7% | 75-90 |
| Undercity (3 stars, sample 2) | 92.4% | (x1.1) | - |
| mid (Crown of Ash, 5 stars) | 91.7% | 87.5% | 70-90 |
| hardest (NM Crown) | 59.2% | 59.2% | 50-60 |

Changes, all on the Balanced enemies step (`content/base/power_dials.json`): 1-2 star roads enemy stats and effects
x1.3 (Nexus stays x1.25), 3-4 stars x1.1, 5-6 stars x1.07. A first try of x1.15 everywhere gave normal 91.7% and
mid 61.5%: small units round, so low roads need a bigger number than high roads. Dials freeze per battle, so saved
battles keep their numbers.

## The Ascent

Before (main, shared seeds): Undercity A0 99%, A10 95%, A20 67%; NM Crown A0 73%, A10 52%, A19 33%, A20 13%. At
A19-20 the Crown's first mid-boss (The Duelist of Ash) was the wall: 193 of 384 lost battles at A20, 101 of 315 at
A19 (11 of them deck-outs), against 6 at A0.

On top of PR 332, with `spread`, the climb was flat on the roads it could be climbed on: Undercity (3 stars) A0, A5,
A10 100%, A15 98.6%, A19 97.2%, then A20 83.3% (Hard AI). Raising the flat +5/+10/+15 enemy Nexus did nothing to
enemies with 50-100 Nexus.

Changes (the Ascent isn't in a release yet, so no rules version):
- **Harder roads for higher levels** (Thomas chose this): a win at Ascent n counts for the climb only on a road from
  `Ascent.ROADS`: 3 stars or more up to A5, 5 stars to A10, 7 stars to A15, Nightmares from A16 (a Nightmare always
  counts). The setup page hint and the locked message name the road.
- **Percent Nexus levels**: A1 enemies +10% Nexus (was +5), A7 +20% and 10% stronger units and effects (was +10),
  A17 +30% Nexus with the same 10% (was +15). On the NM Ashen Road A16 57.6% -> A17 54.2%. New curse mutators `enemy_nexus_percent` and `enemy_power_percent`
  (AdventureRun.encounter_config; the whole enemy Nexus, then power_mult).
- **A19 on the final boss only**: new mutator `final_effects`. A19 adds one more extra effect to the boss that ends
  the map instead of doubling every boss, so a Nightmare's first mid-boss is no longer the wall. Three levels replace an
  earlier one now (A7, A13, A17), and heat is still one per level.

After (Power Fantasy, max stars unless noted):

| road | A0 | A5-A6 | A10 | A15-A16 | A17 | A19 | A20 |
|---|---|---|---|---|---|---|---|
| Undercity (3 stars) | 100 | 100 | 99.3 | 99.3 | 98.6 | 97.9 | 79.9 |
| Crown of Ash (5 stars) | | | 100 | | | 97.2 | |
| Blood Pits (7 stars) | | | 48.6 | | | 54.2 | |
| NM Ashen Road (8) | | | | 57.6 (A16) | 54.2 | 25.0* | 18.1 |
| NM Crown (10) | 87.5 | | 42.4 | | | 18.1* | 4.9* |
| level 15, 3 stars: Undercity / Crown of Ash | 100 | 97.9 (A5) / 96.5 (A6) | 97.2 (CoA) | | | | |

\* measured with A17 at +25% Nexus and +15% strength, before it became +30%/+10%.

Under Power Fantasy the 3- and 5-star roads stay a walk at any level (that is the power fantasy). The ladder starts to
bite on 7-star roads and Nightmares, which is where the road rule now puts A11-20.

## Power Fantasy Nightmares

NM Crown A0, max stars, `spread`: 88.2% on main before PR 332, 87.5% on top of it. The feel pass (2026-12-08) read
62% with shared seeds, so most of the gap is how it was measured, not new player power. Left as it is: the Ascent's
Nightmare levels are now the challenge layer above it. If Thomas wants Nightmares harder at A0, raise them through
`enemy_scaling_from {"8": ...}` (ENEMY_TUNING 8; PR 332 takes 7).

## Re-check on main after PR 332 and the champion identity pass (PR 339)

`python tools/balance_loop.py only=normal_max_stars,mid_max_stars`: normal 83.3% won (75-90), mid 88.5% (70-90),
deck-outs 0.4% / 0.8%. The mid average winning round reads 6.9 against a 7-9 target, as it did before (7.0): fights
end a little fast on 5-star roads, not a win-rate problem.
