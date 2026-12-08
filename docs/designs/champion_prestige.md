# Champion prestige tiers

Thomas, 2026-12-07: a champion with every star power fully upgraded can prestige back to 0 stars and climb four
tiers, Bronze, Silver, Gold and Diamond, of "game breaking" star powers, with bonus stars and Champion Marks
powered up too. Every adventure gets a matching prestige difficulty. No art: the star icons get tier rings.
Approved design (Claude Doc): https://claude.ai/artifact/9x9xsMgfi3MEZ7QftSwnAa

## Champion tiers (built, src/progression/prestige.gd + progression.gd)
- Prestige needs every main star and bonus star of the active constellation lit at the current tier
  (`Progression.why_cannot_prestige`, `prestige`). Free stars (sandbox, "all stars") cannot prestige; they test a
  tier through the setting `prestige_test_tier`.
- Only the tier's star count resets. A star not yet bought at the new tier plays its previous tier's version
  (`node_tier`), so the champion is never weaker. `stars()` stays 6 (Mark slots, Journey legs);
  `prestige_stars()` is the tier's count. Normal unlocks are kept in `profile.constellations`.
- Tier stars cost the node's price times `cost_mult` (`node_cost`).

## Tier versions
| Tier | Numbers that help you | Triggers | Summons and revives | Slot extra |
| --- | --- | --- | --- | --- |
| Bronze | x2 | once | as printed | 2-star: +1 mana gem |
| Silver | x3 | twice | as printed | 2-star: +1 spell mana each Round Start |
| Gold | x5 (was x4) | twice | +1 unit | 4-star: Game Start draw the champion, it costs 1 less |
| Diamond | x6 | three times | +1 unit | 6-star: Game Start summon the champion levelled once |

