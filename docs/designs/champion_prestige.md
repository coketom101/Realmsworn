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

## Still to build
- Prestige adventures: a tier dial on adventure setup (up to the champion's tier), enemy Nexus x1.5/2/3/4, stats
  x1.4/1.8/2.4/3.2, effects x1.3/1.6/2/2.6, +1..4 gems, extra enemy powers; rewards `reward_mult` and
  `nightmare_nova`; sims with tools/balance_sweep.py (target: own tier all stars ~60% top Nightmares, fresh prestige
  ~30%). Waits for the star uniqueness rewrite.
- Look: copper, silver, gold (shine) and diamond (prismatic) rings drawn in code on star, bonus star and Mark
  icons; Prestige panel; tier badges on portraits, adventure tiles and the battle name plate. Badges (Thomas,
  2026-12-07): the champion's own region crest (src/ui/region_icon.gd, region icons thread) recoloured per tier.
