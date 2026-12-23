# Coverage report (version 3.0, updated 2026-12-23)
The project brief, section by section, against the game as it is now. "Done" means built and covered by tests;
"Partial" names what is missing. All champions, cards, art and text are original (agreed with Thomas, 2026-12-04):
no Riot names, cards, star powers, relics, text or data are used, so "every PoC champion" is met with an original
roster in the same formula. The first gap audit (version 0.11: 30 of 78 features done) is in git history.

## Combat and rules (brief 3)
- Done: rounds, mana gems, spell mana, attack token, Rally, Scout, free attacks, priority and passing, mulligan,
  board 6, hand 10, Burst/Fast/Slow/Focus spells and skills on one stack, combat tricks back and forth until both
  pass (rules 3), equipment and Forge, landmarks and Countdown, level-ups (also branching paths and final forms),
  transform, create, copy, duplicate, cost and stat changes (temporary, permanent, everywhere), draw, discard, Toss,
  recall, capture, revive, obliterate, Predict-style Foresee and Conjure, alternative wins, deck exhaustion (with a
  spare deck in adventures, rules 7), one champion of a kind in play (rules 5), seeded and replayable battles.
- Rules versions: Combat.RULES (7) gates every rule change, so saved battles replay with the rules they began with.

## Keywords and archetypes (brief 4)
- Done: every keyword the brief lists, under our own rules (content/base/keywords.json, 70 base keywords; 331 with
  the packs). Archetype mechanics are original equivalents (ticking charges, thralls, stances, mechs and pilots,
  traps and snares, moons and seasons, runes, sand-style tokens, spell copies and more); they are named in
  EFFECT_ENGINE.md and CLAUDE.md, never copies of LoR cards.

## Effect engine (brief 5, 16)
- Done: one trigger/condition/target/effect/limit pipeline for cards, champions, relics, items, star powers, enemy
  powers and keywords; once per round/battle/adventure limits; value expressions, custom counters and scaling;
  nested effects; a configurable step budget against loops; imported content validated, never run as code
  (src/content/validator*.gd and tools/validate_content.py). EFFECT_ENGINE.md lists every word.

## Champions and progression (brief 6, 7, 19)
- Done: 297 champions, each with base and levelled forms (plus a final form), starting deck, champion spell, support
  cards, level-up rules, levels 1-50 and Mastery, six star powers, bonus stars, signature relic and slot, own
  Champion Marks, prestige tiers, Journey story, records and achievements. Default level template plus per-champion
  overrides. Currencies, legend levels, quests (daily, weekly, monthly), achievements, normal / faster (x10) / testing
  (x50) / sandbox profiles; no purchases.
- Partial: numbers are our own; no official PoC values are used or claimed.

## Constellations, relics, items, powers (brief 8-11)
- Done: six-star constellations with bonus stars (Blessing, Bounty, Discovery, Wonder, Legend), 3-star stars that
  replace the 1-star, variants, regional bonuses; 787 relics with rarities, sets, loadouts, saved builds and levels
  to 10, relics of your own from the Relic Forge; 1,061 card items for every card type (stats, keywords, costs, extra effects, spell doubling, ladders,
  big-card and cost-band items); 3,816 powers with rarities, prerequisites, exclusions, weights, stacking and
  synergy-led offers. Editors for all of them in the studio.

## Adventures and encounters (brief 12, 13)
- Done: 41 adventures (1 star to Nightmare 10) and generated maps; battles, elites, mid-bosses, two-phase final bosses,
  secret bosses and hidden paths, shops, healers, card removal and upgrades, item and relic stops, support champions,
  events and story events, traders, treasures, battle trials; per-adventure region, art, music, mutators, rewards,
  unlocks; giant bosses, the Hunter, rivals, grudge foes, wild monsters, missions, living battlefields, Portents, nights and
  bounties (each with a switch); encounters with enemy decks, starting state, items, powers, phases and special rules; archetype foes.

## Enemy AI (brief 14)
- Done: effect-reading AI with Easy/Normal/Hard and personalities (ai_weights), trade prediction, combat tricks,
  level-up and win-condition goals, full-board replacement, equipment swaps, round mana plan and lethal checks; never
  reads hidden cards (tested).
- Partial: no plan across several rounds (KNOWN_ISSUES.md).

## Studio, sandbox, modes, packs (brief 15, 18, 20, 21)
- Done: studio editors with the visual rule builder, undo/redo, validation, duplicate, search, filters, import and
  export as a pack; sandbox battle lab and profile, champion test bench; modes (random, daily, weekly, monthly trial,
  Nightmare of the week, boss rush, endless, draft, two champions, Quick Road, heists, bounty hunts, Champion Ladder, Ascent, puzzles,
  tournaments); pack manager (install, enable, order, dependencies, overrides, conflicts, update, duplicate, export,
  backups and restore, Astralab import).

## Interface, saves, testing, release (brief 22-24)
- Done: every screen of the brief, PC and phone layouts (sideways and upright), animations and painted effects,
  keyword tooltips and the full card view; saves with profiles, mid-battle resume, backups, migration and PC/phone
  transfer; Godot and Python tests in CI, simulation and balance tools; Windows zip and Android APK with in-game
  updates and downloadable art and music.
- Partial: see KNOWN_ISSUES.md "Open now" for what is not yet confirmed on real hardware.
