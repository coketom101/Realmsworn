# Roadmap
Updated 2026-12-18 for version 2.6.7. Legend: [x] built and tested, [~] built with known limits, [ ] not started.
Release history: docs/releases/. What each piece of work did: PROGRESS.md. Open problems: KNOWN_ISSUES.md.

## Phases of the project brief
- Phase 1 Foundation: [x] project structure, Git and GitHub with CI on every pull request, architecture docs, content
  schemas and two validators (Python and in-game), test runner (Godot suites in three CI parts plus pytest), saves
  with backups and migration.
- Phase 2 Combat prototype: [x] mana and spell mana, units, attacks and blocks, the spell stack, priority, Nexus, AI,
  playable battles.
- Phase 3 Effect engine: [x] triggers, conditions, targets, effects, limits, value expressions and counters, one
  effect queue with a loop guard, 321 keywords (70 base), branching level-ups, equipment, landmarks, countdowns,
  everywhere buffs, rules versions so old saves replay the same (Combat.RULES 7).
- Phase 4 Path of Champions-style play: [x] 287 original champions with starting decks, champion spells, support
  cards, signature relics, six star powers, Marks and final forms; relics, card items, adventure powers, branching
  maps, rewards, shops, healers, events, traders, mid-bosses and two-phase final bosses.
- Phase 5 Progression: [x] champion levels 1-50 and Mastery, constellations with bonus stars and prestige tiers,
  currencies, relic and treasure levels to 10, quests, achievements, legend levels, unlocks one region per win.
- Phase 6 Studio: [x] editors for cards, champions (forms, stars, deck, relics), powers, relics, items, keywords,
  decks, battles, rewards, quests, constellations and adventure maps, with the visual rule builder, undo/redo,
  validation, playtest and export as a pack.
- Phase 7 Content: [x] Expansion 1, Worlds Beyond (10 sets of 10), three Astralab packs, Hellbreak, Void War, the
  Forgotten One; 41 adventures from 1 star to Nightmare 10.
- Phase 8 Advanced: [x] sandbox and champion test bench, simulation and balance tools, AI levels and personalities,
  generated maps and modes, mod (pack) manager, power dials (Power Fantasy and Balanced).
- Phase 9 Polish: [x] painted art for every card, power and relic, music and sound for every region, animations and
  painted effects, phone layouts (sideways and upright), Windows and Android builds with in-game updates.
  [~] still being tuned in rounds: UI (PROGRESS.md "UI pass toward 10"), game feel ("Game feel toward 10") and
  gameplay engagement (docs/balance/engagement_2026-12-12.md).

## Next (ranked 2026-12-18, waiting for Thomas's pick)
1. A real-device playtest checklist: the Light renderer, haptics, the upright layout, Android save to file, PC
   update and downloads, the 2.6.7 changes.
2. Balanced power: stars cost more enemy threat than they give; Champion's Call sleeps until Round 3.
3. Battles left half way restart after an update that changed content (content is not frozen per battle).
4. Weak-champion buff round (Balanced and Nightmare outliers, Nightmare first-battle deck-outs).
5. Android developer verification (needs a new signing key before registering; the committed key is public).
6. Voice lines and more music after the ElevenLabs credit reset (7 January).
7. Hard AI planning across rounds.
8. Snares face down on the board, drag-to-target Signature Moves, a lane unfold animation.
9. Store listing and an itch.io page.

## Code health (refactor rounds)
- 2026-12-11: main.gd, menu_screens.gd, adventure_screens.gd and studio_screen.gd split into parts; dead-code test.
- 2026-12-18: second round (content validator in layers; more to follow). combat.gd, adventure_run.gd,
  ai_player.gd and card_widget.gd are split only when no other thread is changing them.
