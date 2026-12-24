# Roadmap
Updated 2026-12-24 for version 3.1. Legend: [x] built and tested, [~] built with known limits, [ ] not started.
Release history: docs/releases/. What each piece of work did: PROGRESS.md. Open problems: KNOWN_ISSUES.md.

## Phases of the project brief
- Phase 1 Foundation: [x] project structure, Git and GitHub with CI on every pull request, architecture docs, content
  schemas and two validators (Python and in-game), test runner (Godot suites in three CI parts plus pytest), saves
  with backups and migration.
- Phase 2 Combat prototype: [x] mana and spell mana, units, attacks and blocks, the spell stack, priority, Nexus, AI,
  playable battles.
- Phase 3 Effect engine: [x] triggers, conditions, targets, effects, limits, value expressions and counters, one
  effect queue with a loop guard, 331 keywords (70 base), branching level-ups, equipment, landmarks, countdowns,
  everywhere buffs, rules versions so old saves replay the same (Combat.RULES 7).
- Phase 4 Path of Champions-style play: [x] 297 original champions with starting decks, champion spells, support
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
- Run and world features (3.0): [x] Ultimates, Chains and boss guards, perfect timing, last stand, day and night, giant
  bosses, the Hunter, road rivals, grudge foes, wild monsters, living battlefields, missions, Portents, recruited elites,
  card fusion, Gilded cards, heists, bounties, the Relic Forge, the Encroaching Dark, stronghold and expeditions; each
  has a switch and is introduced one at a time.
- Phase 9 Polish: [x] painted art for every card, power and relic, music and sound for every region, animations and
  painted effects, phone layouts (sideways and upright), Windows and Android builds with in-game updates.
  [~] still being tuned in rounds: UI and UX (PROGRESS.md "UI pass toward 10", "UX round"), game feel ("Game feel
  toward 10"), gameplay engagement (docs/balance/engagement_2026-12-12.md) and Balanced power (docs/balance/).

## Next (updated 2026-12-18 evening; scorecard https://claude.ai/artifact/AxSiGyJcY911jXxLny57Rx, 8.6/10)
Done today from the morning list: Balanced stars (PR 462), half-played battles keep their content (PR 456), weak
champion buffs and Balanced first roads (PRs 467, 471, 472), content checker hardening (PR 473).
1. A real-device playtest (checklist doc of 2026-12-18): the Light renderer, haptics, the upright layout, Android
   save to file, PC update and downloads, everything new in 3.0 (perfect timing taps, the living map, the new battle screen).
2. Faster opening of the slowest screens (packs, studio, Codex), and a living map that draws as fast as the plain one.
3. Android developer verification (needs a new signing key before registering; the committed key is public).
4. Voice lines and more music after the ElevenLabs credit reset (7 January).
5. Hard AI planning across rounds (tried 2026-12-18 with no gain in bot play; needs human playtests).
6. Snares face down on the board, drag-to-target Signature Moves, a lane unfold animation.
7. Store listing and an itch.io page; Windows code signing.

## Code health (refactor rounds)
- 2026-12-11: main.gd, menu_screens.gd, adventure_screens.gd and studio_screen.gd split into parts; dead-code test.
- 2026-12-18: second round (content validator in layers; more to follow). combat.gd, adventure_run.gd,
  ai_player.gd and card_widget.gd are split only when no other thread is changing them.
