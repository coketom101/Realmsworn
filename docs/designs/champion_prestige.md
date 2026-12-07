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
| Gold | x4 | twice | +1 unit | 4-star: Game Start draw the champion, it costs 1 less |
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

## Still to build
- Look: copper, silver, gold (shine) and diamond (prismatic) rings drawn in code on star, bonus star and Mark
  icons; Prestige panel; tier badges on portraits, adventure tiles and the battle name plate. Badges (Thomas,
  2026-12-07): the champion's own region crest (src/ui/region_icon.gd, region icons thread) recoloured per tier.