- Applies to main star powers, bonus star powers, items (star items, Blessing, Discovery, Legend, signature) and
  both Champion Marks (at the champion's tier). Bounty Star: +1 reroll per tier, shop discount +10 per tier (max 65).
- Never scaled: damage to your own side, costs, counters. Never repeated: draws (Thomas: triggered draws once a
  round), cards made in hand (no hand clog) and one-off changes (`Prestige.NO_REPEAT`).
- Tier versions are never offered (weight 0, no universal/node_effect) and the Codex skips them.

## Prestige adventures (built, AdventureRun + Progression.apply_run + adventure setup)
- The setup page footer shows a dial (PrestigeDial, PrestigeTier_<n>) from Normal up to the champion's tier once it
  has prestiged; main.start_adventure/start_journey take `prestige` and check `Progression.why_no_prestige_run`.
  The run keeps state "prestige". Modes keep Normal.
- Enemies (AdventureRun.PRESTIGE_ENEMY, per adventure "prestige_enemy" {field: [5 numbers]}): Nexus x1/1.5/2/3/4
  (on top of its growth), unit and champion stats x1/1.4/1.8/2.4/3.2 and effects x1/1.3/1.6/2/2.6 (multiplying the
  threat numbers), +0..4 starting gems (max 10), extra enemy powers rolled from the stop type's enemy effect pool
  (encounter 0/0/0/1/2, elite 0/0/1/1/2, boss 0/1/1/2/2; seeded by run and stop).
- Rewards: currencies and XP x `reward_mult` (1.5/2/2.5/3), won prestige Nightmares + `nightmare_nova` nova crystals.
- Sims: tools/simulate_adventure.gd and tools/balance_sweep.py take prestige=N (champion tier N with "stars", and a
  tier N adventure), or champ_tier=N / adv_tier=N.
- First check (2026-12-07, 8 base champions x 2 runs, Nightmare Crown, level 30, Story, enemy weaker): Normal 15/16,
  Bronze champion in Bronze 14/16, fresh prestige (Normal stars) in Bronze 5/16, Diamond in Diamond 11/16. Full
  roster sims and tuning wait for the star uniqueness rewrite (target: own tier ~60%, fresh prestige ~30%).

## The look (built, part 3)
- src/ui/prestige_look.gd: tier colours and draw_ring (Bronze copper rim, Silver bright rim with a glint, Gold
  doubled rim with a shine arc, Diamond faceted ice rim with sparkles), all drawn in code, no art.
- Constellation page: every star and bonus star wears the ring of the tier its power plays at (StarChart.set_prestige,
  node tiers from Progression.node_tier); the portrait gets the tier ring; the plate pips show stars lit again in the
  tier colour (the rest in the tier below's) and "<TIER> PRESTIGE" under them. Star words show the tier version and
  which tier plays until it is lit again; costs come from Progression.node_cost.
- PRESTIGE button over the star details once every star and bonus star is lit (then a disabled tier badge that
  says what is left); PrestigeConfirm (PrestigeGo / PrestigeCancel) explains the next tier before anything happens.
- Badges (Thomas, 2026-12-07: region icon recoloured): src/ui/prestige_badge.gd draws the champion's region crest
  (src/ui/region_icon.gd, loaded by path, so it lights up when the region crests merge) in the tier colour with a
  shader, inside the tier ring; a drawn shield stands in without a crest. On the champion page, the setup page, the
  champion choice portraits (with tier frame and tier pips) and the Journey picks. Star rows: StarRow.for_champion.
- Tier words: a number that both grows and stays in the same text (Veyra's "Deal 1 to all allies, then grant them
  +1|+0") is never rewritten; a line lists what grows instead.
- Screens: tools/prestige_shot.gd <stars|confirm|champion|choice> <out.png> tier=N lit=N [phone 2400 1080].

## Badges in runs (built)
- Adventure title bar: a badge beside Back in the run's prestige difficulty (else the champion's tier), and the
  adventure line starts with "<TIER> PRESTIGE". Battle name plates: YOU wears the champion's tier, ENEMY the run's
  difficulty (drawn shield, no crest). Screens: `tools/prestige_shot.gd -- map|battle <out.png> tier=N wait=400`.

## Tier sims and tuning (2026-12-07, after 2.3, current stars)
26 champions from every pack (base, Expansion 1, Worlds Beyond, Astralab) x 2 runs, Nightmare Crown, level 30,
every star, Story, enemy weaker (`python tools/balance_sweep.py base:adv_nightmare_crown 2 level=30 stars power=story
enemy=weaker only=<list> prestige=N`, or `champ_tier=N adv_tier=M`). 52 runs per line, so about +-7 points of noise.
- Before tuning: Normal 85%, Bronze 58%, Silver 75%, Gold 46%, Diamond 52%; fresh Bronze (Normal stars in a Bronze
  adventure) 21%, fresh Diamond (Gold stars in Diamond) 33%.
- Tuned PRESTIGE_ENEMY: Silver Nexus x2.0 -> x2.3, stats x1.8 -> x2.0, effects x1.6 -> x1.75; Gold Nexus x3.0 -> x2.7,
  stats x2.4 -> x2.2, effects x2.0 -> x1.9. After: Silver 67%, Gold 62%. Bronze and Diamond left as they were.
- Re-check after the star uniqueness rewrite (step 4) lands, since tier versions are built from the stars.

## Re-tune on the unique stars (2026-12-07, after star step 4, PR 218)
Same 26-champion sweep (list in the PR), now 4 runs each = 104 runs per line (about +-5 points).
- Before: own tier Normal 87%, Bronze 70%, Silver 67%, Gold 60%, Diamond 58%; fresh (one tier below in the tier's
  adventure) Bronze 22%, Silver 36%, Gold 53%, Diamond 30%.
- Fresh Gold at 53% showed the Gold stars barely beat the Silver ones (same "twice", x4 vs x3). Gold numbers now
  grow x5 (a buff, never a nerf), and the enemies follow: Silver Nexus x2.3 -> x2.5, effects x1.75 -> x1.8; Gold Nexus
  x2.7 -> x3.0, stats x2.2 -> x2.35, effects x1.9 -> x2.0. Bronze and Diamond unchanged.
- After: own Silver 64%, Gold 61% (Bronze 70%, Diamond 58% unchanged); fresh Silver 34%, Gold 39%, Diamond 37%.
  Fresh Bronze stays 22%: raising Bronze enemies would make the first prestige step harsher, so it is left.
- Thyra Glasswinter, Odran Rimeborn and Hinako Sorano get their unique stars in a later PR; their tier versions
  follow on their own (built on demand).
