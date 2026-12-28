# Progress
## Session 1 (2026-12-03)
Written: project skeleton, 25 cards (including 2 original champions and their levelled forms), 2 decks, 2 powers, 1 encounter, combat engine, effect engine subset, heuristic AI, placeholder UI, profile saving (wins/losses), 18 GDScript tests, content validator, 7 Python tests.
Verified at the time: content validator and Python tests only (see Fix 1 for Godot results).
Next: UI usability, equipment, landmarks; see ROADMAP.md.

## Fix 1
User ran tests on Godot 4.7.2: compile failure in combat.gd. Added `-> Variant` to nullable functions, a compile test and a Python guard. Re-run passed: 135 checks, 0 failures; user also won a full match.

## Version 0.2
Added: equipment, landmarks, countdown and advance, 18 cards (43 total, 2 new original champions), 2 decks, 1 power, 1 encounter, keyword text, AI support, rebuilt combat screen with menu, 16 engine/screen tests (35 total), 6 content tests (14 total).
Verified: Python tests and content validator. Awaiting: Godot test run.

## Content coverage
Fully implemented (verified): none in engine. Partial: items listed above. Missing: all official champions, regions, adventures, progression. Unverified values: all balance numbers are placeholders.

## Version 0.3 (2026-12-03)
Godot 4.7.2 is now available in the build environment, so engine tests run here.
- 0.2 checked first: 257 checks, 0 failures. No fixes needed.
- Added: adventure engine (src/adventure/adventure_run.gd): branching map, battles, elites, boss, card and power rewards with rarity weights, shop (buy cards/powers, remove one card), healer, events with costs, gold, Nexus carry-over, run stats.
- Saving: one active run per profile, saved after every step. Battles resume exactly by replaying seed + action history. Profile save v2 with adventure records.
- Content: "The Ashen Road" (9 stops), 2 starter decks (25-26 cards), 2 enemy decks, 8 powers (6 player, 2 enemy).
- UI: adventure menu (start/continue/abandon), map screen with routes, reward, shop, healer, event and results screens.
- Tools: simulate_adventure.gd (AI plays whole runs), screenshot.gd. Validator checks adventures and routes.
- Tests: 44 GDScript tests (359 checks, incl. a whole adventure played through the UI with quit and resume), 18 Python tests.
Next: champion progression (levels, XP), relics, then expressions/scaling in the effect engine.

## Version 0.4 (2026-12-03)
- Champions (content/base/champions.json): Veyra, Orla, Kael (Kael unlocks after 1 adventure win). Each has a starter deck, progression template, own level rewards, signature relic, unlock rule.
- Progression (src/progression/progression.gd, content/base/progression.json): levels 1-50 from an editable XP table, template rewards (Nexus, gold, healing, relic slots, starting powers) plus per-champion rewards (cards, relics). XP per battle win and per completed adventure. Adventure history per champion.
- Relics (content/base/relics.json): 10 original relics (common/rare/epic, 2 champion-only). Inventory, 1-3 slots by level, loadouts per champion, no duplicate equips. Relics use the same ability format as powers. The boss offers a relic choice.
- Profile save v3 (champions, relics, loadouts). Run results are applied once, even if the game is closed on the results screen.
- UI restyle: starfield background, gold accent (#e2b85a, from the user's design reference astralab.win), new main menu, adventure select, Champions & relics screen with XP bar, relic slot pickers, inventory, level reward list, starting deck.
- Tests: 50 GDScript tests (401 checks), 20 Python tests.

## Version 0.5 (2026-12-03)
- Effect engine: value expressions (counters, counts, stats, arithmetic, random), 12 new conditions incl. not/any/compare, 7 new targets, 15 new ops (silence, recall, obliterate, transform, revive, mill, repeat, choose_random, add_counter, win_game, ...), side-wide triggers (ally_summoned, ally_dies, ally_kills, spell_cast, ...), per_adventure limits and adventure-wide counters carried between battles.
- Keywords added: Deep, Attune, Hallowed, Impact, Fated.
- 17 original showcase cards demonstrating the archetypes from the brief (countdown giants + deck destruction, self-damage drain, scaling time shards, four-kill duel victory, forging) and a "Mechanics Showcase" single battle. New cards join the adventure reward pool.
- AI understands value expressions and the new ops.
- Tests: 61 GDScript tests (499 checks), 20 Python tests.

## Version 0.6 (2026-12-03)
- Constellations (content/base/constellations.json): per-champion node graphs with six main stars, bonus stars (Blessing, Bounty, Discovery, Wonder, Legend), prerequisites, costs, `replaces` (3-star power replaces the 1-star power instead of stacking), and saved variants (Veyra has two). Variants switch outside adventures only.
- Star powers are powers with kind "star_power" (11 original ones for Veyra, Orla, Kael).
- Currencies: champion fragments, wild fragments (cover missing fragments), star crystals, nova crystals, gemstones, stardust. Earned from adventures through content/base/economy.json (Normal and Accelerated profiles).
- Profile save v4. Setting `all_stars` (and sandbox) unlocks every star for testing.
- Constellation screen: variant picker, currency bar, star map with unlock-by-click and details.
- Tests: 64 GDScript tests (523 checks), 21 Python tests.

## Version 0.7 (2026-12-03)
- Presentation: drawn cards (src/ui/card_widget.gd) with frames by type, cost gem, procedural sigil art (original, generated from the card id), name banner, rules text, power/health badges (green when buffed, red when damaged), countdown badge, highlight glow, hover lift. Fanned hand, board zones, Nexus orbs with health rings, mana and spell-mana gem rows, floating damage/heal numbers, summon fade-in. Rewards and shop use the same cards.
- Studio foundations: src/content/vocabulary.gd (single in-game list of triggers, ops, targets, conditions with parameter kinds), validator.gd (in-game validation of untrusted content), describe.gd (rules text generated from effect data).
- Design reference: user wants astralab.win's quality bar. The site is blocked by the cloud network policy; the user declined the environment change once (do not re-ask). Asked for screenshots.
- Tests: 68 GDScript tests (692 checks), 21 Python tests.

## Version 0.8 (2026-12-03)
- Content studio (Phase 6 start): StudioModel (undo/redo, duplicate, search, filter, validation, save, import/export, untrusted imports validated) and an in-game Studio screen with editors for cards, powers, relics, decks, battles and champions, a visual rule builder (trigger, conditions, effects, limits, nested effects, number/expression values), live card preview with generated rules text and problem list, playtest. The game loads base content plus the player's pack; bad entries are left out and reported on the menu.
- New look, aimed at the user's reference (astralab.win) and Legends of Runeterra presentation, all original: Cinzel display font (OFL), navy/gold theme, animated spiral-nebula background shader, new main menu (title, diamond menu, fanned champion cards), redrawn cards (painted sky/ridges art, cost gem, name plate, gold keywords, stat badges, card backs), battle board (Nexus planets, round PASS ring with the main action, deck piles, enemy hand backs, battle log drawer, hover card details, victory/defeat banner), map and constellation nodes, adventure/battle/champion screens with tabs, filter chips and dashed add tiles.
- Tests: 76 GDScript tests (777 checks), 21 Python tests.
Next: sandbox mode and pack manager; constellation and adventure map editors.

## Version 0.9 (2026-12-03)
- Sandbox (Phase 8): battle lab with any decks, starting hands and boards, mana gems, spell mana, Nexus health, powers and relics, AI style, seed and hotseat; in-battle tools (spawn cards, set mana/Nexus, level up, end round, clear board, reset, step-by-step replay, game state and effect queue view) through `{"type":"sandbox"}` actions that the engine accepts only in sandbox battles; a separate sandbox profile with everything unlocked and settable champion levels. Encounters can set starting gems, spell mana, hand and board.
- Pack manager (src/packs/pack_manager.gd, src/ui/packs_screen.gd): several packs with prefixed ids, enable/disable, load order, dependencies (missing, disabled and circular reported), overrides with validation and conflict reports, install/update/export/duplicate/delete, timestamped version backups (10 kept) and restore. The studio backs up the custom pack before each save.
- Save safety: disabling a pack never edits saves; missing relics show as empty slots and stay saved; a run that needs missing content is kept and continues when the pack returns; a new adventure never overwrites a saved run.
- Tests: 84 GDScript tests (880 checks), 21 Python tests.
Next: constellation and adventure map editors (drag and drop), reward and card item editors; card items; more champions and adventures.

## Version 0.10 (2026-12-04)
- Studio graph editors (src/ui/graph_canvas.gd): a drag-and-drop node canvas used by the new Stars (constellations) and Maps (adventures) tabs. Constellations: prerequisites, costs, effects, kinds, star numbers, upgrades that replace earlier stars, champion and default variant. Maps: stop types, routes, start stops, enemies, rewards, healers, shops, events with options, reward pools, XP, and playtest from any stop (sandbox profile).
- Constellations and adventures are now pack content (studio, pack manager, CardDB.load_user_pack) with in-game validation (validator.gd): loops, reachability, references, costs, positions.
- Tests: 87 GDScript tests (935 checks), 21 Python tests.
Next: reward and card item editors, card items, quests and challenges, more champions and adventures, attack animations, Windows export.

## Version 0.11 (2026-12-04)
- Original roster, batch 1 (Thomas asked for the full PoC roster; we agreed on original champions in the same style instead of Riot's): Ysolde, Rime Oracle (Frostmere); Tamsin, Clockwright (Gearhaven); Corvin, Grave Tender (Hollowfen); Nerra, Tidecaller (Saltspire). Each has a champion card with a level-up and a levelled form, 4 unique cards, a 25-card starter deck, a signature relic, 3 star powers (1-star, 3-star upgrade that replaces it, 6-star) in a constellation with bonus stars, level rewards and access to The Ashen Road. New cards joined the adventure reward pool.
- Engine: new built-in counters allies_died and nexus_strikes; spells_cast, allies_died and nexus_strikes can drive level-ups (schema, vocabulary, validator, docs).
- Tests: 92 GDScript tests (1007 checks), 21 Python tests.
Next: roster batch 2, reward and card item editors, card items, quests and challenges.

## Version 0.12 (2026-12-04)
- Original roster, batch 2, built from Thomas's own champion concepts (the uploaded concepts used another franchise's characters, so the mechanics were kept and the names, text and art are original): Kaito, Wandering Fist (Skyreach; Ascension through four forms, healing); Varek, Ashen Duelist (Ashfall Keep; Challenger duels and Pride); Gorm the Devourer (Mawfen; Morsels that feed your champions); Empress Sorvane (Iron Dominion; Legion Soldiers spent for power); Specimen V (Vatworks; assimilates allied Constructs, three forms); Grask the Berserker (Shattered Steppe; Rage thresholds, three forms); Vel'Zhar the Rift-born (The Rift; Corrupted enemies, three forms). Each has unique cards, a 25-card starter deck, a signature relic, 3 star powers, a constellation, level rewards and access to The Ashen Road; 13 of the new cards joined the reward pool.
- Engine: level-ups from any custom counter; multi-form level-up chains; enemy_dies trigger with a snapshot of the dead unit's keywords; ally_champions target; Corrupted keyword (1 damage each Round Start); card subtypes with the event_card_subtype condition; enemies_died counter.
- Art: optional card field art {motif, hue}; 14 drawn emblems (src/ui/art_motifs.gd). Every champion now has its own emblem and colour. Studio card editor gained Subtypes, Art emblem and Art hue fields.
- AI: values Corrupted/Vulnerable on enemies (including mass and random targets) and weighs sacrifice spells by the unit given up instead of refusing them.
- Tests: 101 GDScript tests (1154 checks), 21 Python tests.
Next (gap audit order): card items and the card item and reward editors, missing rules words, more roster batches, adventures 2-5 and Nightmare.

## Version 0.12.1 (2026-12-04)
- Originality pass on batch 2: renamed every name, form, card, relic, star power, region, colour and description that pointed at the characters behind Thomas's concepts (for example Mountain Herb, Palm Strike, Kaito, Tempest Form / Sky Sage, Varek, Ashen Duelist, Mawfen, Vat Core, Specimen V, Apex, Vel'Zhar the Rift-born). Card ids changed with them (0.12 was not played yet). Mechanics unchanged. Rule for future batches: generic mechanics (forms, absorbing, rage) are fine; no names, signature attacks, looks or colours that point to the source.
- Tests: 101 GDScript tests (1154 checks), 21 Python tests.

## Version 0.13 (2026-12-04)
- Card items (gap audit item 1): 18 original items (content/base/items.json) for followers, champions, spells, equipment and landmarks. A card can hold up to 3; items change stats, cost or countdown, add keywords or abilities, add spell effects or make a spell happen twice. Items stay on a champion through level-ups. Cards with items are derived cards (id base@item...), built on demand and rebuilt when a saved run loads.
- Where items come from: item stops and item rewards (three offers, each on a different deck card; the Pit Veterans battle now rewards an item), one item in every shop, champion level 13 (Champion's Crest on the champion cards), constellation and level rewards can grant items, and battles can give the enemy items (the Iron Warden boss has two).
- Studio: new Items tab with a card item editor (what it goes on, stat changes, keywords, abilities or extra spell effects, generated text, preview); packs can carry items (validated like other content). Studio export/import moved to its own row so the tabs fit the window.
- UI: item gems and item names on cards, item text in card details, item offers show the card as it will look, deck list shows items, map glyph for item stops.
- Tests: 107 GDScript tests (1214 checks), 21 Python tests.

## Version 0.14 (2026-12-04)
- Studio Rewards tab (reward editor): reward profiles with a multiplier, currencies for each battle won, default win and loss payouts, per-adventure win and loss payouts, relics paid out on a win, and whether wild fragments stand in for champion fragments. Packs can carry reward profiles; they are validated (known currencies, relics and adventures).
- Settings screen from the main menu: choose the reward profile (normal, accelerated, sandbox or a pack profile), sandbox replay pace and full screen. Settings are saved on the profile.
- Progression pays out relics from reward bundles.
- Tests: 108 GDScript tests (1228 checks), 21 Python tests.

## Version 0.15 (2026-12-04)
- Rules words (gap audit item 2): cost cuts, stat buffs and items for cards in hand (shown in green on the card); discard from hand; Toss; Forge; casting a copy of a spell; Foresee (look at the top cards of your deck and put one on top) and Conjure (choose 1 of 3 cards to create). Foresee and Conjure pause for the player's choice with a picker on the battle screen; the AI makes its own choices.
- 12 new triggers (block, damaged, heal, draw, discard, create, Forge, Foresee, landmark destroyed, Frostbite, Support) and 7 new counters for level-ups.
- 10 new keywords with our own rules: Formidable, Titanic, Brash, Deathless, Spirit, Gloom, Augment, Evolve, Lurk, Support (34 keywords in all).
- 19 new original cards that use them (for example Oathstone Golem, Seer's Glance, Wild Conjuring, Haggle, Echo Scribe), added to the adventure card pool.
- Studio rule builder, validator, schema, card text generator and AI all know the new words.
- Tests: 114 GDScript tests (1375 checks), 21 Python tests.

## Version 0.16 (2026-12-04)
- Roster batch 3 (tools/roster_batch3.py): six original champions built on the 0.15 rules words, each with two forms, a 25-card starter deck, a signature relic, three star powers, a six-star constellation and a level 13 Champion's Crest:
  - Hessa Brightanvil (Cinderholt): Forge and equipment.
  - Mirela of the Ninth Star (Starweald): Foresee and Conjure.
  - Lio the Twice-Spoken (Mirrorvale): spell echoes.
  - Rhoswen, Last Watch (Greyhollow): Deathless and blocking.
  - Captain Tova Reedmarsh (Harrowgate): Support.
  - Skarn the Scrap-Picker (Scraphollow): discard.
  - 17 new support cards were added to the adventure card pool.
- Five new card-art emblems: anvil, moon, mirror, lantern, claw.
- Fix: limits such as "once per round" are now kept per champion form, so a champion that levels up mid-round can use its new form's abilities.
- AI: Support units attack just before an ally so their Support lands.
- Tests: 117 GDScript tests (1471 checks), 21 Python tests.
Next (gap audit order): adventures 2-5 and Nightmare, support champions and revive tokens, quests and challenges.

## Version 0.17 (2026-12-04)
- Five new adventures (tools/adventures_batch2.py builds them; the JSON is the source of truth after tuning):
  - Frostmere Crossing (2 stars), Gearhaven Undercity (3, unlocks after 1 adventure win), The Rift Below (4, after 2 wins), Crown of Ash (5, after 3 wins).
  - Two Nightmare adventures: Nightmare: The Ashen Road (needs The Ashen Road completed and 3 wins) and Nightmare: Crown of Ash (needs Crown of Ash completed). Enemies get extra Nexus, powers and card items.
- Boss phases: new `nexus_half` trigger fires once per battle when a Nexus first drops to half or less. Five bosses use it (Rime Matron, Brass Foreman, Hollow King, Ash Tyrant, Gatekeeper).
- Adventure settings: `unlock` (adventures won, adventures completed), `region`, `nightmare`, `art` (emblem and hue), `mutators` (enemy powers, player powers, enemy Nexus, enemy card items).
- Encounters can set the enemy's starting mana gems, spell mana, hand and board.
- Adventures screen rebuilt: art, stars, region, NIGHTMARE tag, lock reason; a champion picker screen follows.
- Fix: enemy card items set on an encounter now reach the battle.
- Validators (game and Python) check unlocks, mutators and enemy starting setup.
- Tests: 122 GDScript tests (1513 checks), 21 Python tests.
Next (gap audit order): support champions, revive tokens, rerolls, saved relic builds; then quests and challenges.

## Version 0.18 (2026-12-04)
- Revive tokens: losing a battle with a revive left offers "Revive and retry" (the battle restarts with a new shuffle and your Nexus as it was before it) or "End the adventure". Saved mid-defeat too.
- Rerolls: a Reroll button on every reward choice (cards, powers, relics, items, support champions) gives new options and leaves out the ones just shown where it can.
- Revives and rerolls come from champion levels (placeholder values: rerolls at 5, 14, 33; revives at 7, 24), constellation stars, or an adventure's start settings. The studio star editor has both.
- Support champions: new "champion" map stop. Pick one of three other champions; its champion card (2 copies by default) and its support cards join your deck and level up like your own. Every adventure has one support stop. Each champion has two support cards (champions.json `support_cards`, editable in the studio).
- Saved relic builds: name the current relics on the champion screen, then equip or delete builds later. A build only equips what fits now and says what did not.
- Simulator: `level=N` and `stars` options play with level bonuses and every star; it uses revives.
- Tests: 127 GDScript tests (1607 checks), 21 Python tests.
Next (gap audit order): legend levels, quests, daily/weekly/monthly challenges and achievements.

## Version 0.19 (2026-12-04)
- Legend levels 1-50 (legend.json, placeholder values): XP from every finished adventure (win, loss, battles won) and from quests; each level pays currencies.
- Quests: daily (3), weekly (3) and monthly challenges (2) picked from pools by date, so the same day shows the same quests; they reset at local midnight, on Monday and on the 1st. Progress comes from finished adventures (battles, elites, bosses, gold, cards, items, powers, support champions, relics, champion levels, adventure and Nightmare wins). Claim rewards on the new Quests screen.
- Achievements: 33 (13 general, one per champion: win 3 adventures with them). Champion quests pay that champion's fragments.
- New content kind `quests` (validated, works in packs) and a Quests tab in the studio.
- The end-of-adventure screen shows legend XP and quests completed. Main menu: new Quests entry, tighter spacing.
- Tests: 131 GDScript tests (1721 checks), 21 Python tests.
Next (gap audit order): modes (random maps, daily seeded, weekly, boss rush, endless, draft, double champion).

## Version 0.20 (2026-12-04)
- Map generator (src/adventure/map_generator.gd): random branching maps from a seed, built from the enemies, events, reward pools and prices of the loaded adventures. Routes never cross; every map has a shop, a support champion stop, rest before the boss and one final boss. Every generated map passes the content validator (tested over 120 seeds and all difficulties).
- Modes (modes.json, src/adventure/modes.gd), on a new Modes tab of the adventure screen:
  - Uncharted Road: a new random map each run.
  - Daily Road: the same map and battles for everyone today, one attempt per day, a daily blessing power.
  - Weekly Gauntlet: a harder map that changes on Monday, with an enemy twist for the week.
  - Boss Rush: bosses back to back with a healer or reward between them.
  - Endless Road: each boss opens a new, harder floor until you fall.
  Records per mode: best result, deepest endless floor, times played. Generated maps are saved inside the run, so mode runs resume exactly.
- Simulator: pass a mode id to play generated maps.
- Boss rush starts with two reward columns and its bosses have 3 less Nexus; tuned with the simulator.
- Tests: 136 GDScript tests (1957 checks), 21 Python tests.
Next: draft and double-champion modes, then AI improvements, polish and the Windows build.

## Version 0.21 (2026-12-04)
- Draft Road: start with 3 copies of your champion and draft the rest, one of three cards at a time (22 picks, at most 3 copies each), from the map's card pool and your champion's own cards, then play a random map. A new "draft" run status with its own screen; it saves mid-draft.
- Twin Banners (double champion): pick two champions; 3 copies of the second champion and 2 of each of its support cards replace the most common cards of the first champion's starter deck, so the deck keeps its size. The picker asks for the first, then the second champion.
- Simulation at level 1, 3 runs per champion: Draft 5% (the bot takes the first card offered), Twin Banners 27% at difficulty 4.
- Tests: 139 GDScript tests (2098 checks), 21 Python tests.
Next: AI (look-ahead, difficulty levels, paced enemy turns), then polish and the Windows build.

## Version 0.22 (2026-12-04)
- Enemy AI levels: Easy (sometimes misses plays and blocks, chosen by the battle seed so it is reproducible), Normal (the existing heuristic) and Hard (tries its best few moves, attacks and blocks on a copy of the battle, plays them out and keeps the one that leaves it best off).
- Hard uses only public information: on its copy the player only blocks with visible units and passes, and the score counts the player's hand size, never its cards. A test swaps the player's hidden hand and deck and checks the decision does not change.
- Combat.clone() copies a battle exactly (used by the look-ahead).
- Settings: "Enemy AI" (Easy/Normal/Hard) and "Enemy turns" (Instant/Fast/Normal/Slow). With a pace, the enemy's moves play one at a time so you can follow them.
- A battle can set its own level: `ai_level` on an encounter's enemy, a map enemy or an adventure's mutators, with pickers in the studio and the sandbox.
- AI duel tool (tools/ai_duel.gd): Hard beat Normal in 64% of 200 games; Easy won 19% against Normal. About 0.6 ms per Hard decision.
- Tests: 143 GDScript tests (2161 checks), 21 Python tests.
Next: polish (card art variety, animations, audio, accessibility), constellation challenge mode and the Windows build.

## Version 0.23 (2026-12-04)
- Astralab import: an importer for Astralab `.astrapack` files (src/packs/astralab_import.gd), with an Import Astralab pack button and a Browse button on the Packs screen. It converts cards, pack keywords with abilities, emblems (as temporary powers), WebP/PNG/JPEG art and deck lists. Each champion becomes playable, with a plain six-star path. Anything without a match is listed in import_report.txt. The file is never run, names and sizes are checked, and the result goes through the normal pack validator.
- Thomas's three original Astralab packs ship with the game as bundled packs (content/packs/), with his art: Reign of Torment (Malachar), Order of the Eternal Light (Aurelian) and The Final Revelation (Eternus). They can be turned off on the Packs screen but not deleted. Ben 10 and CLANNAD material was not imported.
- New original champions in the playstyles Thomas asked for (tools/roster_batch4.py):
  - Oren Ashmask (Thornwild) puts on a random beast mask every round (Stag, Serpent or Bear), and greater masks once he levels up.
  - Brisa Hollowell (Hollowmere) grows stronger each time you cast a spell on an ally (Bond).
  - Each has a starter deck, signature relic, six-star constellation and support cards, plus 9 new cards in the adventure pools.
- Engine:
  - Triggers when either side plays or draws a card, and per-round play counters.
  - Pack keywords that carry abilities.
  - Draw for the opponent, or draw a named card.
  - Cost changes for named cards in the deck.
  - Temporary powers (gain_power, lose_power).
  - New condition event_unit_is_ally. Card cost limit raised to 100.
  - Card art from image files.
  - Adventures can allow any champion (any_champion), and all base adventures now do.
  - A champion costing more than 10 is never offered as a support champion.
- Simulator: loads the bundled packs and takes only=<champion ids>.
- Simulation, The Ashen Road at level 1, 20 runs each: Aurelian 20/20, Eternus 16/20, Malachar 13/20, Oren 6/20, Brisa 3/20 (Veyra 4/20, Rhoswen 3/20). The Astralab packs are far stronger than base content, as designed in Astralab.
- Tests: 152 GDScript tests (2317 checks), 21 Python tests.
Next: balance options for the Astralab packs if Thomas wants them, then polish (card art variety, animations, audio, accessibility) and the Windows build.

## Version 0.24 (2026-12-04): astralab.win as the baseline
Thomas asked to use astralab.win as the baseline. He allowed the site in the cloud environment, so its menu, Play Local, Cards, Sandbox, Workshop, Deckbuilder, Simulation, tutorial and a live battle were studied with a headless browser. These features follow it, made in this game's own style. No art, sound or text was copied.
- Cards library (menu > Cards; src/content/card_library.gd + src/ui/cards_screen.gd):
  - Every loaded card, with search and filter chips for cost (0-7+), region, type, rarity, set (pack), keyword and collectible/tokens.
  - Grouping by type, region or cost, and four card sizes. Clicking a card opens its details.
  - A card's region is its own `region` field, else the region of the champion that owns it, else Neutral.
- Battle:
  - Undo and Redo: the battle is rebuilt from its seed and every move except your last. Always available in free battles; in adventures only with the "Undo in adventures" setting.
  - Auto pass toggle: passes for you when nothing can be played and no unit can attack; choosing blockers is always left to you.
  - A step counter in the top bar.
  - Hovering a card shows it enlarged, with a box for each of its keywords and the details beside it.
- Card frames per type: spells have a round art window, landmarks an arch, equipment a shield. Units and champions keep the full painting. Halos no longer spill over card edges.
- Play local (Battles > Play local):
  - Vs bot (Easy, Normal or Hard, plus an AI style) or hotseat, with any two decks.
  - Searchable deck tiles show the decks' champions; "Show all decks" adds decks without champions. A side left on Random deck gets one from the seed.
  - Random seed or a fixed seed.
  - A "vs" splash opens the battle. Hotseat games do not change your win record.
- Sound: effects (click, draw, play, summon, spell, attack, hit, Nexus hit, death, level-up, victory, defeat) and an ambient music loop. All are made in code from waves and noise, with no audio files. Effects and music volume sliders are in Settings.
- Cards can now set `rarity`, `region` and `flavor` (schema, validator and studio card editor); flavour text shows in card details. Custom level-up counters read as words ("masks worn").
- Tests: 158 GDScript tests (2414 checks), 21 Python tests.
Next: astralab's tutorial (a guided first battle), a Simulation screen (bot vs bot matchups with win rates), a deckbuilder screen, then balance options for the Astralab packs, animations and the Windows build.

## Version 0.25 (2026-12-04): tutorial, Simulation and Deckbuilder
Three more features from the astralab.win baseline, made in this game's own style with original text.
- Tutorial (menu > Tutorial; src/tutorial/tutorial.gd + content/base/tutorials.json):
  - Six lessons: summoning, attacking, blocking, spells, champions, and a first full battle against an easy bot.
  - A tip panel walks through each lesson. Each step waits for the right move (play a unit, attack, block, cast a spell, pass, damage the Nexus, level up, win) or for Continue, with a step count.
  - Losing a lesson offers Try again; finishing one offers the next. The menu shows how many lessons are done. Lessons are content, so packs and the studio can add more.
- Simulation (Battles > Simulation; src/sim/batch_sim.gd + src/ui/sim_screen.gd):
  - Two bots, each with a level (Easy, Normal, Hard), a style and a deck. Set the number of games, the first seed and the starting Nexus.
  - Matchup plays one deck against another; All decks plays Side 1's deck against every deck, worst matchups first.
  - Results: win rates with a win bar, average rounds, Nexus damage dealt, cards played, and how often the first seat won. Seats swap every other game; each side keeps its bot and deck.
  - Cards: for either side, how many games each card was played in and how often its side won those games.
  - Games run a few milliseconds per frame, so the screen stays responsive, and can be stopped. The same settings give the same results.
- Deckbuilder (Cards > Deckbuilder; src/content/deck_rules.gd + src/ui/deckbuilder_screen.gd):
  - Your own decks as tiles with their champions' art: New deck, copy any deck, edit, copy, delete (asks once).
  - The editor shows the card pool (search, type and cost filters; click a card to add it, with a copy count on it) beside the deck (name, cards out of 40, champions out of 6, mana curve, card list with - and +).
  - Limits: up to 3 copies of a card and 6 champion cards; tokens and levelled forms can't be added. A deck can be saved from 10 cards, and the save notes what is left (for example "25 of 40 cards").
  - Deck codes: "Deck code" copies a code to the clipboard; pasting one imports it as a new deck. Codes are checked as untrusted text (unknown cards dropped, copies capped).
  - Decks are saved to your own pack and loaded at once, so they appear in Play local, Simulation and the studio.
- Labels in grids no longer wrap one letter per line.
- First balance read from the Simulation screen: Ashmask's starter deck on Hard wins 76% against every deck on Normal, but 0% against the three Astralab pack decks.
- Tests: 164 GDScript tests (2520 checks), 21 Python tests.
Next: balance options for the Astralab packs and star powers for the imported champions, animations, effects level and playback speed settings, and the Windows build.

## Version 0.26 (2026-12-04): match history and playback controls
Thomas asked to keep going until the game matches astralab.win. astralab.win has no Path of Champions mode (its code has no adventures, relics or constellations), so this means bringing its features and polish into this game. Gaps found after 0.25: match history with replays, battle playback controls, animations, tournaments, and sandbox extras. This version does the first two.
- Match history (Battles > History; src/progression/match_history.gd + src/ui/history_screen.gd):
  - Every finished battle is recorded: adventure battles, Play local, hotseat, set battles, sandbox and studio playtests (tutorial lessons are not).
  - Each entry keeps both sides (names, decks, champions), the result, rounds, the seed, the battle config and every action. Kept per profile in `<profile>_matches.json`, newest first, up to 50.
  - Filters by deck, kind of game and result, with totals (games, won, lost, win rate) and Clear (asks first).
  - Watch plays a battle back from its seed at the playback speed. Your clicks do nothing while watching, and Skip jumps to the end. A replay is not recorded again.
- Battle bar (all battles):
  - Speed: slow, normal, fast or instant, for enemy moves and replays. This is the same setting as Enemy turns in Settings.
  - Skip: plays the waiting enemy moves (or the rest of a replay) at once.
  - FX: full, reduced (no bounces or vs splash) or off (no floating numbers or banner animation). Also in Settings as Battle effects.
  - Sound: mutes effects and music. Also in Settings as Sound on.
- Long battle titles end with "..." instead of being cut on both sides.
- Tests: 166 GDScript tests (2560 checks), 21 Python tests.
Next: animations (attacks, plays, hits, deaths), then tournaments and sandbox extras, then an original archetype expansion (new champions and cards for frostbite control, self-damage, spells, equipment, countdowns, swarm, revive, deck-burn and discard, designed fresh, never one-for-one ports of LoR cards).

## Version 0.26.1 (2026-12-04): art kit
Thomas asked for an art list and a free AI art tool.
- Drop-in art (src/content/art_folder.gd): a picture named after a card, relic, power or adventure id replaces the drawn art. Names: `art/<cards|relics|powers|adventures>/<id with ":" as "--">.png|jpg|jpeg|webp`. Folders, first match wins: `art` next to the exported .exe, the project's `art/` (it has a .gdignore so Godot doesn't import the pictures), then `user://art`. Anything without a picture keeps the drawn art. A picture overrides a pack image too.
  - Used by card widgets (CardDB.art_file), relic and power faces, adventure tiles, and new relic icons in the champion relic slots.
  - Settings > Art: how many pictures were found, Open art folder, and Reload art (no restart).
- Art list (tools/art/make_art_list.py; output in tools/art/art_list/ and /mnt/project-files/art/): 327 pictures (202 cards including champion forms, 29 relics, 89 powers, 7 adventures), each with file name, size to generate at, where it shows, and a prompt in one shared painted dark-fantasy style plus a shared negative prompt. Champion looks are written by hand as clearly original characters. The prompts name no game, studio, artist or franchise (a Python test checks).
- Batch generator (tools/art/generate_art.py, standard library only): drives ComfyUI running on the player's PC with FLUX.1 schnell (Apache 2.0) or SDXL base 1.0. It saves each picture under its game name, skips existing ones, and has --only, --limit, --redo and --seed. It was tested against a mock ComfyUI server, not a real one (this build machine has no graphics card).
- How-to for Thomas: tools/art/HOW_TO.md (also in /mnt/project-files/art/).
- Tests: 167 GDScript tests (2575 checks), 22 Python tests.

## 0.26.1 addendum (2026-12-04): OpenAI art backend
- tools/art/generate_art.py: `--backend openai` (key from OPENAI_API_KEY, never printed; default model gpt-image-2.6-flare, `--quality low|medium|high`, JPEG output saved as .jpg), `--sample N` (a test batch spread over categories, champions first), `--dry-run`, `--api-base`, `--key-from-network` (a proxy network secret adds the key). Pictures in any format the game reads count as already made. A refused key (401) or an empty account (insufficient_quota) stops the run after one request; 429/5xx are retried with doubling waits.
- Verified: new Python test test_art_generator_openai_backend runs the script against a local mock API (retry, skip, key/credit stops); ComfyUI path re-run against the mock ComfyUI. 23 Python tests pass. No real OpenAI call yet: no key in the cloud environment, and api.openai.com is not on its network allowlist.

## Version 0.27 (2026-12-04): battle animations
- src/ui/battle_fx.gd: each render compares the board with the last one (plus Combat.fx, a new UI-only list of plays, casts and strikes) and animates the difference. Attackers lunge at their blocker or the enemy Nexus and spring back; a blocker strikes back at the same moment; struck units flash red and shake, with an impact ring and the damage number rising when the hit lands; the dead flash and fall away in their old place while survivors wait, then slide together; new units fly in from their owner's side; a resolving spell's card is shown between the two rows before its effect lands; Nexus hits flash the orb. Healing flashes green with a + number.
- Follows Settings > Battle effects (FX in the battle bar): full runs everything; reduced keeps flashes, numbers and fades without movement or shakes; off shows nothing.
- Board units now sit in fixed slots so animations (and the raised "attacking" offset) are not undone by the row layout.
- tools/anim_frames.gd records the animations frame by frame (used for screenshots/0.27/battle_animations.gif). The "battle" screenshot scenario was fixed (it stopped at the mulligan).
- Verified: 2608 checks, 0 failures, 169 tests; Python 23 passed; frames checked by eye.

## Version 0.28 (2026-12-04): tournaments and sandbox extras
- Battles > Tournament: a bot round robin (3 to 10 decks, 1 to 10 games per pairing, a won game is 1 point, ties go to the head-to-head result) or a single elimination bracket for 4 or 8 decks, best of 1 or 3. In a bracket you can enter your own deck: bots play their matches, yours open as normal battles, and the result goes back to the bracket (and into match history as a tournament game). The tournament is saved in the profile and resumes after a restart. Bot level and seed are set up front; the same seed gives the same tournament.
- Sandbox: "Attacks first" (you, opponent, or random by seed) and "Decks in list order (no shuffle)". Encounters can use the same fields ("first", and "no_shuffle" per side; see CONTENT_SCHEMA.md), and both validators check "first".
- Fixed the two static checks the 0.27 zip failed. With 0.28 the astralab feature list from the gap review is covered; next is the original archetype expansion.
- Verified: 2695 checks, 0 failures, 173 tests; Python 24 passed; screens checked.

## Version 0.29 (2026-12-04): archetype expansion, batch 1
- Two original champions in archetypes the roster lacked, designed fresh (names, text, numbers and looks are our own): Idris Vellum of the Hushed Stacks, an archivist who makes the enemy discard the top of their deck and, levelled, wins outright if their deck is empty at Round End; and Sefa Lanternwake of Embervault, a lamp-keeper who revives the most recent fallen ally each Round End (levelled: two, and new allies get +1|+0).
- Each has a levelled form, a 25-card starter deck, 5 new cards, three star powers, a signature relic, a constellation, support cards and level rewards; both join every adventure's champion list and card pool. Source: tools/roster_batch5.py.
- The art list now has 349 rows (22 new) with hand-written original looks for both.
- tests/run_tests.gd accepts TEST_FILTER to re-run only some tests.
- Verified: 2736 checks, 0 failures, 175 tests; Python 24 passed; bot sims above; roster screens checked.

## Version 0.29.1 (2026-12-04): card art
- All 349 entries of the art list now have a painted picture (made with OpenAI's image API in a separate thread; Thomas approved the style): 216 cards and champion forms, 31 relics, 95 powers and 7 adventures, in art/. They replace the code-drawn art everywhere the game shows them. Pictures were shrunk to display size (91 MB to 50 MB); the originals are kept in the project files.
- make_art_list.py now carries the three prompt fixes from that run (a clearer face for Grask's ascended form, Tamsin's "clockwork contraptions", and a described hearth-stone amulet for Hearthstone Charm instead of its name).
- Verified: 2736 checks, 0 failures; Python 24 passed; screens checked.

## Version 0.30 (2026-12-04): relics and card items doubled
- 31 new relics (62 in all) and 18 new card items (36 in all), designed fresh around the archetypes: frostbite, self-damage, spells, equipment and forge, countdowns and landmarks, swarm, revive, deck-burn, discard and elusive tempo, plus a few universal ones. Relics: 10 common, 10 rare, 8 epic, 3 legendary. Items: 4 common, 8 rare, 4 epic, 2 legendary. Each carries an "archetype" tag. Every new relic joins every adventure's relic pool; items are offered from the full item list as before. Source: tools/relics_items_batch1.py.
- Card items can now have their own pictures (art/items/<id>), shown as an icon above each item offer and in the studio preview; Settings counts them. The studio preview also shows relic and power pictures.
- The art list has 416 rows; the 67 new ones (31 relics, all 36 items) each have a hand-written object description. They were painted at low quality to save cost ($1.70 in all), shrunk to 512 and ship in art/relics and art/items (kept out of git like the other pictures).
- Verified: 2847 checks, 0 failures, 179 tests; Python 24 passed.

## Moved to GitHub (2026-12-04)
- Code is now at github.com/coketom101/path-of-champions, renamed coketom101/Realmsworn on 2026-12-05 (main = 0.30 history). Work happens on branches merged through pull requests; see "Working in parallel" in CLAUDE.md.
- The 416 display-size pictures under art/ are now committed (56 MB, plain git, no LFS) so every branch and CI run has them.
- Content fragments: each kind also loads from `content/<pack>/<kind>/*.json` after `<kind>.json`, so batches can live in their own files (CardDB.content_files, validate_content.content_files).
- GitHub Actions (.github/workflows/tests.yml): content validator, Python tests and the Godot 4.7.2 headless suite on every PR and on main.
- Verified: 2852 checks, 0 failures, 180 tests; Python 25 passed.

## Expansion batch 2 (2026-12-04): landmarks, discard, spell copies, swarm
- Four original champions in LoR-style archetypes, designed fresh (names, numbers, text and looks are our own; nothing maps one-for-one to an existing card or champion):
  - Hollis Cairnwright of Cairnmoor (landmark builder): makes a Waymarker Stone when summoned, grows +1|+1 and adds a Cornerstone for every landmark you play; at 3 Cornerstones becomes Hollis, Keeper of Cairns (every landmark grants all allies +1|+1; Round End deals 1 to the enemy Nexus per landmark).
  - Vesna Charwick of Smoulderdeep (discard for power): every discard deals 1 to the weakest enemy; after 5 discards becomes Vesna, Kindled Voice (2 damage per discard, and discards and redraws at Round Start). Her cards pay with a discard: Burn the Notes, Ashreader, Feed the Flame; Kindled Script and Cinder Hound scale with cards discarded.
  - Caius Prismhand of Prismhold (spell copying): once per round a cast spell comes back to hand as a copy (1 Refraction); at 3 Refractions becomes Caius, the Thousand Panes (copies cost 1 less, twice per round).
  - Tibbet Moorwhistle of Burrowmere (swarm tokens): calls a Thistling (1|1) when summoned and every Round Start; at 6 Thistlings called becomes Tibbet of the Thousand Burrows (2 a round; when Tibbet attacks, all other allies get +1|+1 this round). Swarming Bite deals damage equal to your ally count.
- Each has a levelled form, 5-6 new cards, a 25-card starter deck, three star powers (1, 3 and 6 stars), a signature relic, a six-star constellation with bonus stars, support cards and level rewards (5, 9, 13); all four join every adventure's champion list and card pool. Source: tools/roster_batch6.py, which writes its own fragment files (content/base/<kind>/expansion_batch2.json).
- New effect: copy_to_hand {count?, amount?} creates copies of the event card (the spell cast, card played or discarded) in your hand, keeping items and dropping hand changes; amount lowers their cost. Schema, vocabulary and EFFECT_ENGINE.md updated.
- make_art_list.py reads fragment files too and has CARD_LOOKS for made-up creature and place names; the art list now has 461 rows. The 45 new pictures (29 cards at medium quality, 16 relics and powers at low) were made with the OpenAI API and ship at display size; originals are in the project files (art/generated/).
- Bot sims, The Ashen Road, 60 runs each: level 10 Caius 14, Hollis 11, Tibbet 10, Vesna 9 (roster range 0-25 of 30 at level 10, median about 7 of 30); level 1 Caius 4, Vesna 3, Hollis 1, Tibbet 0 (the whole roster struggles at level 1). Starter-deck round robin (10 games against each of the 27 others, normal AI): Hollis 46%, Vesna 45%, Caius 34%, Tibbet 32% (roster range 3-77%).
- Verified: 2979 checks, 0 failures, 186 tests; Python 25 passed; validator OK; roster screen checked for Hollis and Tibbet. Art cost $1.42 (45 pictures).
## Music (branch claude/project-thread-727zcx, 2026-12-04)
- 28 CC0 tracks (the picks from the "Add free licensed music" thread, Thomas approved) ship in assets/music as normal Godot imports, so they go into exported builds. Re-encoded to Ogg quality 1: 22 MB instead of 38 MB. The boss piece's opening and loop are one file that loops at 39.724 s, so the intro plays once without a gap.
- Tracks are content: content/base/music.json (kind "music", CardDB.music). Each has credits, "slots" (menu, map, battle, boss, final_boss, victory, defeat, shop, healer), optional "regions" / "adventures" for map music, "loop", "loop_offset" and "volume_db". Pools rotate, so battles take turns between the 4 battle tracks, maps between 3, and so on.
- src/content/music_library.gd (no UI, tested) picks the track: an encounter's or map node's "music" (track id or slot name), then the adventure's "music" ({"<slot>": id or list, "region": tag}), then regional tracks for the map (Frostmere: frost, The Rift: depths, Ashfall Keep and the Ashen Road adventures: war), then the slot pool. The last boss of a map, and every Nightmare boss, gets final_boss.
- src/ui/music_player.gd crossfades (1.5 s) between two players. main.music_request() names the moment (menu, map:<adventure>, shop/healer, battle:<n>, victory/defeat:<n>); a redraw with the same moment never restarts the music, and two screens with the same track keep playing it. Victory and defeat stingers play once; the screens after a battle wait for the stinger, a new battle cuts it.
- Music volume slider and Sound on/off drive it. The generated pad in sound.gd only plays when no tracks are loaded.
- Packs can ship music: music.json in the pack plus .ogg files (for example music/theme.ogg); the file must exist and the path stay inside the pack. Pack tracks join pools after the base ones and can be named by the pack's adventures and encounters.
- Credits screen (main menu, bottom right; also Settings > Sound) lists every loaded track with composer, licence and source; assets/music/CREDITS.md has the same.
- Both validators check music entries and every music reference.
- Verified: 2923 checks, 0 failures, 185 tests; Python 27 passed; ran the game under xvfb with the Dummy audio driver: the menu theme plays and crossfades to battle music.

## Sound effects (same branch, 2026-12-04)
- Thomas asked for free licensed sound effects that fit the theme. 38 sounds from 8 CC0 packs on OpenGameArt (Kenney's casino cards, interface, RPG and impact sounds; rubberduck's 80 CC0 RPG SFX; JaggedStone's Magic Spell SFX; StarNinjas' swords and shield blocks; lentikula's healing spell impacts), each licence checked on its page. 0.4 MB in assets/sfx as normal imports. tools/sfx/build_sfx.py makes them mono, trims, caps length and levels them, and writes assets/sfx/sfx.json (sound -> files, and credits).
- Sounds: click, draw (card slides), play (equipment: a blade drawn), summon (card placed), spells by speed (burst/focus quick, fast, slow big), attack (sword swings), block (shield blocks), hit, Nexus (low boom), death, level-up and heal (shimmer), reward (gem), shop buy and card removal (coins), map moves (footsteps), quest claims (reward). A sound with several files plays them in turn. Victory and defeat use the music stingers; the generated chimes remain for when no music is loaded, and any sound without files uses a generated clip.
- Credits screen lists the sound packs; assets/sfx/CREDITS.md too.
- Verified: 2958 checks, 0 failures, 187 tests; Python 28 passed.

## Astralab champions balanced (2026-12-04, branch claude/project-thread-akjnj4)
- Thomas's Aurelian, Malachar and Eternus (bundled packs astra_elight, astra_torment, astra_rev) won 94-100% against the base roster and 15-20 of 20 Ashen Road runs. tools/balance_astralab.py retunes them on top of the import (smaller keywords spread over fewer units, units on the curve, about a third of the healing, half the Awakening, a few higher costs, slower level-ups) and adds six star powers, a signature relic, a constellation and level rewards for each. After: 74-78% against the base field (best base champion 71%) and 3-6 of 20 on Ashen Road (base Sefa 14, Oren 10, Rhoswen 7). Before/after numbers and every change: BALANCE_ASTRALAB.md.
- New balance tool tools/champion_matchups.gd: each champion's starter deck against every base champion's (Play local rules), with games=, only=, vs=, level=.
- Tests: the Astralab pack tests follow the new numbers; new block "Astralab balance" checks the star powers, relics, constellations and that the powers run.
- Signature relic pictures (OpenAI, low quality, approved by Thomas) in art/relics/astra_*--relic_*.jpg at 512; originals in /mnt/project-files/art/generated/relics/. Careful: generate_art.py skips only pictures already in its --out folder, so pointing --out at an empty folder makes every picture of that kind again (it did here: 62 unneeded low-quality base relic pictures, kept in /mnt/project-files/art/generated/relics_extra_lowq/, not shipped). Generate straight into art/ or use --redo <ids>.
## Android version (2026-12-04, branch claude/project-thread-kfeqcc)
- Android export preset in export_presets.cfg ("Android": arm64, no internet permission, landscape, package com.pathofchampions.offline, version code 30, version name from application/config/version). project.godot: ETC2/ASTC texture import (required for Android), sensor landscape on handhelds, and the back gesture no longer quits.
- Card art in the APK: art/ has a .gdignore, so exports leave it out (Windows ships it beside the .exe). tools/android/stage_project.py copies the project to build/android_stage, takes the .gdignore off the copy and gives each picture a "keep" .import file, so the 416 pictures go into the APK as plain stored files and the game finds them at res://art as usual. tools/android/build_apk.sh stages, imports, exports and checks that the pictures are inside.
- Fix for every exported build: pictures were read with Image.load_from_file(globalize_path(res://...)), a disk path that doesn't exist inside an APK or .pck. ArtFolder.load_image now reads through FileAccess (png, jpg, webp).
- Touch support (src/ui/touch_input.gd, added by main): long-press shows what hovering shows (the enlarged card and keyword boxes in battle, detail panels, tooltips) and cancels the tap; buttons and panels inside scroll lists pass drags on so lists scroll by finger; the back gesture closes a popup or tooltip or presses the screen's Back button (UITheme.back marks it); buttons are at least 40 px tall and chips, tabs and Back buttons are bigger (UITheme.touch); on Android the view fills the screen (layout at least 1280x800, wider on long phones, no black bars). Desktop behaviour is unchanged (touch support is off without a touch screen).
- Packs > Browse uses Android's own file picker on Android (Godot reads the content:// file it returns).
- Signing: tools/android/debug.keystore (debug key, password "android") is committed so every build installs over the last one and keeps saves.
- CI: .github/workflows/build-android.yml builds the APK on every PR and on main and uploads it ("android-apk").
- Verified here: Godot headless suite, Python tests, an APK export (416 pictures inside, signature checked), the same export as a .pck run by desktop Godot (content, bundled packs, art and pack textures all load from res:// inside the pack; the game starts with no errors), and tools/touch_check.gd under xvfb at 1778x800 (long-press shows the card without playing it, a tap plays it, the back gesture leaves Settings). Not verified: a real phone or tablet, or an Android emulator (neither is available in the build environment).
## Power Fantasy levels (2026-12-04)
- Settings > Power Fantasy picks Normal, Heroic or Mythic. It is a layer on top of the card data (no card was changed), so it reaches every champion and card, including pack champions and future ones. Adventures and encounters use it; local, tournament, tutorial and sandbox battles stay as printed. A battle keeps the level it started with (resume and undo replay the same numbers); the next battle picks up a changed setting.
- Levels live in content/base/power_levels.json (src/engine/power_fantasy.gd reads them). Each has a player and an enemy block: unit_stats and champion_stats (summoned Power and Health, also the stat change of level-ups and transforms), effects (damage, healing, drain, forge and buff numbers), power_effects (extra for star powers and relics), nexus, level_up_needed (level-up thresholds) and level_up (an extra payoff: +Power|+Health, keywords, full heal). Draws, mana and counts never scale.
- Heroic: your champions x2, followers x1.5, effects x1.5, star powers x2, Nexus x1.5, level up in 3/4 of the time with +2|+2 and a full heal; enemies x1.2 with Nexus x1.25. Mythic: champions x3, followers x2, effects x2, star powers x3, Nexus x2, level up in half the time with +4|+4, Overwhelm and a full heal; enemies x1.4 with Nexus x1.5.
- Hand cards show the stats they will be summoned with; the AI counts scaled damage. An adventure keeps the unscaled Nexus after a battle (Combat.base_nexus).
- Battle animations: damage of 5+ shows a bigger number and burst, 10+ a huge golden one; champion level-ups get a golden flourish (flash, pop, double burst and a LEVEL UP banner) at every power level.
- Sims (tools/simulate_adventure.gd power=normal|heroic|mythic; champion level 1, no stars, relics or packs, 10 runs per champion per adventure, all 28 champions on the 7 base adventures, 1960 runs per level): Normal 5%, Heroic 59%, Mythic 78%. Main adventures: Normal 5-9%, Heroic 68-84%, Mythic 85-93%. Nightmares: Normal 0%, Heroic 16-20%, Mythic 46-48%. Weakest on Mythic: Skarn, Hessa, Rhoswen (63-64%); strongest: Oren, Sefa, Veyra (90-94%).
- Verified: 3187 checks, 0 failures, 204 tests (power fantasy block: 5 tests); Python 32 passed; screens checked (Settings, a Mythic battle: screenshot scenario mythic_combat).

## Game feel quick wins (2026-12-04): drag to play, aim arrow, held numbers, impacts, level-ups, round banner
- Audit (headless screenshots and frame recordings): the battle screen is rebuilt after every move (about 12 ms, so not slow), which showed final health and Nexus numbers before the hits landed, reset hover, and gave a one-frame jump before animations start. Planned next: a live board that updates in place and plays combat strike by strike.
- Held numbers: BattleFx.hold() puts the old health and Nexus values on the new widgets before the first frame; play() lands each new value as its hit lands, with a swell of the health badge (CardWidget.stat_pop) or the Nexus number (HudWidgets.pop). Arriving units stay hidden until they fly in.
- Impacts (full effects only): Nexus hits shake the whole battle screen (quake_for(amount), 4-16 px; a new shake replaces a running one and always returns home); hits of 4+ on a unit or 3+ on a Nexus freeze time for 0.07 s (hit-stop through Engine.time_scale, restored to its earlier value, so tools that slow time keep working); damage numbers (sized by the Power Fantasy hit sizes) punch in big and settle.
- Hand: a hovered card rises from its bottom edge, straightens and comes to the front (CardWidget.lift_home/lift_rot).
- Drag to play (src/ui/aim_layer.gd): drag a card above the hand to play it (your board glows as the drop zone); a card that needs a target rises and aims the arrow, and is cast on the target you drop it on; anything else puts it back. Clicking still works. The layer never changes the battle: main turns a drop into an action for _do().
- Targeting arrow: a curved arrow with running lights from a chosen spell, Challenger attacker or blocker to the pointer; it snaps gold to valid targets and turns red over others (main.aim_source()).
- Play arc: the card you play flies from where it left your hand (or where you dropped it) to its board slot and lands with a thud; your spells rise from the hand into the middle (main.play_origin).
- Big moments: a ROUND n banner with whose attack it is (YOUR ATTACK / ENEMY ATTACK, plan step "round"); the level-up flourish from the Power Fantasy work now also shakes the screen.
- Preview GIFs: /mnt/project-files/feel/.
- Verified: 3012 checks, 0 failures, 189 tests; Python 25 passed; validator OK. Feel (timing, drag, shake strength) still needs a person with a real mouse; frame rates on Windows are unchecked.
## Windows build (2026-12-04)
- export_presets.cfg has a "Windows Desktop" preset: PathOfChampions.exe + PathOfChampions.pck (not embedded) + PathOfChampions.console.exe (same game with a console for error output). Product name, description and an original icon (assets/icon.ico, drawn by tools/make_icon.py) are written into the .exe; its file and product version come from project.godot `config/version` (0.30 -> 0.30.0.0). A test checks that `config/version` equals main.VERSION, so a version bump changes both.
- What goes where: scripts, scenes, the font, bundled pack pictures (imported) and every content JSON (include_filter "*.json": base content, fragment folders, bundled packs, tutorials) are in the .pck; tests/, tools/ and build/ are left out. art/ has a .gdignore, so the 416 pictures ship as an "art" folder beside the .exe, which ArtFolder already checks first (players can drop in more there). Saves, settings, user packs and studio exports stay in user:// (%APPDATA%\Godot\app_userdata\Path of Champions - Offline Edition).
- `--smoke-test` (src/build/smoke_test.gd, started at the end of main._ready): checks base content, bundled packs, tutorials, art pictures and pack art, music tracks and sound effects (imported .ogg in the .pck), the profile save, a save round trip, a pack export and import in user://, and a bot battle; prints "SMOKE ..." lines and exits with the number of failures.
- tools/windows/build_windows.sh exports, copies art/, "HOW TO RUN.txt" (tools/windows/HOW_TO_RUN.txt) and the font licence, and zips the folder. .github/workflows/build-windows.yml runs it on demand and on `v*` tags, uploads the folder as an artifact, then runs the smoke test with the .exe on a windows-latest runner.
- Verified in the cloud: the exported .exe carries the icon and version info (read with pefile); the exported .pck run by Godot's Linux release engine passes the smoke test (13/13 after the rebase onto music, sound effects and expansion batch 2), a content fragment folder loads from the .pck, and the windowed game draws the main menu with pack art. Wine crashes on start in the cloud container, so the .exe itself was not run here; the GitHub Windows job is the first real-Windows run. Not checked: a GPU window on Windows, audio, input, SmartScreen.
- Verified: 3198 checks, 0 failures, 206 tests; Python 32 passed (after the rebase onto main with music, sound effects, expansion batch 2, the Astralab balance, Android and Power Fantasy levels; Windows is [preset.0], Android [preset.1]).

## Roster batch 7 (2026-12-04): Garrow, Ilse, Kettu
- The first three champions from the design pipeline (docs/designs/champion_designs_pipeline1.md), picked as the most distinct and needing no engine work. Original names, text and looks.
  - Garrow Thane of Cairnreach (lone champion): grows +1|+1 and adds Vigil at Round Start while he is your only ally; blocking alone gives +2|+0 this round. At 3 Vigil becomes Garrow, the Pass Unbroken (6|8 Tough, Overwhelm; alone: +2|+0 and Barrier each round, draws when he attacks). Spell deck around him: Summit Horn draws him, Cairn Oath is permanent while he is alone, Pass Collapse hits harder with no company. Cairn Echoes (Ephemeral) block early and are gone by Round Start, so he is still alone.
  - Ilse Morrowlark of Lark's Rest (First Light): bonuses for the first card you play each round, using the existing cards_played_round counter (no engine change). At 4 Dawns becomes Ilse, Morning Bell (the first card each round gives allies +1|+0 this round and draws 1).
  - Old Kettu of Barrowback Steppe (ramp): gains a mana gem when summoned; levels when a round starts with 8+ gems; levelled 8|8 Titanic, Overwhelm, makes the costliest card in hand 1 cheaper each Round Start. Barrowback Titan (9 mana 9|9) and Quake Stride finish games.
- Each has a levelled form, 5-7 new cards, a starter deck (30, 27, 27), three star powers, a signature relic, a constellation whose star 4 gives the champion card an item, support cards, and level rewards at 5, 9, 13 and 20 (20 puts an item on one of their cards). All three join every adventure. Source: tools/roster_batch7.py (fragment files content/base/<kind>/roster_batch7.json).
- Tuning from the design: Garrow costs 3 (3|5) instead of 4 and gained the block bonus, Cairn Echo and Roll Call (he won 1 of 60 at first); Ilse levels at 4 Dawns, her base growth is this round only and the levelled buff is +1|+0; Kettu's levelled form is 8|8 and cuts 1 instead of 2; Barrowback Titan deals 2. The design doc keeps the original numbers; the JSON is the source of truth.
- Bot sims, The Ashen Road, level 10, 60 runs each: Garrow 17, Ilse 25, Kettu 28 (whole roster today 0-52, median about 17).
- Art: CHAMPION_LOOKS, CARD_LOOKS and OBJECT_LOOKS entries added and the 35 pictures generated (OpenAI, cards medium, relics and star powers low), shrunk to display size in art/; originals in /mnt/project-files/art/generated/. Spend is logged in /mnt/project-files/art/spend_log.csv.
- tools/art/generate_art.py: with --out pointing somewhere other than art/, pictures the game's art folder already has are now skipped too (--include-game-art makes them anyway). An empty scratch folder had made it redraw 47 existing champion cards.

## Live board (2026-12-04): strike by strike, no jumps between moves
- Strike by strike: each strike in Combat.fx now records what it left behind ("hp" for a unit, "nx" for a Nexus; UI-only, not cloned or saved). BattleFx.plan makes one hit per strike that lands, each starting where the last one left the number, so two attackers tick the Nexus down twice instead of once; anything else (Overwhelm spill, Last Breath, healing) lands once the fighting is over. Strikes are 0.28 s apart (was 0.2) so each one reads. Big single strikes still freeze and shake.
- No jumps: with effects on, the old battle screen stays on top (reparented to a holder) while the new one is laid out hidden; the swap happens in the same frame the animations take hold, so dead units no longer vanish and survivors no longer jump for a frame.
- Hover kept: after a move, the hand card under the pointer is lifted again straight away (main._restore_hover; dropped when the pointer leaves).
- Verified: tests below; frame captures checked for the combat, drag and play arc.

## Combat outcome previews and spell telegraphs (2026-12-04)
- src/ui/combat_preview.gd (no UI, tested): predict(game, me, attack_group, blocks) runs the battle forward on Combat.clone() with public moves only (your attack or blocks, no blocks from the other side, passes) and returns which units take damage or die and what each Nexus loses. Modes: attack (while choosing attackers; the enemy is assumed not to block), block (your blocks as assigned), fight (blocks set) and stack (spells waiting: what they do if you let them resolve). main.preview is computed in _refresh.
- Drawn by aim_layer.gd: a skull on units that die, "-N" on units that are hurt, "-N" (or "LETHAL") by the Nexus; "if unblocked" while you are choosing attackers.
- Spell telegraphs: each waiting spell with a target gets an arrow from its side of the table to the target, labelled with the spell's name (purple for the enemy, blue for yours), with the preview showing what it will do.
- Known limit: the preview assumes nobody casts anything more; effects that pick at random use the clone's copy of the random state.
## Keywords batch 1: engine (2026-12-04, branch claude/project-thread-mx4zlp)
- Thomas asked for more keywords and playstyles (steal, recruit, spawn, blade-dance style attacks, stacking keywords, champion keywords), all with our own names and rules. Target he set: 60-75 keywords, 60-70% of units with one, unique icons for all. Audit before: 34 keywords, 42% of collectible units, 20 keywords on at most one card (tools/keyword_audit.py prints this).
- Engine (details in EFFECT_ENGINE.md "Keywords batch 1"): stacking keywords with visible counts (Sunder, Bloom, Wither, Ember, Brood), champion keywords (Oathbound, Rivalry, Legacy), Pickpocket and Muster; ops add_stacks, spend_stacks, cleanse, steal_unit (Seize), steal_card (Filch), recruit, volley; values stacks/spent/cost; keywords.json fields stacking, harmful, ai_value, stat_per_stack (the in-game validator accepts them). Most new keywords are data (keyword abilities); Wither, Oathbound, Rivalry and Legacy have engine rules.
- AI: unit value uses each keyword's ai_value (per stack), curses count against a unit, and the new ops are scored. Studio: the new ops, conditions, triggers and counters appear in the rule builder (param kind "zone" for steal_card). Battle: units show "Sunder 3" style counts and a RIVAL marker.
- Tokens: base:volley_blade (Spectral Blade), base:broodling in content/base/cards/keywords_batch1.json.
- Next: supporting cards, relics and champions for each new keyword, spreading unused keywords onto cards, keyword icons, then keyword batch 2.
- Verified: 3293 checks, 0 failures, 209 tests (block "keywords batch 1": 5 tests); Python 33 passed; validator OK.

## Roster batch 8 (2026-12-04): Aldous, Mordaunt, Corra, Liesl
- Four more champions from docs/designs/champion_designs_pipeline1.md, original names, text and looks, no engine changes. Source tools/roster_batch8.py (fragment files content/base/<kind>/roster_batch8.json); all four join every adventure.
  - Aldous Graymourn of Duskmarrow (pay with your own Nexus): Toll cards take health from your Nexus (never below 1) and count it as Toll; Ledger of Years hits for the Toll paid, Duskmarrow Collector and Last Coin get Lifesteal once your Nexus is at 10 or less. Levels at 8 Toll into a 6|5 Gloom Lifesteal that gives allies Gloom and drains with them.
  - Mordaunt Vale of Bleakfold (stun the blocker, attack with Fearsome): stuns the strongest enemy when summoned; Fearsome allies hitting the Nexus add Dread. Levels at 3 Dread; levelled he stuns the strongest enemy whenever he attacks. Fog Lamb, Fog Lullaby, Moor Hound, Shepherd's Crook (equipment) and Herd the Nightmares.
  - Corra Tallowmere of Magpie Row (big hand): +1|+1 this round per 2 cards in hand; at Round End adds Hoard with 5+ cards, otherwise draws. Levels at 3 Hoard. Heap of Heirlooms' Power is your hand size, Interest Due hits for half of it, Magpie Fence and Keepsake Peddler grow while the hand is full.
  - Liesl Vantorre of Loomhaven (created cards): Augment champion who Conjures; Loose Threads, Pattern Apprentice and Tapestry Golem make cards, Fray the Edges counts them. Levels at 7 cards created; levelled she makes created cards cheaper and Conjures a unit each Round Start.
- Tuning from the design (the JSON wins): Mordaunt 4|5 and levels at 3 Dread, cheaper Fog Lullaby, sturdier Fog Lamb and Moor Hound (he won 1 of 60 at first); Corra's threshold is 5 cards, her buff is +1|+1, she draws when short, Magpie Fence replaces a draw spell (0 of 60 at first); Liesl levels at 7 and Tapestry Golem makes one Thread.
- Bot sims, The Ashen Road, level 10, 60 runs each: Aldous 23, Mordaunt 32, Corra 21, Liesl 36 (roster median about 17).

## Roster batch 9 (2026-12-04): Maren, Anselm, Oswin
- The last three champions of docs/designs/champion_designs_pipeline1.md, original names, text and looks. Source tools/roster_batch9.py (fragment files content/base/<kind>/roster_batch9.json); all three join every adventure. Base roster cap is 40 (Thomas, via the coordinator): after batch 10 (Rosalind, Hesper) new champions go into content packs.
  - Maren Quillwater of Wellmoor (healing): every heal adds Mended (only real heals count); heals all allies 1 at Round End. Levels at 6 Mended into Maren, the Water Answers: heals also deal 1 to the enemy Nexus (twice each round), Round End heals 2.
  - Anselm Rook of Ebbmarch (recall and replay): Turning Tide recalls an ally 1 cheaper and adds a Return; Tide-Pilot, Dockside Recruiter and Salt Cache have When summoned effects worth replaying. Levels at 3 Returns; levelled, every ally you summon gets +1|+1.
  - Oswin Drownbell of Brinechapel (self-Toss and Deep): Tosses your own deck, never below 8 cards; Sunken Toll and Low Tide Prayer get stronger at 15 cards or fewer. Levels after 12 Tossed.
- AI: recalling your own unit now scores well when the unit has a When summoned or Play effect and you have the mana to replay it (AIPlayer._worth_replaying); otherwise it is still avoided.
- Tuning from the design (the JSON wins): Maren 2|3, levels at 6, levelled ping twice a round and no Lifesteal, Tidewell Rite costs 5 (she won 46 of 60 at first); Anselm 3|3 and levels at 3 Returns (13 of 60 at first).
- Bot sims, The Ashen Road, level 10, 60 runs each: Maren 30, Anselm 23, Oswin 33 (roster median about 17).
- Art: 33 pictures (cards medium, relics and star powers low); spend logged in /mnt/project-files/art/spend_log.csv.

## Draw and mana animations (2026-12-04)
- Draws: BattleFx.snapshot keeps your hand; new_hand_cards(before, after) finds the cards that joined it (drawn or created). Each one is hidden by hold() and then slides out of your deck pile, small and tilted, turning into its place in the fan (0.12 s apart). Reduced effects fade them in.
- Mana: snapshot keeps [mana, gems, spell mana] per side; a "mana" step blends the row from the old values to the new ones: spent gems fade with a glow, refilled and new gems light up, spell mana the same (HudWidgets.hold_mana/play_mana, mana_t).
- Lesson for tweens: a property tween that shares a parallel step with a callback reads its start value before the callback runs, so start values are given with from().

## Spell target preview (2026-12-04)
- While you aim a card at a target (drag or click-then-point) or drag an untargeted card over the board, the board shows what it will do before you let go: a skull on units that die, a damage pill on units that live, plus "+N" heals, "+a|+b" stat changes, "Stunned", "Frozen" and "Leaves" (recalled or obliterated), and Nexus damage or LETHAL by the orbs.
- CombatPreview.predict_play(game, me, action) plays the card on Combat.clone() and lets the other side pass once (public moves only), then CombatPreview.compare() lists the changes. Played during a fight, it includes the fight. main.play_preview(index, target) caches it per card, target and battle step; AimLayer.current_preview() picks it over the fight preview while you aim; AimLayer.marks_for(outcome) turns an outcome into icons (tested).
- Damage is now measured from the unit's damage counter, so Tough and stat buffs are read correctly (Cinder Bolt on a Tough unit shows -2).

## Roster batch 10 (2026-12-04): Rosalind, Hesper (base roster complete at 40)
- The last two base champions, from docs/designs/champion_designs_pipeline2.md, original names, text and looks. Source tools/roster_batch10.py (fragment files content/base/<kind>/roster_batch10.json). A test checks the base game has exactly 40 champions; new ones go into content packs (expansion1).
  - Rosalind Vey of Chorale Hollow (stance swap): four forms. Anthem rewards playing units, Dirge rewards casting spells; she swaps at every Round End unless Held (Hold the Note), and Key Change swaps her at once (a key_change counter her forms read on spell_cast, so no new target was needed). Both add Harmony; at 5 she levels into the matching stance (Crescendo, Requiem), whose Chord (a unit and a spell in the same round) Rallies or draws.
  - Hesper Vane of Gale Point (charge and release): Charge builds each Round Start and with each spell; Open the Lamp spends it all on one enemy plus half (up to 5) to the Nexus, drawing 1 if 6 or more was spent. Levels at 8 Charge stored; levelled she releases by herself at Round End with 10 or more (all enemies at 15).
- Engine: transforming into a champion card keeps the items on the card (Combat.transform), so star and level items survive Rosalind's swaps.
- UI: card details now list the custom counters a card's own rules use ("Your counters: Charge 4"), next to the level-up progress (CardView.counter_lines). Internal helpers (chord_*, gf_*, key_change) are hidden.
- Tuning from the design (the JSON wins): Rosalind 3|4 (Dirge 2|5), levels at 5 Harmony, sturdier starter deck (5 of 60 at first); Hesper 3|5, levels at 8 Charge instead of a Great Release (the bot spends Charge early and never levelled), Open the Lamp draws instead of counting releases, Storm Kite 2|3, Lamp Warden 4|5 (1 of 60 at first).
- Bot sims, The Ashen Road, level 10, 60 runs each: Rosalind 26, Hesper 19 (roster median about 17).
- Art: 24 pictures (cards medium, relics and star powers low); spend logged in /mnt/project-files/art/spend_log.csv.

## Branching level-ups and the level-up card flip (2026-12-04)
- Engine: champion cards can have `level_paths` (several forms) instead of `level_up`. The first path whose counter is reached wins; paths that finish together, or share a counter, let the owner choose (a "path" choice answered with "choose"). Paths can need a power (`requires_power`, so constellation stars unlock paths) or effect-engine `conditions`, and forms can chain further. The path taken is recorded per unit and side; the new condition `took_path` lets star powers, relics and cards react. Items carry over to every path's form. Details in EFFECT_ENGINE.md "Branching level-ups".
- AI: rates each form from its card data and personality (AIPlayer.path_score); Hard tries each pick on a copy. Studio: LEVEL UP has three modes (none, one form, branching paths) with add, remove and duplicate per path, counter, form, required power and conditions. Validators (in-game and tools/validate_content.py) and the schema check paths. Card details show progress on every open path; the choice panel names each path.
- Content (tools/level_paths_showcase.py): Kael picks Apex Hunter or the new Pit Warlord at 2 kills; Corvin becomes Lord of the Fen (4 allies die) or the new Ferryman (4 enemies die), whichever comes first, and his 6-star power adds a Ferryman-only part; Rhoswen's Unfallen form goes on to Dawnwarden (7 blocks) or, with her 3-star power, Lantern Saint (5 allies survive damage). 4 new pictures (medium, $0.20 incl. 2 redos).
- Animation (src/ui/battle_fx.gd): a levelling champion keeps its old face until its moment, then rises, turns edge-on and comes back as the new form with light rays, two bursts, "LEVEL UP" and the path name; the new form's extra Health lands with the flip instead of as a heal. Reduced effects: just the turn. A chain of forms in one move flips once. Record: tools/anim_frames.gd -- <dir> full level_up; screenshot scenario "level_paths" shows the choice panel.
- Balance (tools/champion_matchups.gd, 6 games vs each of 37 champions, before -> after): Kael 31% -> 32%, Corvin 45% -> 43%, Rhoswen 47% -> 49% (within noise).
- Tests: block "branching level-ups (level_paths)", 7 tests.
## Regional cards batch 1 (2026-12-04): nine regions, 213 general cards
- Nine base regions, each grouping 3-5 champion homelands: Crimson Reach (Veyra, Kael, Grask, Aldous), Iron Dominion (Sorvane, Varek, Tova), Frostmere (Ysolde, Rhoswen, Garrow, Kettu), Gearhaven (Tamsin, Specimen V, Skarn, Liesl, Idris), Cinderholt (Orla, Hessa, Vesna, Sefa), Hollowfen (Corvin, Gorm, Vel'Zhar, Mordaunt, Rosalind), Saltspire (Nerra, Oswin, Anselm, Corra, Hesper), Starweald (Mirela, Lio, Caius, Ilse, Kaito), Thornwild (Oren, Brisa, Hollis, Tibbet, Maren). A champion's `region` is now the region; the old value is kept as `homeland`. Mapping in tools/regional_cards_batch1.py (HOMELANDS, assign_regions); switching back only needs `region` set from `homeland`.
- 213 general collectible cards (22-25 per region: units, spells, landmarks, equipment; mostly common, some rare, a few epic, one legendary each), all original. Source tools/regional_cards_batch1.py, fragment files content/base/cards/regional_<region>.json, every card in every base adventure's pool. Each card prints its `region`.
- Keywords: collectible units with a keyword went from 42% to 70%. Every keyword is on at least 8 cards counting the keywords thread's 24 keyword cards (Brood, Rivalry, Legacy and Muster stay light; that thread is building their archetypes).
- Card rewards now favour the run's regions (AdventureRun._favour_regions): 2 of every 3 offered cards come from the regions of the champion and its supports, the third from the whole pool. Adventure setting `regional_offers` (default 2; 0 turns it off). Shops use the same offers.
- Balance: tools/regional_sim.gd builds a deck per region and plays 3,000 bot games (regions against each other and against starter decks). After tuning, region decks win 41-62%, no stalls, and no card wins far above its deck except a few expensive late-game cards (they are played in long games). Re-run after changes: `godot --headless --path . -s tools/regional_sim.gd -- 24 normal region=Frostmere`.
- Quality pass before merging: cut 6 near-duplicates (a second Vulnerable lookout, a second plain Muster unit, two Lurk-only bodies, a third Double Attack monk, a keyword-only lamplighter); gave every keyword-only body a small ability that ties into its region (e.g. Molten Charger gains Ember on Nexus hits, Spectral Hound leaves a Wisp, Mossback Toad Blooms when it survives); spread Pickpocket and Lurk over several regions instead of five elusive thieves; renamed cards whose names were too close to existing card-game names (Rimefall, Raid the Hold, Strip for Parts, Pikeline Lancer, Sandpit Veteran, Duel Marshal, Wound for Wound).
## Adventure powers batch 2 and power rules (2026-12-04)
- Thomas asked for many more adventure powers with variety and art. With the polish thread's batch 1 (48) and this batch, a run can now offer 192 powers (was 9): this batch adds 97 universal powers (33 common, 33 rare, 19 epic, 12 legendary) and one power for every base champion (38), all original designs. Source tools/powers_batch2.py (fragment files content/base/powers/adventure_powers2.json and champion_powers2.json; the JSON wins after tuning).
- Coverage: every archetype (frostbite, self-damage, spells, equipment, landmarks, swarm, revive, deck-burn, discard, heal, hand size, created cards, lone champion, first card, ramp, Toll), keyword batch 1 (Sunder, Bloom, Wither, Ember, Brood, Oathbound, Rivalry, Legacy, Volley, Pickpocket, Muster), keyword batch 2 (Thorns, Grudge, Momentum, Scavenger, Spellbound, Omen, Afterimage, Martyr, Ascendant, Inspire/Herald, Brimming, Undertow, Mantle/Echo of Legend, Warcry) plus Elusive, Challenger, Tough, Fearsome, Overwhelm, Barrier, Lifesteal, Last Breath, Stun. Economy powers give gold, max Nexus, rerolls or a revive.
- Merged with batch 1: 4 of this batch's powers duplicated batch 1 and were dropped (Whetted Ranks, Grave Candles, Leaky Inkpot, Loose Pockets); 7 that overlapped were reworked (Quilted Coats, Hoarfrost Road, Ravenous Tide, Endless Winter, Champion's Crest, Champion's Ascent, Warlord's Banner); id clashes renamed (Steady Breath, Blade Tempest, Giant's Footfall, Shallow Graves). Prerequisites point at batch 1 powers too (Hollow Choir needs Grave Whispers, Shallow Graves, Ancestor Bell or Restless Dead).
- Power rules (AdventureRun "power rules", documented in CONTENT_SCHEMA.md): `universal` (joins every adventure's pool, no adventures.json edits), `champion`/`champions` (only for that champion or a support), `requires` (another power, any of several, N deck cards with a tag, N powers held), `excludes` (both ways; the three Pacts exclude each other; Late Bloom excludes Mana Well and Star Well), `weight` and `synergy` (offers lean toward powers your deck fits), `stack` (take a power again; each copy fires with its own limits; the run sidebar shows "x2"), `on_gain` and `after_win` (gold, heal, max Nexus, rerolls, revives). The in-game and Python validators check them. Reward cards name a champion power as "<Champion> power". Batch 1 powers can use the same fields.
- Balance: tools/power_sim.gd plays each power with 10 champions against the foes of the five normal adventures (24 battles each, same seeds with and without the power), then hand-picked combos plus every pair of legendaries. Report: docs/balance/powers_batch2_sim.md. Baseline win rate is about 70% (bot vs bot). First pass flagged 13 powers; tuned: Gilded Glove (rounds 3 and 5 only), Thieves' Guildmark (from round 3, buff once a round), Seed Packet (first two summons), Unwritten Margins, Star-Reader's Ink, Pact of Fury (1 self-damage, was 2), Pact of Plenty (reworked), Thornskin Draught (spares 1-Health units), Scrap Heap and Bell Below (counters instead of cards that hurt the bot), Giant's Footfall (cost 5+). Second pass on the merged pool (192 powers, baseline about 63%): tuned 11 powers, mostly batch 1 Round Start powers that fired every round (Endless Column, Unwritten End, Restless Dead, White Silence, Call to Arms, Cold Snap, Muster Drums, Rummage Sale) plus Warlord's Banner, Blight Dust and Pact of Stone; before/after numbers at the end of the report. Batch 1 tunes were made in the JSON (the JSON is the source of truth; tools/powers_batch1.py would undo them). No power errors or stalls in any battle. Strongest left: Everwinter (+29, legendary, within its +35 line), White Silence (+25, epic) and Thieves' Guildmark (+26, legendary).
- Art: 139 icons (OpenAI, low quality, $3.48, logged), 512 px in art/powers, originals in /mnt/project-files/art/generated/powers; looks in tools/art/power_looks.json (make_art_list.py reads it).
- Tests: block "adventure powers batch 2" in run_tests.gd (content valid, pool and champion rules, requires/excludes/stack/on_gain/after_win, stacked copies fire twice, a bot battle with every power). Four roster tests now count only `kind: star_power` powers as star powers.

## Battle lane (2026-12-04)
- While a fight is declared, or you are lining up an attack, the units in it leave the bench and face each other in the lane as big full-art cards (140x192, the art fills the card with stats and keywords on top): each attacker above or below its blocker, or an empty place marked OPEN (attack planning) or UNBLOCKED. A gold crossed-blades mark sits between each attacker and its blocker. Units not in the fight wait on a small bench at the left of each row (overlapping when there are many); both benches have the same width so the pairs line up.
- main.combat_pairs() lists the pairs (declared attacks with your planned blocks, or attack_group with challenges); _fill_battle_lane builds both rows; lane_card_size(n) shrinks the cards so six pairs still fit; bench_width() follows the fuller side.
- A finished fight stays in the lane while its blows play out (fight_lane, held for that battle step only and only with effects on), then the survivors glide back to the bench. BattleFx.play now also animates a size change (bench to lane and back), not only the position.
- The cards use CardWidget, so the full-art frame from the polish thread applies to the lane automatically when it lands.

## Reward card flips (2026-12-04)
- Reward offers arrive face down and turn over one after another (src/ui/reward_reveal.gd): each card narrows to its edge showing a card back, then opens on its face. Rare and better rewards finish with a ring of light in their rarity colour; legendary ones add rays and the reward sound. Reduced effects fade the faces in; effects off shows them at once.
- Played once per offer: adventure_screens.revealed_offer remembers the offer it has shown, so redraws do not replay it and a reroll (a new offer) does. Rarity comes from the power, relic or item; support champions are legendary, champion cards epic, other cards common (AdventureScreens.reward_rarity).

## Full-art card frames and readable rules text (2026-12-04, polish thread)
- CardWidget (src/ui/card_widget.gd) is redrawn in the game's own full-art style. The picture (or the procedural scene) fills the card; a dark veil rises from the bottom; the name sits on a ribbon banner with Power (amber cut diamond) and Health (crimson hexagon) set into its ends; the cost is a sapphire in an eight-pointed gold ring. Units have a steel frame, champions a gold double frame with crest and corner flourishes. Spells show their picture in a pointed arch whose frame colour and keystone glyph give the speed (Burst amber flash, Fast violet chevrons, Slow blue hourglass, Focus teal ring), so speed never relies on colour alone. Landmarks sit behind a battlement skyline, equipment in a shield. The API is unchanged (setup(info, mark, compact)); compact board cards keep big stats, keywords and the banner.
- The text panel grows with the text: font shrinks down to a floor before the art gives up more than its top 44%; long names shrink to fit the banner and split over two lines when one line would be too small.
- Rules text is highlighted by src/ui/card_text.gd (pure, tested): trigger labels bold, keyword names gold, rules words (Stun, Recall, Foresee, Countdown...) blue, stat changes green/red (blue/orange in the colour-safe palette). The hover panel explains up to three keywords and rules words named in a card's text (CardText.glossary).
- Tests now live in separate files too: run_tests.gd finds tests/suites/*.gd (base tests/suite.gd) by itself, so branches stop editing the end of one shared file. First suite: tests/suites/card_frames.gd.

## Adventure powers batch 1 and accessibility (2026-12-04, polish thread)
- 48 new adventure powers (tools/powers_batch1.py, content/base/powers/adventure_powers_batch1.json): 16 common, 14 rare, 12 epic, 6 legendary, across 16 playstyles (aggro, defence, spells, equipment, frostbite, self-damage, countdown, swarm, revive, deck-burn, discard, draw, champion, mana, universal). Each has an "archetype" tag, a picture (art/powers, low quality, $1.20) and is in every adventure's power pool; every adventure can now roll legendaries (power_weights legendary 1). Before this batch the adventure pools held 9 powers. Tests: tests/suites/adventure_powers.gd (a full bot game with each power, no engine errors).
- Accessibility settings (Settings > Accessibility): card text size (Normal, Large, Larger: UITheme.text_scale), colour-blind safe colours (UITheme.colour_safe: blue/orange for gains, losses and playable glows; CardText "colour_safe" palette), and Reduce motion (UITheme.reduced_motion: no hover tweens; battle effects capped at Reduced).
- Keyboard play and rebindable keys (src/ui/key_bindings.gd, pure and tested; Settings > Controls). Defaults: Space pass/attack/block/confirm, Escape cancel or Back, A choose every attacker, Ctrl+Z/Ctrl+Y undo/redo, S skip, L log, 1-9 and 0 play hand cards. Rebinding swaps with an action that already used the key; Escape keeps the old key. main.handle_key(event) runs them (tests drive it directly). Tests: tests/suites/accessibility.gd.

## Map stops: upgrade, card removal, treasure, secret bosses (2026-12-04)
- Upgrade stops offer three different deck cards, each with an upgrade that fits it (content/base/items/upgrades.json: Honed +1|+1 for units and champions, Refined costs 1 less for spells, equipment and landmarks; items marked `"archetype": "upgrade"`, kept out of ordinary item rewards). The choice goes through the reward screen and flips like other rewards; rerolls work.
- Card removal stops remove up to `removals` cards for free on a full-deck screen (adventure_screens.show_removal, AdventureRun.why_cannot_purge/purge_card); never the champion, the deck keeps at least 10, and you may leave without removing anything.
- Treasure stops give their `reward`, by default 30 gold and a choice of rare or better powers (reward `min_rarity`, also usable on relic and power choices).
- Secret stops: a node with `secret` conditions (elites won, gold, powers, Nexus, visited stops) is hidden and unreachable until they all hold; the map shows a purple hint meanwhile and labels the stop SECRET once found. Frostmere has a secret boss, The Pale Sovereign, after both elite battles (epic or better relic choice).
- Generated maps (random, endless, daily) now include upgrade, removal and treasure stops; the studio map editor has the new types, Cards removed and a Secret stop section; both validators check them. New map glyphs: arrow on an anvil, struck-through card, chest.

## Keywords content 1 and the Expansion 1 pack (2026-12-04, branch claude/project-thread-mx4zlp)
- Thomas capped the base game at 40 champions (2026-12-04). Champions beyond that go in the bundled pack content/packs/expansion1 (id "expansion1", depends on base, ids "expansion1:", fragment files per batch so threads never share a file). Bundled and installed packs now load fragment files <kind>/*.json too (CardDB.load_user_pack, same order as base).
- tools/keywords_content1.py builds four champions for the keyword batch 1 playstyles, each with two forms, a 25-card starter deck, 1/3/6 star powers, a signature relic and a constellation (the roster batch 7 package): Tansy Gallowglass (thief: Pickpocket and Filch, stolen cards cost 1 less; levels after 5 steals), Seren Vael (blade-caller: Volley on attack, Oathbound followers; levels after 6 blades), Brannoc Emberjaw (smith: Ember every Round Start, Sunder; levels after 8 keyword stacks), Oriel Mossveil (grove witch: Bloom, Wither, Cleanse; levels after 8 stacks).
- In base (content/base/<kind>/keywords_content1.json, added to every adventure's pools): 24 keyword cards (6 per playstyle: steal, volley/Oathbound, Ember/Sunder, Bloom/Wither) and 8 universal relics (Thief's Glove, Borrowed Purse, Phantom Quiver, Oathstone Ring, Banked Coals, Splitting Maul, Gardener's Shears, Rotting Censer).
- Engine fix: a card steal's you_steal event has no event unit (it used to default to the listening unit).
- Bot sims (Ashen Road, level 10, 60 runs; roster median about 17): Tansy 16, Seren 13, Brannoc 15, Oriel 20. Tuning on the way: Seren's Volley 1 -> 2 and blades +1|+0 on Glinting Cut (was 4/60); Oriel's Wither only on summon, Seedling Sprite 2 mana, Rot Whisper 3 mana, Blight Tender withers one enemy (was 34/60).

## Keywords batch 2: engine (2026-12-04, branch claude/project-thread-mx4zlp)
- 16 more original keywords, mostly data (keyword abilities): Herald, Echo of Legend, Mantle, Warcry, Afterimage, Brimming, Undertow, Grudge, Momentum, Thorns N (stacking), Martyr, Scavenger, Omen, Spellbound, Ascendant, Inspire. 60 keywords now (target 60-75). Details in EFFECT_ENGINE.md "Keywords batch 2".
- Engine: ops summon_copy and inherit, trigger on_struck, condition event_card_is_champion, keyword field stat_from_count (Brimming, Ascendant), draw {champion: true}, count levelups.
- Verified: block "keywords batch 2" (2 tests).
- Brimming was first called Hoard; renamed because Corra (roster batch 8) already uses a Hoard counter.

## Keyword icons (2026-12-04, branch claude/project-thread-mx4zlp)
- One original icon per keyword (all 60), one shared style (gold emblem on a dark round badge), made with OpenAI at low quality from tools/art/keyword_icons.py (GLYPHS: one symbol per keyword; a Python test checks it covers keywords.json and that every icon file exists). Shipped as 128 px PNGs in art/keywords/base--<id>.png (tools/art/shrink_art.py copies display-size pictures out of /mnt/project-files/art/generated).
- ArtFolder kind "keywords" and ArtFolder.keyword_icon(id) (plain ids are base). The hover keyword boxes show the icon beside the name; Settings counts keyword icons. Card faces still list keywords as text (left for the battle board rework).
- New keywords need a GLYPHS entry and an icon: run keyword_icons.py, generate_art.py --backend openai --quality low on that CSV, then shrink_art.py --only keywords.
- Verified: test_keyword_icons_for_every_keyword and test_keyword_icon_list_covers_every_keyword.

## Keywords content 2, keyword spread 1 and content 3 (2026-12-04, branch claude/project-thread-mx4zlp)
- tools/keywords_content2.py: 35 base cards for the batch 2 keywords (two or more units per keyword, plus Herald's Summons, Fading Double and Briar Coat) and 6 universal relics (Herald's Horn, Saga Medallion, Briar Bracer, Grief Token, Omen Candle, Scavenger's Sack). Fragment files content/base/<kind>/keywords_content2.json; all in every adventure's card and relic pools.
- tools/keyword_spread1.py: four existing units got the keyword their champion's deck wants (Gluttonous Grub Brood 1, Veil Squire and Echo Duelist Oathbound, Bellows Hand Ember 1). Stats unchanged. A wider spread was dropped because the regional cards (PR 19) already lifted coverage.
- Coverage (tools/keyword_audit.py), with the regional cards: 255 of 348 collectible base units carry a keyword (73%; target 60-70%, over because every keyword card has one); a Python test keeps it at 60% or more.
- Verified: test_kwc2_cards_use_their_keywords, test_kwc2_relics, test_keyword_audit_runs.
- tools/keywords_content3.py: four more Expansion 1 champions for the batch 1 keywords that had none, with supporting base cards (23) and 4 universal relics (Duelist's Tally, Brood Jar, Order Charter, Recruiting Drum):
  - Dain Corrowmark (Rivalry): Rival kills draw; levels after 3 Rivals defeated; Call Out grants Rivalry, Blood Feud pumps Rivalry allies.
  - Vessa Hivecroft (Brood): hatches a Broodling when summoned, spreads Brood; levels after 4 Broodlings (the Broodling token now counts "broodlings"); levelled, dying Broodlings hit the enemy Nexus.
  - Hallam Oakes (Oathbound and Legacy): when he attacks, Oathbound allies get +1|+1 for good (Legacy keeps it for the next battles); levels after 2 attacks.
  - Ebba Stonemarch (Muster): recruits from the deck at Round End when the board is thin; levels after 5 recruits.
- Engine: effect field with_keyword (damage, heal, buff, grant_keyword) limits the targets to units with that keyword ("your allies with Legacy"); granting Rivalry marks a Rival at once.
- Bot sims (Ashen Road, level 10, 60 runs; roster median about 17): Dain 21, Vessa 15, Hallam 21, Ebba 22 (first pass: 31, 3, 7, 55).
- Verified: test_kwc3_expansion_champions, test_kwc3_level_ups_and_filters.
## Skarn and Lio retune, screen fades, check boxes (2026-12-04, polish thread)
- Skarn was losing to his own deck: the starter drew and tossed so much that most games ended by deck-out around round 7. Skarn now draws 1 (not 2) when summoned, and his starter swaps 2 Clear the Clutter for a third Rubble Golem and a third Spark. Lio is 3|3 (was 2|3), creates a Spark when summoned, gains +1|+1 (was +1|+0) per spell this round, and levels after 5 spells (was 6); levelled Lio is 4|5 with Quick Attack. Starter round robin (champion_matchups.gd, 6 games each vs 39 champions): Skarn 5% to 38%, Lio 18% to 30%. Ashen Road at level 10 (60 runs): Skarn 10 to 33, Lio 14 to 27 (Veyra 28, Ilse 22, Kael 21). Tests: tests/suites/skarn_lio_balance.gd.
- Screens fade in over 0.2 s when the screen changes (main._fade_in; not on battle refreshes, not with Reduce motion or effects off).
- Check boxes use clear drawn icons (UITheme.check_icon): an outlined box when off, gold with a tick when on.
- Veyra's region no longer reads "Placeholder: Crimson Reach" on the Champions screen.

## Release 0.31 (2026-12-04, release owner: polish thread)
- VERSION 0.31 in main.gd and project.godot. Notes in docs/releases/0.31.md. The Windows zip and Android APK come from this PR's CI build artifacts (Build Windows and Android build workflows) and are copied to /mnt/project-files/releases/.

## Regional starter decks (2026-12-04)
- Every base starter deck except Rosalind's and Hesper's now plays cards from its champion's region in place of generic filler (Ashen Recruit, Gate Shieldbearer, Mire Troll, Dusk Skirmisher, Cellar Horror and the like): 2 to 14 regional cards per deck, no cards from other regions, same deck sizes, champion cards untouched (batch 7-9 unique-card counts kept, as the champion thread asked). Neutral removal and draw (Cinder Bolt, Spark, Wandering Scribe) stay where decks need them. Source: tools/starter_decks_regional.py (SWAPS per champion; safe to re-run; the JSON is the source of truth after tuning).
- The 6 regional card pictures committed at full size in batch 1 are now display size, and the 207 missing ones are in (OpenAI, low quality; Meteor Shower needed a gentler prompt). Every regional card has a picture.
- Balance: `simulate_adventure.gd -- 60 base:adv_ashen_road level=10 nopacks`, old against new starters: roster median 20 -> 23 wins of 60, mean 21.2 -> 22.0. Swaps that cost a champion more than noise were retested at 120-200 runs and replaced (Corvin, Ysolde, Gorm, Aldous, Anselm, Vesna kept their tougher filler or got different regional cards; Kaito and Ilse dropped Cloudstep Monk, which made them win 60%+). Biggest moves after tuning: Maren 43 -> 23 and Oswin 36 -> 23 (were top), Vel'Zhar 12 -> 26, Brisa 27 -> 39, Hessa 17 -> 28, Kael 23 -> 33. Skarn and Lio were rechecked on top of the polish thread's retune (120 runs: Skarn 65 -> 67, Lio 53 -> 52). Outliers that were already outliers before the change: Sefa (51), Oren (42) high; Varek, Tamsin, Hollis, Mirela (5-7) low.

## Full champion editor (2026-12-04, branch claude/project-thread-s0601w)
- Studio Champions tab is now a champion workshop (src/ui/studio_champion.gd, data in src/studio/champion_kit.gd, no UI there). Tabs: Overview (id, name, region from the nine or your own, homeland, description, portrait, unlock rules, support cards, copy/export/delete the whole champion), Cards and forms (champion card stats, keywords, level-up rule or branching paths with conditions, own counters, abilities in the rule builder, new level-up forms and extra forms, champion spell), Starting deck, Levels 1-50 (level template picker, template rewards in grey, the champion's own rewards: numbers, cards, powers, relics, card items), Stars (constellation variants, make default, the 6 main stars with inline star powers in the rule builder or bonuses, upgrades via replaces, bonus stars, a link to the star map editor), Signature relic (create, lock to the champion, unlock at a level, abilities), Playtest (any star 0-6 and level 1-50, bonus stars, signature relic, enemy deck and AI).
- New makes a complete playable champion in one undo step: champion card, levelled form, champion spell, starter deck, 3 star powers, a 6-star constellation with 5 bonus stars, signature relic and a level 9 relic unlock. Duplicate copies a whole champion (base ones too) with new ids and every reference remapped; Delete removes the champion and the parts nothing else uses. Every edit on the page (champion plus any part) is one undo step (StudioModel.batch). Renaming an id now moves references across the pack.
- Portrait: borrow any game picture from a gallery, or use a picture file from disk (copied into the pack's images folder, shrunk to 704 wide); the painted emblem and hue stay as the fallback. Pack exports now carry the pictures the cards use (base64 "images"), and imports write only valid pictures under images/.
- Champion fields: `champion_spell` (a spell card) and `forms` (extra unit forms reached by Transform) are new and optional; both validators check them, and the in-game validator now also checks level rewards and unlock rules. Progression.combine_bonuses is shared with the playtest. Describe now says "Draw 1 champion from your deck" for draw {champion: true}.
- tools/champion_editor_shot.gd renders any tab (xvfb-run, see the header).
- Verified: tests/suites/champion_editor.gd (8 tests: complete new champion that loads and plays a battle, copying Veyra, rename, delete with shared parts, export/import with picture, validator, every tab with forms/rewards/variants/picture/playtest at 3 stars, base champion copy).

## Multi-target spells, Capture and champion spells (2026-12-04, game feel thread)
- Multi-target spells: card field `targets` (2 or 3 target kinds, chosen in order, all different); effects aim at chosen, chosen2, chosen3 or all_chosen. Combat.target_specs/target_options(p, c, slot), legal_actions lists the combinations (at most 36 per card), and each pick is checked on its own when the spell resolves (a lost or shielded pick drops out). The AI scores each pick with the effects aimed at it.
- Battle screen: click a multi-target card, then click each target in turn ("Choose target 1 of 2"); picked units glow gold and show TARGET 1/2. Dragging the card onto a unit makes the first pick. The outcome preview icons appear when the last pick is aimed at (a captured unit shows "Captured"); picked targets carry a numbered gold badge, and spells waiting on the stack point an arrow at every pick.
- Capture: op capture {target, holder} (Combat.capture/release_captured). The captured unit sits inside its holder and comes back to its owner when the holder dies, is recalled or obliterated (lost if the board is full). Counter units_captured, trigger you_capture.
- Champion spells: card field champion_spell_of. Playing one moves that champion (any form) from your deck to the top, or shuffles one in when you have none in deck, hand or board. Card text says "champion spell"; the details explain the rule.
- Studio: Second/Third target pickers and "Champion spell of" on spell cards; capture's holder appears in the rule builder like any target.
- New cards (content/base/cards/champion_spells_capture.json, with OpenAI pictures at medium quality, about $0.25): Rite of the Red Vow (Veyra), Tempering Call (Orla), Tidecaller's Summons (Nerra), Forked Ember, Threefold Chill, Lantern Binding, Mire Gaoler.
- Verified: tests/suites/champion_spells_capture.gd (10 tests).

## Quests, challenges and achievements batch 2 (2026-12-04, branch claude/project-thread-1d7moy)
- Schedule in legend.json "schedule": reset hour, first day of the week, quests per period and swaps per period (1 daily, 1 weekly). Goals.key_for/time_left use it; keys for the default midnight and Monday are unchanged, so saved quests carry over.
- Generated challenges: rotating quests can "pick" a champion, region or adventure from the period's seed (Featured Champion, Regional Patrol, Champion of the Week, Road of the Week, Pride of a region). Quests have weights, and daily quests can be limited to weekdays (Weekend Warrior on Saturday and Sunday). The same day gives the same quests and picks on every machine, offline.
- Swap: one daily and one weekly quest can be swapped for another (seeded, so it is the same swap everywhere).
- New stats: battle stats counted from every battle against the AI (cards played, spells cast, champion level-ups, Nexus strikes, enemy units destroyed, blocks), single battles won, tournaments won, mode wins (per mode), and live profile stats (champion level, bought stars, champions unlocked, legend level, deepest Endless floor, regions won).
- Achievements: 32 new account achievements (cards, spells, level-ups, modes, tournaments, legend levels, unlocks, stars, regions, Endless floors) and 10 champion templates that give every champion (base and packs) achievements: first win, 3 wins (the old per-champion Path achievements stay as they were), 10 wins, a Nightmare win, levels 10/30/50, 3 and 6 stars, 10 level-ups in battle. 40 base champions now have 10 achievements each.
- 21 new daily, weekly and monthly quests (content/base/quests/challenges_batch2.json).
- Quests screen: Claim all, Swap buttons, achievements split into Account and Champions tabs with a champion picker and per-champion counts. The end-of-run screen names achievements as achievements. Studio quest editor: region, mode, every-champion templates, pick, weight and weekdays.
- Rewards use only existing currencies; a test checks every currency can be earned offline (adventures, legend levels or quests).
- Fixed: the "Mirela of's Path" and "Rhoswen of's Path" names.
- Verified: tests/suites/quests_challenges.gd (8 tests), plus the 0.19 quest tests.

## Modes batch: monthly trial, Nightmare of the week, champion draft, constellation trials, rule twists (2026-12-04, branch claude/project-thread-2x1kxt)
- The five modes the coordinator listed (endless, boss rush, daily seeded, draft, double champion) already shipped in 0.20/0.21. This batch fixes their weak spots and adds the modes from the spec that were still missing. 12 modes now.
- Rule twists: modes.json `twists` + `twist_count`, picked by the seed, so everyone gets the same twist that day or month. A twist is adventure mutators (enemy powers, Nexus, items, AI level) and/or start changes (Nexus, gold, revives, rerolls, powers); Modes._apply_rules merges them. Modes can also carry fixed `mutators`/`start`. The Daily Road now has one twist from nine (for example "Lean Road: 4 less Nexus, 60 more gold").
- Monthly Trial (seed "month", 3 attempts a month): a 10-column map at difficulty 5, enemies on Hard with 4 more Nexus and two curses for the month, plus one legendary blessing.
- Nightmare of the Week: a copy of one loaded Nightmare adventure picked by the week, open to every champion before its unlock, with one blessing. Counts as a Nightmare win for quests.
- Wild Draft (champion draft): `champion_offers: 3` offers three random unlocked champions (main.mode_champions; a new set after each run), then a card draft.
- Draft offers: each offer now holds one of the champion's own cards and one from its region when it can. Draft Road gives 2 rerolls (Wild Draft 3) to spend on new offers, and the screen marks a suggested pick (AdventureRun.draft_suggest, which the simulator bot now uses; pick=first for the old behaviour).
- Constellation trials (`level`, `stars`, `bonus_nodes`, `relics`): Starfall Trial plays every champion at level 30 with all six stars and every bonus star of its chosen constellation (custom variants too) against Hard enemies; Starless Road plays with no stars, no level rewards and no relics. Progression.start_bonuses(champ, fixed) computes this without touching the profile.
- Modes screen: the Weekly card no longer wraps its subtitle one letter per line; seeded modes list this period's Nightmare, enemy twist and rule twists.
- Validator (tools/validate_content.py): new kinds, seed month, twists, mutators/start keys, level/stars/champion_offers ranges.
- Bot sims (simulate_adventure.gd, 6 champions x 8 runs, level 1): Uncharted Road 21%, Draft Road 19% with suggested picks (22% before with random offers, 5% in 0.21). Level 20 with all stars: Monthly Trial 12/12, Nightmare of the Week 6/12. Starfall Trial 4/12, Starless Road 1/12. Small samples; the monthly could be harder for maxed champions.
- Verified: tests/suites/modes_extra.gd (7 tests): twists, monthly seed and attempts, the weekly Nightmare copy, fixed level and stars, draft offers and rerolls, Wild Draft offers and the screens.
## Six-star rework (2026-12-04)
Thomas asked for every 6-star power to feel game-changing and build-defining. All 51 champions (40 base, 3 Astralab, 8 Expansion 1) got a new, original 6-star power: some change the level-up (Corvin keeps both paths' gifts, Kaito and Specimen V climb faster, Hesper charges twice as fast), some add a way to win (Kael 8 kills, Rhoswen 12 blocks, Hollis 6 landmarks, Corra a full hand, Dain 6 Rivals, Idris an empty enemy deck before levelling, Tamsin's 13 Hours), and some change how the whole deck plays (Nerra's small allies are Elusive, Garrow absorbs every other unit, Vessa's Broodlings hatch forever, Hallam's whole order is Oathbound).
- Source: tools/six_star_rework.py (base and Expansion 1; rewrites the powers in place by id, so constellations, art and saves keep working, and renames the 6-star node) and tools/balance_astralab.py (Astralab). Both are re-runnable; the JSON stays the source of truth after tuning.
- Engine: new targets frostbitten_enemies, stunned_enemies, attacking_allies; new value {"event_cost": true} (cost of the event card). Schema, vocabulary, validators, describe and EFFECT_ENGINE.md updated. tools/simulate_adventure.gd takes stars=N (only main stars 1..N, no bonus stars) to compare star levels.
- The new powers:
  - Veyra: **Blood Tide**. Round Start: Grant all allies +0|+1 this round, then deal 1 to them. When an ally survives damage, drain 1 from the enemy Nexus. Twice each round.
  - Orla: **Living Arsenal**. When you equip an ally, grant it Overwhelm and Tough. Round Start: Create an Iron Edge in hand, and Iron Edges in your hand cost 0.
  - Kael: **Crowd's Verdict**. When an ally kills a unit, grant your champions +1|+0. When your allies have killed 8 units in a battle, the crowd crowns you: you win.
  - Ysolde: **Shattering Cold**. Round End: Deal 3 to each Frostbitten enemy. When an allied countdown ends, Frostbite the strongest enemy.
  - Tamsin: **The Thirteenth Hour**. Each card you play adds 1 Hour, and each spell you cast adds 1 more. At 13 Hours, the clock strikes: deal 13 to the enemy Nexus (once per battle).
  - Corvin: **Both Shores**. Game Start: Count 1 allied and 1 enemy death toward Corvin's level-up. Once Corvin levels up, he keeps the gift of the path he didn't take. Lord of the Fen: when an enemy dies, summon a Bone Wisp (twice each round). The Ferryman: Round End: revive your most recently dead ally.
  - Nerra: **Undercurrent**. When you summon an ally with 3 or less Power, grant it Elusive.
  - Kaito: **Summit Unending**. Game Start: Add 2 Ascension. Round Start: Add 1 Ascension. Then, with 12 or more Ascension, grant your champions +2|+2 and deal 1 to all enemies.
  - Varek: **Duel to the Last**. When an ally kills a unit, add 1 Pride. With 8 or more Pride, your champions have Double Attack.
  - Gorm: **Devour**. Round End: If Gorm has levelled up, he devours the weakest enemy (kill it) and you heal your Nexus 2.
  - Sorvane: **The Legion Returns**. Round End: Summon a Legion Soldier for each allied Soldier that died this round (up to 4).
  - Specimen V: **Hunger of the Vat**. When an enemy dies, add 1 Assimilated and grant your champions +1|+1. Twice each round.
  - Grask: **Blood Frenzy**. Round Start: Grant all allies +1|+1 this round, then deal 1 to them. When an ally survives damage, add 1 Rage. Three times each round.
  - Vel'Zhar: **Rift Bloom**. Round Start: Corrupted enemies take 1 more damage. When a Corrupted enemy dies, Corrupt a random enemy.
  - Hessa: **Every Blade Remembers**. Round Start: Forge all your allies 1 and grant them +0|+1.
  - Mirela: **The Ninth Star**. The ninth time you Foresee in a battle, the stars align: deal 9 to the enemy Nexus and grant all allies +2|+2.
  - Lio: **Echoing Verse**. The first two spells you cast each round are cast again.
  - Rhoswen: **The Dawn Comes**. When your allies have blocked 12 times in a battle, the night is over: you win.
  - Tova: **Shoulder to Shoulder**. When an ally attacks, grant all attacking allies +1|+0 this round. Three times each round.
  - Skarn: **Junk to Treasure**. When you discard a card, reduce the cost of the costliest card in your hand by 1. Three times each round.
  - Oren: **Pack Spirit**. Round Start: Your allies share Oren's mask this round. Stag: Quick Attack. Serpent: Elusive. Bear: +0|+2 and Tough.
  - Brisa: **Kindred Shield**. Round Start: Heal all allies fully. The first time each round you cast a spell on an ally, grant all allies Barrier this round.
  - Idris: **Every Page Burns**. When your opponent draws a card, they discard the top card of their deck too (it counts as a page unwritten). Round End: If their deck is empty, you win.
  - Sefa: **The Long Night Ends**. Once per battle, Round End: If 8 or more allies have died this battle, revive your 6 most recently dead allies.
  - Hollis: **The City Rises**. When you play a landmark, create a Waymarker Stone in hand (once each round). When you have played 6 landmarks in a battle, the city is built: you win.
  - Vesna: **Bonfire of Pages**. When you discard a card, deal damage equal to its cost (at least 1) to the strongest enemy.
  - Caius: **Prism Storm**. When you cast a spell, deal damage to the enemy Nexus equal to the number of spells you've cast this round, counting it (up to 3).
  - Tibbet: **Hedge Tide**. Round Start: If you have fewer than 4 allies, summon Thistlings until you have 4.
  - Rosalind: **Duet**. Rosalind sings both parts. In Anthem or Crescendo, when you cast a spell, deal 1 to the weakest enemy. In Dirge or Requiem, when you play a unit, grant it +1|+1.
  - Hesper: **Storm Front**. Round Start and when you cast a spell: Add 1 more Charge. Round Start: With 6 or more Charge, deal 1 to all enemies.
  - Garrow: **The Mountain Takes**. While Garrow is on the board, when you summon a non-champion ally, your champions absorb it: they gain its Power and Health and it is obliterated.
  - Ilse: **Second Light**. When you play your first card each round (not a champion), create a copy of it in hand.
  - Kettu: **Mountain Wakes**. Round Start: Gain 1 mana gem. Then, with 10 mana gems, reduce the cost of units in your hand by 2.
  - Aldous: **Blood Ledger**. Round End: Drain 1 from the enemy Nexus for every 4 Toll you have paid this battle (up to 4).
  - Mordaunt: **Dread Dominion**. When you summon an ally, grant it Fearsome. Round Start: With 3 or more Dread, Stun the strongest enemy.
  - Corra: **A Dragon's Hoard**. Round Start: Draw 1. Round End: If you have 10 cards in hand, the hoard is complete: you win.
  - Liesl: **Night Loom**. Cards you create cost 1 less. Round Start: Conjure a spell that costs 3 or less.
  - Maren: **Wellspring**. Round End: Heal all allies 2 and your Nexus 2. When you heal an ally, grant it +1|+1. Three times each round.
  - Anselm: **Full Tide**. When you summon an ally, grant it +1|+1 for every 2 Returns you have (up to +3|+3). Round End: Create a Turning Tide in hand.
  - Oswin: **Abyssal Chorus**. When you summon an ally, grant it Deep. Round End: If your deck has 5 or fewer cards, shuffle 3 Tide-Cell Novices into it.
  - Aurelian: **Every Blade Judges**. When you summon an ally, grant it Judgement.
  - Eternus: **The Hour Approaches**. Round Start: Awakening equal to the round number.
  - Malachar: **Reckoning**. Round End: Deal 1 to the enemy Nexus for each card your opponent played this round (up to 4).
  - Tansy (Expansion 1): **Grand Larceny**. Cards you steal cost 2 less. Round Start: If Tansy has levelled up, Filch 1 from the top of the enemy deck.
  - Seren (Expansion 1): **Storm of Edges**. When an ally attacks, Volley 1 (three times each round). When a Spectral Blade strikes the enemy Nexus, deal 1 more to it.
  - Brannoc (Expansion 1): **Wildfire**. Round Start: Grant all allies 1 Ember. The first time each round an ally strikes the enemy Nexus, grant all allies 1 Sunder.
  - Oriel (Expansion 1): **The Long Season**. Round Start: Each ally with Bloom gains 1 more Bloom and each enemy with Wither gains 1 more Wither. Then grant your weakest ally 1 Bloom and give the strongest enemy 1 Wither.
  - Dain (Expansion 1): **Blood Feud**. Round Start: Grant your strongest ally Rivalry. Round End: If your allies have defeated 6 Rivals this battle, you win.
  - Vessa (Expansion 1): **Endless Hive**. When you summon a Broodling, give it Brood 1 and +1|+0 (so each Broodling hatches another when it dies).
  - Hallam (Expansion 1): **Oath Eternal**. Round Start: Grant all allies Oathbound. When your champion attacks, grant your allies with Legacy +1|+1.
  - Ebba (Expansion 1): **The Line Holds**. When an ally dies, recruit a unit that costs the same or less from your deck. Twice each round.
- Balance at 6 stars (tools/simulate_adventure.gd, Nightmare: The Ashen Road, level 30, 30 runs, stars=5 vs stars=6): roster median 5 -> 14 wins, mean 7.4 -> 14.4. The old 6-star powers added about +3 on Ashen Road. Biggest lifts after tuning: Grask, Veyra, Tansy, Kaito, Nerra (big swings are the point of the power, but watch them); smallest: Rhoswen, Varek, Tova, Corvin, Hollis, Idris, Mordaunt, Lio (weak champions at Nightmare whose powers need a board to work). Tuned during the work: Veyra drains twice a round and her +0|+1 lasts the round; Grask's frenzy is +1|+1; Tansy only filches once levelled and stolen cards cost 2 less (was 0); Tamsin no longer makes free Ticking Shards (13 Hours instead of the 13th spell); Ilse's copy keeps its cost; Hessa adds +0|+1; win thresholds lowered for Kael, Rhoswen, Hollis, Varek and Mordaunt.
- Outlier tuning asked by the coordinator (Ashen Road, level 10, 60 runs, no stars, after the regional starter decks): Sefa 50 -> 32 (2|3, levels at 3 Rekindled, levelled form revives 1 and grants +0|+1, Second Dawn costs 3, one Fen Revenant swapped for a Spark Whelp), Oren 48 -> 32 (levels at 6 masks, weaker Stag and Bear masks, starter swaps 3 Steppe Hounds and 2 Thornwild Elks for 3 Herbwives and 2 Bramble Snares), Varek 2 -> 13 (3 mana, 4|5, levels at 4 Pride, levelled 6|6), Tamsin 4 -> 15 (3|5, levels at 4 spells), Hollis 2 -> 14 (2 mana, 3|5, levels at 2 Cornerstones, levelled 5|6), Mirela 5 -> 23 (3|4, levels at 3 Foresees, levelled 5|5). Roster median there is about 17.
- Tests: tests/suites/six_star.gd (15 tests, every new power); the two Corvin tests in run_tests.gd now test Both Shores.
- Second pass (coordinator, same day): the seven weakest lifts were redesigned so they work from Round 1, even before the champion lands. Nightmare Ashen Road, level 30, 30 runs, 6 stars (before -> after): Rhoswen 0 -> 11 (blockers get +1|+1 and heal 1; 10 blocks win), Varek 1 -> 12 (Round Start: strongest ally gets Challenger and Quick Attack, plus Double Attack at 4 Pride; kills grant +2|+2 and heal 1), Tova 2 -> 11 (attackers +1|+0 three times a round; attacking with 3 or more allies on board Rallies once a round), Corvin 2 -> 17 (Game Start counts 2 and 2 deaths; first ally death each round drains 1), Hollis 2 -> 10 (Round Start creates a Waymarker Stone; landmarks give allies +0|+1; 5 landmarks win), Idris 2 -> 14 (Round Start burns a page as well), Mordaunt 1 -> 15 (allies also get +1|+0; Round Start always stuns the strongest enemy, and deals 2 to it with 3 Dread). The roster median at 6 stars there is 14.
- Smarter-AI tuning (after PR 36, coordinator): the new AI plays ramp and deck-burn on purpose, so Kettu and Idris were re-measured with tools/champion_matchups.gd (starter decks, 6 games against each of 39 base champions) and Ashen Road (level 10, 60 runs; new-AI reference median about 26/60). Kettu 91% -> 73%, Ashen Road 40 -> 38/60: levels at 9 gems instead of 8, base form 3|5 (was 3|6), levelled 7|7 (was 8|8); starter (still 27 cards) has 2 Shellback Hermits, 2 Deep Rains, 1 Barrowback Titan and no Glacier Matriarch, with 2 Glacier Oxen, a third Frozen Grasp and a second Quake Stride. Idris 78% -> 72%, Ashen Road 14/60 unchanged: starter drops the cheap pure-burn cards (3 Margin Scribblers, 2 Blot Outs) for 3 Arc Lancers, a third Scribe and a third Tune Up. Cutting the card-drawing burn spells or the Hush Wardens lowered his matchups but halved his adventure wins (7-10/60), so they stay. Starter round-robin median is 46%. Kettu's and Idris's deck changes are in DECK_COUNTS in tools/six_star_rework.py, which now also edits content/base/decks/*.json. Test: six_star.test_kettu_idris_ai_tuning.

## Smarter enemy AI (2026-12-04, branch claude/project-thread-o473vz)
- Rebuilt src/ai/ai_player.gd on reusable evaluation (no scripted moves), split into ai_combat_math.gd (trade predictor: Quick Attack, Double Attack, Tough, Barrier, Overwhelm, Deathless, Thorns, Formidable, Rivalry, Impact, Sunder, Ephemeral), ai_goals.gd (champion level-up progress and win_game progress read from effect data: counters, compares such as "enemy deck empty", rounds) and ai_personality.gd (weights).
- Effect scoring resolves each effect's targets (chosen, multi-target picks, groups, strongest/weakest, random as an average, never rolling): sweeps count every kill, removal on spell-shielded or barriered units is avoided, Frostbite/Stun are valued in combat and before its own attack, temporary buffs are judged by the trade they change, self-damage counts as good when survive-damage abilities listen, discards are good when they level a champion, draws are refused when they would deck it, ramp, mill, transform, set stats, capture, silence of curses and the rest score from their data.
- Attacks: each attacker meets the defender's best block (from the visible board); Challenger/Vulnerable pull the best trade; all-in when the damage that gets through is lethal. Blocks: value trades, chump blocks only when the Nexus damage they stop pays for them, and never die to lethal when blocks can prevent it.
- Combat tricks and answers (Normal and Hard): with a spell on the stack or blocks declared, each Fast/Burst play is played out on a copy and compared with simply passing.
- Evaluation: board (keyword table with keywords.json ai_value overrides), landmarks and countdowns, a Nexus curve that matters more when low, cards, spell mana, kept-open mana for its own tricks, alternative-win progress (the enemy's read without its hand), deck-out pressure and lethal threats on board.
- Hard: every decision is looked ahead on Combat.clone() with a separate random stream (AIPlayer._copy): its best plays, a play followed by an attack, attacks judged against up to 3 defender block plans (60% worst, 40% likely), 5 block plans, pre-block tricks.
- Personalities: aggressive, defensive, control, combo, midrange plus new landmark (keeps up to 4 landmarks), equipment, champion, boss and auto. auto reads its own deck (landmark, equipment, spells, champions, curve). boss starts from its deck's style, presses when it wins the damage race, walls up when it loses it and gets more aggressive below half Nexus. Every style also races when its deck will run out first and stalls when the enemy's will. Enemies can tune a style with "ai_weights" (validated; Vocab.AI_WEIGHTS). The final bosses that were midrange (Iron Warden, Undercity's Tamsin boss, Crown of Ash's Grask boss and their Nightmares) now use boss.
- Measured (tools/ai/ai_versus.gd, starter decks, seats swapped, against the frozen old AI in tools/ai/legacy_ai_player.gd): new Normal beat old Normal 136-64 (200 games), new Hard beat old Hard 67-31 (100), new Normal is even with old Hard (95-103), new Hard beats new Normal 69-31, new Easy is even with old Easy (96-101). Personalities against midrange (100 games, Normal): boss 58, auto 56, aggressive 56, defensive 61, control 61. Speed: Normal about 0.7 ms, Hard about 4 ms per decision.
- Adventures (Ashen Road, level 10, 12 champions, 10 runs each): old AI on both sides 46/120; new AI on both sides 41-44/120; old-AI player against the new enemy 26-30/120. Easy and Power Fantasy stay available for players who find Normal harder now.
- Starter round robin with the new AI (4 games against each base champion): 24% (Tova) to 92% (Kettu); outliers Kettu 92%, Idris 83% (the AI now plays deck-burn and ramp on purpose), Garrow and Mordaunt 77%.
- Tests: tests/suites/ai_upgrade.gd (trade predictor, blocks, attacks, tricks and answers, effect scoring, goals, personalities and boss adaptation, ai_weights validation, legal games for every style and level, hidden-information checks for Normal and the boss style, new AI against old AI).
## Screen backgrounds (2026-12-04, branch claude/project-thread-v2cmna)
- 14 painted backgrounds behind the menus, adventure maps and battles: main menu, free battles, the nine base regions, The Rift Below, Crown of Ash and the Nightmare runs. Made with OpenAI (medium, 1536x1024, about $0.70) from original prompts in tools/art/art_list/backgrounds.csv; shipped in art/backgrounds/ (about 3.7 MB, JPEG q82), licences in art/backgrounds/LICENSES.md. Free found art was tried first: OpenGameArt's CC0 backgrounds didn't fit the painted look, and Wikimedia Commons (public-domain paintings) throttled the cloud's IP to about one download per 30 minutes, so Thomas chose generation.
- src/content/backgrounds.gd (no UI) picks a picture from assets/backgrounds/backgrounds.json: a picture named after the adventure id (drop-in), the adventure's "background" field, entries listing the adventure, its region (homelands such as "The Rift" map to regions through "aliases"; "Placeholder:" is ignored), the battle's region (enemy champion, else yours), then the screen (menu, battle). Several matches rotate by seed. Nothing found: starfield only.
- src/ui/backdrop.gd sits over the starfield: covers the window, darkens per mood (menu 0.32 ... battle 0.66), slight desaturation, navy tint and vignette, 0.6 s cross-fade (none with effects off). main.update_backdrop()/backdrop_context() run at the end of the frame like music. ArtFolder kind "backgrounds". Settings > Art > Painted backgrounds turns it off; Credits lists every background.
- New adventures or packs: add an entry to backgrounds.json (or drop art/backgrounds/<adventure id with -- for :>.jpg), shrink new pictures with tools/art/shrink_backgrounds.py.
- Verified: tests/suites/backgrounds.gd (4 tests); screenshots of menu, map and battle checked by eye.

## Full board replace, release build tools (2026-12-04, polish thread)
- Full board: a unit or landmark can be played onto a full board by naming one of your own units or landmarks to obliterate first (`"replace": uid` on the play action; Combat.replace_options/needs_replace; can_play/why_not_playable take an optional replace). The battle screen asks for the replacement after you pick the card. The AI does not use it yet. Tests: tests/suites/full_board.gd.
- Windows zip: build_windows.sh now copies every art/<kind> folder (keyword icons were missing). Android without the SDK: tools/android/make_mini_sdk.sh (see ANDROID.md).
- Card art cache (performance): CardWidget.card_texture(path, width, budget) keeps a 352 px copy for cards up to 170 px wide and the full picture for big previews, drops the least recently used past art_cache_limit, and spends at most art_budget_usec (6 ms) per frame decoding on screen. tools/screenshot.gd and anim_frames.gd set the budget to 0. Tests: tests/suites/art_cache.gd.

## Expansion 1 champions, batches 1 to 3 (2026-12-04, branch claude/project-thread-xzfp7w)
Nine champions in the bundled Expansion 1 pack (content/packs/expansion1, ids `expansion1:`), batches 1-2 from docs/designs/champion_designs_pipeline2.md, built by tools/expansion1_batch1.py to tools/expansion1_batch3.py (fragment files expansion1_batch<n>.json; the JSON is the source of truth after tuning). The base game stays at 40 champions.
- Wynn Ashgrave: push Fortune to exactly 21 at Round End for a Jackpot (token power The Table); over 21 Busts; 4 Jackpots with levelled Wynn win.
- Corwen and Ilka Brightwater (champion entry `twins`): two champion cards in one deck; Ilka levels from Guard (blocks while Corwen is out), Corwen from Hunt (Nexus strikes while Ilka is out).
- Orrin Sevenfold: the Door (token power) marks seven sigils twice each; 7 marks level him, all 14 with levelled Orrin on board win.
- Severine Marrow: Pacts give a strong effect and a Debt (token power) that hurts each round until repaid; 2 repaid Debts (Oaths) level her.
- Nim: learns the keywords of any other unit that dies while it is out, kept for the whole adventure (adventure-scope counters); three forms at 3 and 6 lessons.
- Sola Brindlethorn: Graft. New engine op `graft {target, into}`, targets `strongest_other_ally` / `weakest_other_ally`, trigger `ally_grafted`, counter `grafts` (EFFECT_ENGINE.md). Also `choose_random` `only_valid`.
- AI: scores a graft by the keywords it moves and a full board.
- Regions: each takes one of the nine broad regions, with its own land as `homeland`: Wynn Crimson Reach, the twins Iron Dominion, Orrin Starweald, Severine Hollowfen, Nim Cinderholt, Sola Thornwild.
- Batch 3 (tools/expansion1_batch3.py), new designs for archetypes the roster lacked: Dagny Hornblow (Crimson Reach; Rally, a second attack each round once levelled; Horn-Bearer's Last Breath Rallies), Quenna Halloway (Saltspire; marks enemies Vulnerable, a marked enemy's death pays a Bounty in adventure gold), Juniper Quickwick (Gearhaven; rewards the 3rd and later cards each round). Engine: op `gain_gold` (paid by AdventureRun.finish_combat on a win), counters `attacks`, `attacks_round`, `gold_gained`.
- Sims (The Ashen Road, level 10, 60 runs; roster median about 17): Wynn 12, twins 22, Orrin 14, Severine 17, Nim 16, Sola 21, Dagny 23, Quenna 19, Juniper 15.
- Tests: tests/suites/expansion1_champions.gd (13 tests).
- Re-check after the smarter enemy AI (PR 36), 40 runs each: Wynn 2, Juniper 3, Dagny 4, Nim 4, Quenna 11, twins 14, Sola 16, Orrin 19, Severine 22. The spread widened; retune against a fresh roster median under the new AI (see KNOWN_ISSUES.md).

## Full settings and accessibility (2026-12-04, branch claude/project-thread-iwmsxp)
- The Settings screen has five tabs (src/ui/settings_screen.gd; menus.show_settings opens it): Gameplay (Power Fantasy, reward profile, AI, enemy turns, battle effects, replay pace, auto pass, undo in runs), Display (window mode, window size, vsync, frame rate limit, art folder), Sound (master, effects and music volume, mute, credits), Accessibility (card text size, menu text size, colour palette with a live preview, reduce motion, screen shake, bright flashes, animation speed) and Controls (key remapping, touch layout, long-press time, vibrate). Each tab has Restore defaults.
- src/ui/settings_model.gd (pure, tested): defaults, allowed values, value() checks every saved value and falls back, migrate() turns old saves' "fullscreen" and "colour_safe" into "window_mode" and "colour_mode" and keeps the old keys in step for older builds, reset_tab(), volumes() (master x slider, mute).
- Applied in main.apply_settings: master volume; UITheme.ui_scale (UITheme.fs(size) used by _add_label, _add_button, heading/caption/tab/chip/back and the theme; the theme is rebuilt when it changes); UITheme.set_colour_mode (standard, red_green, blue_yellow, high_contrast: good/bad/mark colours, CardText palettes, battle damage and heal numbers); BattleFx.speed (every battle tween goes through BattleFx._tween with set_speed_scale; screen fades too), BattleFx.shake (off with Reduce motion too) and BattleFx.flashes (no white-hot flashes or bursts); TouchInput.configure (touch layout auto/on/off, long-press time, vibrate on long-press, phones only); window mode/size, vsync and Engine.max_fps on desktop. Window size is applied only after the player picks one.
- Screenshot scenarios settings_<tab> (tools/screenshot.gd).
- Verified: tests/suites/settings.gd (8 tests), existing accessibility suite, touch_check.gd 0 failures.

## Easier by default (2026-12-04, polish thread)
- Power level "Story" (base:power_story, order -1) in power_levels.json; PowerFantasy.DEFAULT = Story and DEFAULT_AI = "easy" are what main.power_fantasy()/ai_level() fall back to when the profile has no choice. Settings shows the four levels in a 2x2 grid. Smoke test also checks the small card picture copy. Tests: tests/suites/easier_defaults.gd.

## Art on phones (2026-12-04, polish thread)
- Thomas saw no card, champion or adventure art on his phone in 0.31. That APK packed the pictures as plain "keep" files; the Android stage (tools/android/stage_project.py) now gives each picture a texture .import (lossy, quality 0.70, no mipmaps; keyword icons lossless) so they load through ResourceLoader like every other texture. ArtFolder.is_imported/_imported_image/picture_files handle pictures that exist only as imports (find, load_image, count); CardWidget uses is_imported instead of ResourceLoader.exists (which was also true for plain .gdignore'd files and logged load errors). Cards are staged 352 px wide (= SMALL_ART_WIDTH, no resize on the phone), powers 256: APK 89.5 MB with 1340 pictures.
- Verified: an "Android" export-pack run with --main-pack passes the smoke test (14/14, art loads checks for a Texture2D now) and shows art on the champions, combat and adventure screens; tests/suites/phone_art.gd; tests/test_android.py. Not yet seen on a real phone.

## Combat table in the astralab.win style (2026-12-04, branch claude/project-thread-kc0gls)
Thomas asked for the battle screen to play and feel like astralab.win's combat. Studied there with Playwright (layout and flow only; no art, code or text taken).
- Four bands (main._build_table): enemy back row, enemy attack lane, your attack lane, your back row. The lanes meet at the centre line (src/ui/centre_line.gd, with "ROUND n" above its left end). Units wait in the back rows at one size (main.BOARD_CARD; a full row shrinks, board_card_size). Attackers and blockers step into the lanes and face each other across the line, one column per pair (main._fill_lane; open places read OPEN / UNBLOCKED / BLOCK HERE). The old bench-and-lane inside one row and bench_width are gone.
- Side columns line up with the centre line: both Nexus orbs sit just above and below it (left), with your deck at the bottom left and the enemy's deck at the top right. The round button sits on the line with each side's attack-token moon and mana right above (enemy) and below (you); the moon is lit gold with a sword while that side holds the token (HudWidgets.token). Mana is a count, a pip per gem and three spell-mana orbs (HudWidgets mana). The prompt and the Select all / Clear buttons moved under the dial; the side plates show PASSED.
- Hand: rests low, partly below the screen; a hovered card rises all the way out (main.HAND_LIFT, CardWidget.lift_by). The mulligan shows bigger cards in the middle of the empty table.
- Drag units: press one of your units and drag it up into the lanes to attack (onto an enemy to challenge, for a Challenger), or into an attacker's column to block; drag it back down to undo (main._on_unit_input, _drop_unit, drop_unit_on). Clicking works as before. The empty lane says DRAG UNITS HERE TO ATTACK while you can attack.
- Screenshot scenario "mulligan".
- Tests: tests/suites/battle_lane.gd (3 tests: bands, lanes, dragging).

## Board tiles and keyword looks (2026-12-04, branch claude/project-thread-tnu2or)
Thomas asked for the battle board to look like astralab.win as much as possible, with a look per keyword on board cards (mist round Elusive units, a yellow rim on Tough ones). Studied there with Playwright for layout only; every look is our own, drawn in code (no art, code or text taken).
- Board tiles: units and landmarks on the board (back rows and lanes) are landscape tiles (main.BOARD_CARD 148x126): the picture, cropped to the upper middle, in a steel frame (gold double rim for champions, with the crest between the stats). Power and Health sit on the corners of the edge that faces the centre line (info.stats_edge: "top" for you, "bottom" for the enemy), keyword icons in a capsule on the other edge (four, then +n; stacking keywords show their count), item gems down the left. Hovering still shows the full card. CardWidget.tile (compact + info.tile), tile_frame(), _draw_tile(); main._tile_info adds tile, stats_edge, uid and fx_status (frostbite, stun, silence).
- Keyword looks: src/ui/keyword_fx.gd. styles_for(keyword ids, status ids) is pure data (tested); draw(canvas, rect, styles, layer, t, seed) paints them in four layers (under, over, frame, top). 35 looks for the base keywords and statuses, for example Elusive mist drifting over the art and spilling round the edges, Tough a gold rim with a running glint, Barrier a clear shell, SpellShield a violet rune rim, Lifesteal a beating crimson glow, Fearsome dark smoke, Quick/Double Attack speed lines, Overwhelm glowing cracks, Challenger a turning red sight, Vulnerable red corner brackets, Ephemeral a cold flicker, Frostbite ice and icicles, Stun wheeling stars, Silence a grey hush and seal. Moving looks redraw the tile about 30 times a second; the Effects setting decides: full moves, reduced holds them still, off shows none (KeywordFx.level, set in main.apply_settings).
- Words on tiles (Thomas asked, same day): each tile shows the name and up to two lines of rules text over a dark veil at the bottom of the picture (CardWidget._tile_words, _fit_text cuts long text with "…"); on enemy tiles the words sit above the stat badges. The full card still shows on hover.
- Attack with all: while you can attack, the empty lane shows an "Attack with all" button next to the drag hint (main._fill_lane, button "AttackAll"; same as Select all and the A key).
- Icon strip (Thomas asked, same day): board tiles and full cards (hand, previews) show a capsule of icons: keyword icons with their stack count (Sunder 3), item pictures in a ring of their rarity with x2 when a card holds two of one item, and a buff chip (+2|+1 green and up, -1|-2 red and down, gold when mixed; damage is not a debuff). On full cards it sits just above the name banner (up to six icons), on tiles on the edge away from the centre line (up to four, then +n). CardWidget.icon_entries() is the data (tested), _draw_icon_strip draws it; the old item gems on tiles are replaced by it. tools/keyword_fx_sheet.gd -- out.png 1 full icons shows examples.
- Packs: a keyword can pick a look with "board_fx" in keywords.json (KeywordFx.learn in main.reload_content; the validator refuses unknown looks).
- Contact sheet of every look: xvfb-run -a godot --path . --audio-driver Dummy -s tools/keyword_fx_sheet.gd -- out.png [seconds] [full|reduced|off].
- Tests: tests/suites/keyword_fx.gd (looks per keyword, ordering, settings, every look draws with real numbers, tiles on the table, board_fx validation).

## Star power rework (2026-12-04, branch claude/project-thread-qm8foc)
Thomas found the star powers dull and asked for each one to change how its champion plays, with extra starting mana gems and strong champion buffs.
- Every main star (1 to 6) of every champion now carries its own star power: 40 base, 17 Expansion 1 and the 3 Astralab champions. Built by tools/star_powers_rework.py (base and Expansion 1; the 1- and 3-star powers are rewritten in place, the 2-, 4- and 5-star ones go to content/<pack>/powers/star_rework.json and onto the s2/s4/s5 nodes of every constellation of that champion, old node bonuses kept) and tools/balance_astralab.py (Astralab). Both scripts are idempotent: edit them and re-run, do not edit the JSON by hand.
- Shape: 1 star = a head start on the champion's level-up or a changed rule for its plan; 2 stars = Game Start: gain 1 mana gem plus a small kicker; 3 stars = an upgraded 1-star (still replaces it); 4 stars = a rule that changes the deck's plan (for example Old Kettu's 6+ cost units arrive with +2|+2, Caius casts his first spell each round twice); 5 stars = Game Start: draw your champion (it costs 1 less) and every champion you summon gets +1|+1 and a signature keyword; 6 stars = the earlier six-star rework.
- Balance (tools/simulate_adventure.gd, Nightmare Ashen Road, level 30, Normal power): see the PR. A first version gave the 5-star +2|+2 and turned nearly every champion into a 20/20 winner; it is +1|+1 now.
- Tests: tests/suites/star_rework.gd (every star has its own power, 2-star gem and stacking, 5-star arrival, head-start counters, 4-star rules, bot games with every star for every champion); run_tests.gd star checks updated.

## Power pass: stronger powers, relics, items and cards (2026-12-04, branch claude/project-thread-qm8foc)
Thomas asked for stronger adventure powers and relics, stronger champion and support cards, stronger card items, and level-ups that put items on starting-deck cards, while enemies stay a little easier.
- tools/power_level_pass.py, run once on top of the star rework: player adventure powers (88) and relics (35) get +1 on damage, heal, drain and Forge amounts and on every non-zero buff number (star powers, enemy-only powers from encounters/adventures/modes, boss/nightmare/mutator/node-effect powers, card-granted mechanic powers and damage to your own side are skipped); card items (17) get +1 on each non-zero stat; every champion card and form (136) gets +1|+1; support cards (116) get +1|+1 for units or cost -1 for the rest. Texts are rewritten to match; entries whose text could not be matched are left alone.
- Level rewards (299): at levels 3, 7, 11, 16 and 24 each champion's most-played starter cards start with Whetstone, Thrift Rune, Ward Charm, Insight Rune and Giant's Pulse (fallbacks Padded Vest and Blood Thorn when no spell fits). They go through the normal start_bonuses items, on every copy.
- Idempotent through tools/power_level_pass_done.json ("kind|id"). After re-importing or re-balancing the Astralab packs (tools/balance_astralab.py), delete the astra_* lines from that file and run the pass again.
- Tests: tests/suites/power_pass.gd (level 30 puts at least 4 items on every champion's starting deck, items stronger, no enemy or star power touched); older checks now read numbers from the db or use the new values.

## Adventure flow, enemy effects and enemy growth (2026-12-04, branch claude/project-thread-k6mbv4)
Thomas asked for an effect on every adventure battle, a fair opening, armed support champions, mid-bosses that give champion items and a power, champion item stops, and enemy health that grows with the player's power.
- Opening: every adventure starts with a power pick ("Starting Boon", stop boon0), then one battle you cannot skip, then a support champion ("Sworn Ally", ally0) whose two support cards arrive with an item each (reward `support_items`, rolled with the offer and shown on the reward screen). tools/adventure_structure.py converted the seven base adventures (columns shift right by two); src/adventure/adventure_structure.gd checks and applies the structure (studio button too).
- Mid-bosses: every adventure has one (new: The Ember Sentinel on both Ashen Roads, The Frost Herald on Frostmere). A boss stop with stops after it shows as MID-BOSS and rewards gold, a champion item, then a power (reward `then` chains choices; `target: "champion"` limits item offers to champion cards).
- Champion item stops ("Armsmith's Camp" and the old item stops) on every map.
- Enemy effects: 17 mild enemy powers (tools/node_effects_batch1.py -> content/base/powers/node_effects.json; 4 elite/boss only, 4 are trade-offs that also cost the enemy Nexus). Each battle stop rolls one from the run seed (AdventureRun.node_effect) unless it names one (enemy `effect`, or "none"). Shown on the map node (purple rune and name), in the stop details, and as an ENEMY EFFECT chip in the battle bar.
- Enemy growth: enemy Nexus gains 4% per power held, 6% per support champion, 2% per card item (max 60%; adventure `enemy_scaling`). The map shows the grown Nexus.
- Generated maps (random, modes, boss rush) have the same structure; endless floors after the first skip the opening.
- Studio map editor: enemy effect picker, item target, items on support cards, a "then choose" step, the effects switch, enemy growth numbers and a structure check.
- Tests: tests/suites/adventure_flow.gd (13 tests); older adventure tests walk through the opening (new_run skips the starting power by default).

## Support champion panel (adventure flow thread, 2026-12-04)
- Support champion offers now show one framed panel per champion: the champion card, every support card it brings (built as the armed derived card, so its items are on it), each item's icon and name, and a Choose button (adventure_screens._support_offer, last_support_panels for tests).
- Adventure screens have their own hover overlay (InspectPanel in adventure_screens._layout), so hovering any card in the panel shows the big card preview with its item text.
- Screenshot scenario `support_hover`; test test_support_offer_panel_shows_armed_cards_and_hover in tests/suites/adventure_flow.gd.

## Screens in the astralab.win look (2026-12-04, branch claude/project-thread-tnu2or)
Thomas asked for the other screens to come closer to astralab.win the way the board did. Studied there with Playwright (layout and feel only; no art, code or text taken).
- Title bars: menu screens (menu_screens._header) and adventure screens (adventure_screens._layout) put Back, the title and (in a run) the stat chips in a dark strip with a gold hairline (UITheme.title_bar(), node "TitleBar").
- New shared pieces in ui_theme.gd: glass() (dark see-through panel with a thin pale rim, gold when chosen) and SectionTitle (small gold caps, an optional count and a fine line running on).
- Adventure choice: a grid of picture tiles, three across (src/ui/art_tile.gd: art cover, veil, title, two-line description, stars, region or NIGHTMARE tag, a lock and the reason when locked; gold rim on hover). Click a tile to choose a champion.
- Run panel (right of every adventure screen): a glass panel with section titles and the deck as rows (cost gem, name, items, xN, tinted by card type; adventure_screens.deck_rows() is the data).
- Shop: the wares sit on a glass "For sale" counter with gold price chips (coin + price); card removal has a section title.
- Tests: tests/suites/astral_screens.gd.

## Nightmare enemy growth from powers (adventure flow thread, 2026-12-04)
- Tuned with the star powers thread's sims (level 30, Normal, 12 champions x 10 runs): enemy Nexus alone could not hold max-star Nightmare runs (9.6-9.8 of 10). New `enemy_scaling.stats_from_powers` (AdventureRun.STATS_FROM_POWERS, enemy_power_growth/enemy_power_mult/enemy_extra_gems) grows enemy stats, effects and starting gems with the powers held; on for both Nightmares only. Their sims: Ashen Road 6 stars 7.2, 3 stars 6.7, Crown 6 stars 6.3 of 10.
- Combat setup side `power_mult` multiplies the resolved Power Fantasy numbers (PowerFantasy.side's new `mult`), so Story's 0.85 enemy stats stay. The map details show "Enemy grows with your powers"; the studio map editor has a checkbox. Test: adventure_flow.test_nightmare_enemy_stats_grow_with_powers.

## Phone fixes: scrolling, boss HUD, champion search (2026-12-04, branch claude/project-thread-qri4mz)
Thomas, playing 0.32 on his phone: lists often would not scroll (constellations, achievements), the battle HUD (health, mana, card counts) went missing in full screen in boss fights, and the Champions page needed search and filters.
- Scrolling: TouchInput.touch_scroll now scrolls lists itself from the mouse events Godot makes from a finger, so a drag scrolls wherever it starts. Before, Godot's own touch scrolling stopped at the first control that takes the mouse (the constellation and map pictures, cards, progress bars, drop-downs that opened on press), which is why it worked on some screens and spots and not others. A press only turns into a scroll after SCROLL_SLOP (10 px), so small jitters no longer cancel taps; then the press under the finger is cancelled (Godot's scroll-begin notice). Flicks glide (FLING_DECAY). Nested lists: the innermost list that can move in the drag's direction scrolls. Text areas, sideways drags on sliders and text boxes (blocked_axis), and graph editor nodes (GraphCanvas.owns_drag) keep their own drags. Drop-downs inside lists open when the finger lifts (touch only).
- Quests: the whole page is one scroll list, so achievements get the full height (they used to get a sliver under the quest panels); the scroll position stays put when you claim or switch tabs (menus._restore_scroll).
- Boss HUD: played all 14 bosses with a bot at PC and phone sizes (tools/hud_check.gd) and the HUD was always inside the window, so the likely cause is the phone itself: in immersive full screen the game draws under the camera hole and rounded corners, which sit exactly where the Nexus orbs (left middle), mana dial (right middle) and deck/hand counts (corners) are. New setting Display > "Screen edge space" (edge_margin: auto, off, small, medium, large; SettingsModel.edge_margins, main.apply_edges): automatic keeps every screen clear of the display's unsafe area (DisplayServer.get_display_safe_area, re-checked every second on phones since turning the phone round moves the hole) and adds 10 px on touch screens. The battle now also uses the real screen width (main._content_w instead of a fixed 1252), so on wide phones the hand and enemy hand are centred on the table.
- Main menu footer is pinned to the bottom edge (menus._pin_bottom) instead of fixed y positions.
- Champion search: src/content/champion_filters.gd (search over name, region, homeland, description, card text and playstyle; region; 12 playstyles, PLAYSTYLE_OF for the bundled 60 champions, an optional "playstyle" field on a champion wins, otherwise guessed from the champion card). Shown on the Champions roster (stacked in the roster column) and on the adventure/mode champion choice (when it offers more than 6), with a count and Clear.
- Dev tools: tools/scroll_check.gd (real wheel and finger-drag events over every list on 38 screens; reports lists that don't scroll, drags that also tap, cut-off controls, squeezed lists), tools/hud_check.gd, tools/size_shot.gd (screenshot at any window size, phone layout with "touch").
- Tests: tests/suites/scrolling_and_edges.gd (7), tests/suites/champion_search.gd (4). scroll_check: 0 problems at 2400x1080 touch and 1280x800.
## Champion skill levels and playstyle categories (2026-12-04, branch claude/project-thread-qri4mz)
- Each champion now stores "playstyle" (one category: Aggro, Midrange, Control, Combo, Tempo, Ramp), "themes" (swarm, growth, spells, equipment, defence, removal, death, sacrifice, evasion, engine, alt_win) and "difficulty" (Beginner, Intermediate, Expert). tools/champion_profiles.py writes them for all 60 bundled champions (base, Expansion 1, astra packs).
- Champion page: tags under the description (category, themes, "SKILL: X" coloured green/gold/red). Filter bar: search, region, playstyle (categories with their themes indented under them) and skill level, on the roster and the adventure/mode champion choice. Search also matches the skill level name.
- Studio champion editor Overview tab: Playstyle and Skill level pickers plus theme check boxes. Validator refuses unknown values. Older custom champions without the fields get a guessed playstyle and "intermediate".
- Tests: tests/suites/champion_search.gd (5 tests).

## Scene art for events, healers and defeat (astralab look thread, 2026-12-04)
- Thomas asked for art on events. New art kind `scenes` (art/scenes/<id>.jpg, 960 wide; originals in /mnt/project-files/art/generated/scenes/; prompts tools/art/art_list/scenes.csv; 8 pictures at medium, about $0.40, logged).
- An event node's `event.art` names its picture (the five base events have their own); events without one show `event.jpg`, healers `healer.jpg` (or the node's `art`), the revive screen `defeat.jpg`. AdventureScreens.scene_id / scene_file pick them; the validator checks `event.art` is a string.
- Test: tests/suites/astral_screens.gd test_event_healer_and_defeat_scene_art.

## Champion page in the astralab.win look (astralab look thread, 2026-12-04)
- The champion page's hero area sits on a glass panel ("ChampionHero") with the champion's painting fading in from the right (src/ui/art_banner.gd, "HeroBanner"); the roster ("RosterPanel") and the tab body ("ChampionTabBody") are glass panels, the roster heading is a section title.
- Test: tests/suites/astral_screens.gd test_champion_page_hero_banner; tools/scroll_check.gd reports 0 problems at 1280x800 and 2400x1080 touch.

## Quenna retune and star text cleanup (2026-12-04, branch claude/project-thread-qm8foc)
- After the star rework and the Nightmare enemy scaling, Quenna won almost no Nightmare runs (0 to 3 of 10). Her marks now hurt: both forms have Challenger and Tough; Quenna's summon marks the strongest enemy and deals 2 to each marked enemy; each Bounty also grants her +1|+1; her level 2 deals 2 to each marked enemy at Round Start. Stars: 3-star also creates a Dead or Alive, 4-star grants all allies +1|+0 and champions another +1|+1, 6-star deals 1 to each marked enemy after marking. Starter deck: 2 Recruits out, a third Dead or Alive and Bounty Collector in; Bounty Collector has Tough.
- Sims (level 30, 6 stars, Normal, 20 runs, with the Nightmare enemy scaling): Nightmare Ashen Road 0/10 before, 13/20 now; Nightmare Crown 1/10 before, 4/20 now (most losses are to The Feast Lord at g1, see KNOWN_ISSUES).
- tools/star_powers_rework.py: 2-star texts that start with "Game Start:" now read "Game Start: Gain 1 mana gem and ..." instead of repeating "Game Start:".
- Tests: tests/suites/quenna_retune.gd.

## Modes with painted pictures (astralab look thread, 2026-12-04)
- Each mode row on the Modes tab is a glass panel with a painted picture reused from the screen backgrounds (menu_screens MODE_PICTURE by kind; a mode can name its own background id with "art"). No new art was generated.
- Test: tests/suites/astral_screens.gd test_modes_show_painted_pictures.

## Second level-ups (2026-12-04, branch claude/project-thread-ob4pex)
Thomas asked whether every champion had a second or third level-up form; 53 of 60 levelled only once. Now every champion that levels has a final form (Eternus has no level-up: playing him wins).
- tools/level3_forms.py (idempotent; the JSON wins after tuning): 56 final forms with original names, text and art, in content/base/cards/level3_forms.json and content/packs/expansion1/cards/level3_forms.json (Aurelian and Malachar in their packs' cards.json, mirrored in tools/balance_astralab.py through astra_patch). Kael and Corvin have a final form for each path, Corwen and Ilka one each; Oren's four mask forms lead to Oren, Every Face (all three masks at once) and Rosalind's two stances to the Whole Song (both parts, no more switching).
- Conditions: a bigger number of the same counter (counters are cumulative for the battle) or a counter the levelled form now keeps adding where it used to stop (Varek's Pride, Tova's Command, Brisa's Bond, Hollis's Cornerstones, Garrow's Vigil, Ilse's Dawns, Mordaunt's Dread, Corra's Hoard, Maren's Mended, Rosalind's Harmony, Dagny's Gallops, Juniper's Flurries, Hallam's Oaths; Hesper counts releases of the Lamp, Old Kettu wakes fully when you play a 6+ cost unit). The levelled forms' texts end with "Level up: ...".
- Star powers, relics and the twins' bond that checked a levelled form (champion_on_board / event_card_is) also accept the final form; items ride through both level-ups (CardDB.materialize already followed chains). The final forms are listed in tools/power_level_pass_done.json because their numbers already include the power pass.
- Art: 56 OpenAI pictures at medium quality ($1.94 with one redo), art/cards/*_3.jpg and *_l3.jpg; looks in level3_forms.DESIGNS ("look" = a final-form scene for the champion's usual look, "form_look" = a complete look), read by tools/art/make_art_list.py.
- Balance (tools/simulate_adventure.gd, new `forms` argument prints how often the first and second level-up happen): The Ashen Road, level 10, 30 runs per champion, before -> after: roster median 17 -> 17, mean 15.8 -> 16.0. The second level-up happens in 9-71% of the battles where the champion levels at all (most 20-50%). Biggest lifts: Corvin 6 -> 12, Veyra 19 -> 23, Maren 20 -> 23; no champion lost more than noise. Conditions were tuned twice from these counts. Nightmare: The Ashen Road (level 30, all 6 stars, 10 runs, on main with the enemy growth of PR 49): mean 7.9 -> 8.0 wins of 10, median 10 -> 10; biggest lifts Orrin 5 -> 8, Brannoc 2 -> 4. With star head starts the final form arrives in most Nightmare battles for about half the roster.
- Tests: tests/suites/level3_forms.gd (every champion levels twice, each final form is reached at exactly its condition, stronger stats, texts, items through both level-ups, counters still growing after the first level-up, masks and stances, widened conditions).

## Relic upgrades, duplicates, upgrade choices, Weekly Cache and world adventures (2026-12-04, branch claude/project-thread-yws3oq)
Five progression systems, all our own take, with every number in content/base/economy.json or modes.json:
- Relic upgrades (src/progression/relic_ranks.gd, Progression "relic ranks"): an owned relic goes from rank I to III for currencies (economy `relic_upgrades.costs` per rarity). An upgraded relic is a derived relic `<id>+<rank>` built on demand by CardDB.ability_source: its damage, heal, stat, stack, countdown and spell-mana numbers grow by the rank's `scale` (x1.5, x2, at least +1) and its text is rewritten; relics with no such numbers get the rank's `fallback` start bonus (max Nexus, gold). Loadouts hand runs the ranked id (Progression.equipped_relics). Upgrade buttons are on Champions > Relics.
- Duplicates (Progression "duplicates and overflow", economy `duplicates`): a relic you already own turns into wild fragments and gemstones (by rarity); old saves' extra copies convert once at load. Fragments for a champion whose fragment stars are all bought go to wild fragments; XP past level 50 pays 1 wild fragment per 200 XP. The end-of-run screen lists what converted.
- Card upgrade choices (AdventureRun "upgrade stops"): upgrade offers carry two versions per card (`items`; reward/shop field `versions`, 1-3, default 2) and choose_upgrade(i, version) takes one; every shop sells one upgrade ware (shop `upgrades`, default 1) bought with buy(i, version). Ten new upgrade versions in content/base/items/upgrade_versions.json give every card type at least two choices.
- Weekly Cache (src/progression/vault.gd, src/ui/cache_screen.gd, main menu CACHE): runs add embers (economy `vault.points`, from Goals.run_stats); five tiers; at the weekly reset (the quest schedule's) the cache is sealed and waits to be opened; tiers 3 and 5 offer 1 of 3 relics (unowned first).
- World adventures (src/adventure/world.gd, modes.json kind `world`, content/base/modes/worlds.json): one run through several adventures as chapters; deck, powers, gold and supports carry; each chapter banks a reward kept even on a later loss; the start of each chapter is a checkpoint (`checkpoints` retries for the whole world) offered on the defeated screen; the last chapter pays `rewards.win`. Two worlds: The Long Ember Road (Ashen Road, Frostmere, Undercity) and Descent to the Crown (Undercity, Rift Below, Crown of Ash).
- Studio: the Rewards form edits relic upgrade costs, duplicate values, max-level XP and the cache's embers and tiers. Worlds are edited as modes.json entries (validated by tools/validate_content.py).
- Tests: tests/suites/pocs_systems.gd. Screens: xvfb-run -a godot --path . --audio-driver Dummy -s tools/systems_shots.gd -- <cache|cache_pick|chapter|checkpoint|upgrade|shop|relics|modes> out.png.

## Bug sweep and 0.33 (2026-12-04, polish thread)
- tools/monkey.gd: random-play bug hunter. Runs the real game (main.gd in a SceneTree), presses random visible buttons and, in battles, mostly plays AI moves for you; catches every engine/script error through a Logger with the last steps; flags screens with no buttons ("stuck"). `-- steps=N seed=S [phone] [-v]`; each seed has its own save and pack folders (user://monkey_profiles/s<seed>) and a flushed step trace (s<seed>_trace.txt) for hard crashes. Exit code = distinct errors. 54,000 steps over 18 seeds before 0.33.
- Fixed from it: Packs screen endless layout loop with ~30 packs (the wrapped load order label taller than the screen; now in its own bounded scroll box); use_profile left goals and modes on the old profile and an old Progression (quest progress written to the wrong profile, missing-champion errors after pack changes); sandbox Lab kept card/deck ids from removed packs (_list drops them, _pick falls back to the shown entry); studio Save with a bundled pack entry selected (_resync after reload, preview null guard) and the champion Cards tab after a reload (_card_ids lists only cards the model can read); art_motifs moon crescent self-intersection (and _closed skips the fill of shapes that cannot be triangulated).
- Card backs redrawn (CardWidget._draw_back: frame, lattice, star sigil, edge ornaments) and the enemy hand peeks 46 px instead of 36 (Thomas's phone screenshot showed bare outlines). tools/screenshot.gd takes a WxH size (1733x800 = 19.5:9 phone).
- Tests: tests/suites/bug_sweep.gd.
## Adventures batch 3: nine new adventures and new enemy encounters (2026-12-04, branch claude/project-thread-57x244)
Thomas asked for more adventures and more varied enemy encounters at every level. All original; no new art was generated.
- tools/adventures_batch3.py writes content/base/adventures/adventures_batch3.json (nine adventures), content/base/powers/encounters_batch3.json (15 boss and 6 elite powers, enemy-only), content/base/powers/node_effects2.json (11 more enemy node effects, rolled on every adventure's battle stops, 3 of them elite/boss only) and the adventures' rewards in economy.json. Tile pictures in art/adventures are crops of the painted region backgrounds (art/backgrounds), Nightmares tinted red.
- Adventures: Thornwild Ramble (1 star, short and gentle), Saltspire Shallows (2, secret boss The Storm Lantern), Hollowfen Vigil (3), Starweald Observatory (4), The Iron March (5, two mid-bosses), The Deep Forge (6, secret boss The Unquenched Flame), The Blood Pits (7, two mid-bosses), Nightmare: Hollowfen Vigil (7) and Nightmare: The Ninefold Gauntlet (9, one battle from each region; the final boss gains a new power at rounds 3, 6 and 9). Both Nightmares use the Nightmare mutators and enemy_scaling.stats_from_powers.
- Every adventure has the standard structure (Starting Boon, one battle, Sworn Ally, a mid-boss with a champion item and a power, a champion item stop). 37 region-themed enemy decks built from the regions' general cards; some fights start with a landmark or unit on the board or with extra mana gems; elites carry elite powers (Shield Wall, Bloodthirst, Undertow, Ember Heart, Star Ward, Deep Roots); every boss has a half-health phase. Eight new events.
- Unlocks: 1 and 2 stars open from the start; 3 to 7 stars need 1 to 5 adventure wins; Nightmare Hollowfen needs Hollowfen Vigil and 3 wins; the Gauntlet needs The Blood Pits and 5 wins.
- Sims (tools/simulate_adventure.gd, every champion incl. packs, 5 runs each = 300 runs). Story, level 1: old Ashen Road 241, Frostmere 223, Undercity 171, Rift Below 155, Crown of Ash 188; new Thornwild 255, Saltspire 207, Hollowfen 205, Starweald 209, Iron March 204, Deep Forge 199, Blood Pits 202. Normal, level 10: old 167 / 211 / 111 / 96 / 125; new 229 / 191 / 159 / 118 / 131 / 175 / 160. Nightmares at level 30 with all stars: Ashen Road 271, Nightmare Hollowfen 250, Gauntlet 218, Crown 221. So the new adventures are a little easier than the old ones at the same stars, and the Nightmares stay the hardest.
- Tests: tests/suites/adventures_batch3.gd (structure, levels 1-7 and 9, unlock chain, every new battle stop plays out between bots, boss phases, the herald's learned powers, new node effects roll and fire once).

## Two more world adventures (2026-12-04, branch claude/project-thread-yws3oq)
- With the adventures thread's new maps merged (PR 58), content/base/modes/worlds.json adds The Wildwater Road (Thornwild Ramble, Saltspire Shallows, Hollowfen Vigil; 2 stars) and The Iron Descent (Starweald Observatory, Iron March, Deep Forge, Blood Pits; 4 chapters, 5 stars). Test: pocs_systems test_longer_world_reaches_its_fourth_chapter.

## Expansion 1 batch 4: Gilda and Peregrine (2026-12-04, branch claude/project-thread-tolslr)
Two champions from Thomas's own ideas, designed fresh (design doc: Claude Doc "New champions and keywords: proposal").
- Gilda Rivetbright (Gearhaven, Rivet Row): Outfit gives units on the board card items; Hone raises them common -> rare -> epic -> legendary every round; her allies get +1|+0 each round per epic or legendary item on the board. After a won battle each card's best ladder item stays on one copy in the deck for the adventure. Levels at 4 Hones.
- Peregrine Thimble (Hollowfen, Thimblewick): shuffles Talismans into the deck. A Talisman drawn with an ally on board is used at once (free, replaced): it rolls a rarity and grants that rarity's stats and random keywords. Luck bends the odds; her six star powers chase epic and legendary rolls (pity, double rolls, a legendary for everyone). Levels at 3 rare-or-better rolls.
- Engine: src/engine/item_rarity.gd; ops outfit, hone, talisman; triggers ally_honed, talisman_rolled; condition event_rarity_at_least; count fine_items; item fields ladder/upgrades_to; card fields talisman, talisman_magnet, talisman_bonus (schema, vocabulary, validators, describe, studio rarity picker, EFFECT_ENGINE.md, CONTENT_SCHEMA.md). AI scores the new ops.
- Content: tools/expansion1_batch4.py -> content/packs/expansion1/<kind>/expansion1_batch4.json (16 ladder items, 15 cards, 2 relics, 12 star powers with all six stars). Art: 33 OpenAI pictures ($0.96; the four rarities of a ladder share one picture).
- Tests: tests/suites/expansion1_batch4.gd (9 tests).

## Expansion 1 batch 5: Agathe and Dorrit (2026-12-04, branch claude/project-thread-tolslr)
Two champions whose keywords put units on the enemy's side (pipeline 3 design doc).
- Agathe Gloamwick (Hollowfen, Wickmere): Fickle units cross at Round Start to a side with fewer units and stop being Fickle. Agathe keeps her own Fickle units (fickle_anchor), gifts the enemy Bog Mites, lures enemies with Fickle (Marsh Lantern, Whispered Promise) and grants every unit that crosses to her +2|+2. Levels at 3 and 8 units crossed over.
- Dorrit Glasswright (Saltspire, Glassmouth): Reflect casts a glass copy (the unit's Power, 1 Health, Vulnerable) onto the enemy's board. When it dies, the original gains its own stats again and you draw 1. Shatterpoint and Hall of Mirrors break them; the final form casts 1|1 Reflections. Levels at 3 and 8 Reflections shattered.
- Engine: Combat.switch_side, _fickle_drift, reflect, _shatter; summon `side` (own/enemy/fewer); op reflect; target enemy_reflections; triggers ally_joins, reflection_shatters; AI scores gifts, Fickle on enemies and Reflect. Keywords fickle and reflect (icons, board looks).
- Content: tools/expansion1_batch5.py -> content/packs/expansion1/<kind>/expansion1_batch5.json; token base:reflection in content/base/cards/reflection.json. Art: 36 OpenAI pictures ($1.08).
- Balance (Ashen Road level 10, 60 runs): Agathe 20, Dorrit 22. First tries were 4 and 4 (full-stat Reflections gave the enemy too much; Fickle swung units back and forth).
- Tests: tests/suites/expansion1_batch5.gd (11 tests).

## Expansion 1 batch 6: Wenna and Corisande (2026-12-04, branch claude/project-thread-tolslr)
Two champions who play the opponent (pipeline 3 design doc).
- Wenna Hushfoot (Frostmere, Rimecairn): the Din. Once she stirs the Wyrm, every card played adds its cost to a shared meter shown in the battle bar; at 20 the Wyrm wakes on whoever played the card (6 Nexus damage, their two strongest units Stunned). Hushed cards add nothing, Clamour adds more, effects can push it to 19 but never wake it. Levels when the Wyrm wakes on the enemy (1, then 3 times).
- Corisande Pike (Iron Dominion, Pikehold): Gambit. Secretly call the enemy's move before Round End (attack, spell, unit, quiet); a correct call pays and adds Insight. Levels at 4 and 9 Insight.
- Engine: Combat din/_add_din/stir_din/_wyrm_wakes and ask_gambit/_settle_gambits; ops din, gambit; triggers wyrm_wakes_on_enemy, gambit_pays; AI avoids tipping the Din and reads the enemy for its calls; battle bar chips DIN and GAMBIT; choice panel title GAMBIT.
- Content: tools/expansion1_batch6.py -> content/packs/expansion1/<kind>/expansion1_batch6.json; call cards in content/base/cards/gambit_calls.json. Art: 38 OpenAI pictures ($1.15).
- Balance (Ashen Road level 10, 60 runs): Wenna 19, Corisande 19 (first try 31: no Gambit on summon, Read the Field costs 2, smaller payouts, level-ups at 4/9 Insight).
- Tests: tests/suites/expansion1_batch6.gd (12 tests).

## Expansion 1 batch 7: Tessaly and Sabine (2026-12-04, branch claude/project-thread-tolslr)
The last two of the eight pipeline-3 champions Thomas picked.
- Tessaly Hitch (Saltspire, Hitchwater): Knot. Ties hand cards into one Knot that costs their total minus 2 and plays them in order; Knotted cards do more inside a Knot (Snare also Frostbites, Anchor Line arrives Tough with Barrier, Fisher's Gamble draws 3, Deckhand Pair brings a twin). Levels at 2 and 5 Knots played.
- Sabine Underveil (Starweald, the Star-Court): Masquerade. Her units arrive with two Masks the enemy can't tell apart; Masks deal no damage and shatter when they strike, are hit or are targeted by an enemy effect (a Ruse). Levels at 4 and 10 Ruses.
- Engine: CardDB knots (with_knot, knot_parts, knot_part_ok), Combat.knot_hand, masquerade, shatter_mask; ops knot, masquerade; targets summoned, all_ally_masks; count masks; triggers knot_played, mask_shatters. UI: your own Masks show a Mask keyword; Knots show in hand with their first part's art.
- Content: tools/expansion1_batch7.py -> content/packs/expansion1/<kind>/expansion1_batch7.json. Art: 33 OpenAI pictures ($0.98).
- Balance (Ashen Road level 10, 60 runs): Tessaly 19, Sabine 23 (first runs 14 and 27: Knots now cost 2 less instead of 1, cheaper Tessaly supports; Courtier costs 3, Sabine levels at 4/10 Ruses).
- Tests: tests/suites/expansion1_batch7.gd (10 tests).
## Champion tracker and results screen (astralab look thread, 2026-12-04)
- Thomas asked what astralab.win can bring us closer to Path of Champions. astralab.win has no adventure or progression mode (menus: tutorial, play online/local, tournaments, deckbuilder, match history, sandbox, simulation, workshop, cards), so the useful pieces are its deck-side champion tracker and PoC-style results. The PoC gaps thread owns stop rarity, traders, richer events, first-win rewards, comeback boons and journeys.
- Champion tracker (src/ui/champion_tracker.gd): beside your deck pile in battle, one round portrait per champion of yours that can still level (board, then hand, then deck), with a ring for its level-up counter and "value/needed". Only your side (the enemy deck is hidden). entries(game, side) is pure data.
- Results screen (AdventureScreens.show_end): glass hero with the champion's card and painting, VICTORY/DEFEAT, an XP bar that fills (xp_bar_plan; tween only in the scene tree with effects on), a chip per level gained with its rewards, six stat tiles (result_stats) and reward chips (result_lines: currencies, relics, conversions, world, cache, mode, legend, quests). Screenshot scenario "adventure_end".
- Tests: tests/suites/results_and_tracker.gd. scroll_check (1778x800 touch) and hud_check: 0 problems.

## Path of Champions gaps: stop tiers, traders, richer events, first wins, comebacks, journeys (2026-12-04, branch claude/project-thread-fupygf)
- Gap audit against the official mode's systems (public wiki pages and patch notes, read for how systems work; nothing copied): docs/designs/poc_gap_list.md lists what we had, what was missing and what this branch builds.
- Stop tiers (src/adventure/wayfarers.gd): non-battle stops roll common/rare/epic from stops.json (66/25/9); rare and epic stops add an option, gold, a rarity floor, heal more and discount prices. Gems on the map orbs, explained on hover. The Ashen Road stays plain (stop_tiers false); the opening's boon and support stops never roll.
- Traders (stop type "trader"): ten original traders with services paid in gold or Nexus health at prices that grow per use: rerolls, revives, healing, max Nexus, power or item choices (the trader reopens after the choice), sell a card, cut every copy, copy a card, trade a power for a rarer one, and cheap damaged cards (four burden items). Every base adventure gained a trader stop and most a library event (tools/wayfarers_batch1.py adds them beside an existing middle stop; re-run it after tools/adventures_batch3.py). Generated maps turn about two in five card/gold stops into traders.
- Richer events: requirements (gold, powers, region, champion, relic, flags), chance outcomes with shown odds, optional fights for a reward, flags that open secret stops or later options. Ten library events use them.
- First victory bonus per champion and adventure, comeback boon (a free common power choice, claimed from the map, after a run lost before any win), Champion Journeys (four story legs per champion gated by stars, first-clear rewards including a rare and an epic relic; Journey tab on the champion page, "Set out" starts the leg).
- Champion Marks (src/progression/marks.gd, content/base/marks.json): twelve marks bought once with stardust and gemstones and bound to a champion with 3 stars (great marks: 6); a bound mark adds its power to every adventure. Marks tab on the champion page.
- Reward profile switches: item_scope (Studio > Rewards, "Items go on every copy", off by default) and revive_full_health (a revive restarts at full Nexus health, on by default, as the official mode changed in 2024).
- Tests: tests/suites/wayfarers.gd, tests/suites/journeys.gd, tests/suites/marks.gd.
## Worlds Beyond pack: nine themed champions with free art (2026-12-04, branch claude/project-thread-kgkmix)
- New bundled pack `content/packs/beyond` ("Worlds Beyond", togglable on the Packs screen), built by `tools/beyond_batch1.py` (fragment files `<kind>/beyond_batch1.json`; the JSON is the source of truth after tuning). Three themed sets, each its own region, all original characters:
  - **The Starfall** (star-born visitors): Ixa Thrumm (countdown beacons that land Ark Sentinels and the Ark Herald), Quorra-Vel (Abduct: capture the weakest enemy while the unit lives), Nnel the Many (Mutagen: random keywords).
  - **The Moonward Isles** (samurai, ronin, shadow clans): Hayato Kirisame (Iai: cut the attacker for 2 when blocking), Chiyo Hanabira (Blossom: each death drops a petal on the enemy Nexus; Ephemeral Petal Spirits), Kuroha (Lurk + Ambush: grow in hand, hit the weakest enemy on arrival).
  - **Hikari Academy** (anime-style heroes): Hoshi Amane (Seal: a unit that kills puts a copy of its victim in your hand), Haru Kazemiya (Bonded: friendship buffs your champion), Kaiden Hoshiro (Light gauge: grows into a giant for one round, shrinks back at Round End).
- Each champion: base + two level-ups, a champion spell, six star powers (one-star replaced by three-star), signature relic, constellation, level rewards with starting-deck items, 5-7 support cards. 95 cards, 54 star powers, 9 relics, 7 pack keywords (`beyond:abduct`, `mutagen`, `iai`, `blossom`, `ambush`, `seal`, `bonded`, defined with abilities, so no engine code per keyword).
- Engine: on_kill now carries the killed unit's card as event_card (Seal = on_kill -> copy_to_hand). Nothing else changed in the engine.
- Art with no AI credits: 104 public-domain artworks released as CC0 by the Art Institute of Chicago, the Cleveland Museum of Art and the Met (Redon lithographs and pastels for the Starfall; Yoshitoshi, Kuniyoshi, Hokusai and Hiroshige prints for the Isles and the Academy; Mucha posters; armour, tsuba, inro and netsuke photographs for relics and mechs). `tools/art/beyond_art.py` downloads (cached in /mnt/project-files/art/free_sources/beyond/), trims paper margins, crops to 704x905 / 512x512 and tones them; `tools/art/beyond_art.json` holds every source page and licence. Credits: art/LICENSES_BEYOND.md and the Credits screen (new list read from assets/credits/art_*.json). The museum APIs were added to the "Open AI Art" environment's allowed hosts (Thomas pre-approved); Wikimedia stays throttled.
- Balance (Ashen Road level 10, 60 runs; roster median 27/60 on this main): Quorra 32, Haru 29, Nnel 29, Hoshi 27, Chiyo 23, Ixa 20, Kaiden 20, Hayato 19, Kuroha 19. First tries were Nnel 59 (a random Elusive/Fearsome plus +1|+1 on every unit every round) and Ixa/Kaiden/Hayato 10-14.
- Tests: tests/suites/worlds_beyond.gd (roster, credits for every picture, each keyword, Ixa's landing, Kaiden growing and levelling).

## Worlds Beyond batch 2 (2026-12-04, tools/beyond_batch2.py)
- Three more champions in the Worlds Beyond pack, one per set, with base form, two level-ups, champion spell, six star powers,
  signature relic and support cards: Seskra the Seeder (The Starfall; Infest: a harmful keyword on enemy units that deals 1 to
  them each Round Start and hatches a Skitterling on your side when they die), Tomoe Shirasagi (The Moonward Isles; Duel: when
  she attacks she first strikes the weakest enemy one on one), Rin Kagehara (Hikari Academy; Promote: +2|+2 on a Nexus strike,
  then the keyword is gone until granted again).
- Engine: op `duel {target, fighter?, on_win?}`, trigger `ally_wins_duel` (Combat.won_duel, counter duels_won), add_counter
  `side: "enemy"`. AI scores duels (ai_player.gd). Schema, vocabulary and EFFECT_ENGINE.md updated.
- Art: 32 more public-domain museum pictures (Redon, Harunobu, Kunimasa, Hiroshige, Met chess pieces...), rows in
  tools/art/beyond_art.json, credits regenerated. No AI spend.
- Sims (Ashen Road L10, 60 runs; roster median 27): Seskra 31, Tomoe 31, Rin 23. Tests: tests/suites/worlds_beyond2.gd.

## Worlds Beyond batch 3: The Ashfall Frontier (2026-12-05, tools/beyond_batch3.py)
- A fourth themed set (region "The Ashfall Frontier": gunslingers, marshals and peddlers of the ash plains), three original
  champions with two level-ups, champion spell, six star powers, signature relic and support cards each:
  Silas Crowe (Rounds: a stacking keyword; a unit fires every Round at random enemies when it attacks or blocks),
  Ada Vance (Bounty: a harmful keyword plus Vulnerable; when the unit dies its poster draws 1; Ada grows and earns gold),
  Hettie Brine (Brew: create a random 1-cost Tonic spell; Tonic drinkers grow). No engine changes.
- Art: 34 public-domain museum pictures (Remington bronzes and paintings, 19th-century tintypes and daguerreotypes,
  Met Colt revolvers, apothecary bottles and jars), rows in tools/art/beyond_art.json, credits regenerated. No AI spend.
- Sims (Ashen Road L10, 60 runs; roster median 27): Silas 33, Ada 26, Hettie 22. Tests: tests/suites/worlds_beyond3.gd.

## Expansion 1 batch 8: Kesh and Almer (2026-12-04, branch claude/project-thread-tolslr)
The two extra pipeline-3 champions Thomas asked for if art credit remained.
- Kesh Thrumhollow (Crimson Reach, the Thrum Pits): Cadence. A card is On the Beat when it is the same type as the card you played in that place last round; Beat: clauses hit harder, Kesh grows +1|+1 per Beat, and three Beats in a round make a Drumroll (Rally). Change of Tempo makes the next card On the Beat. Levels at 5 and 14 Beats.
- Almer Turnwheel (Thornwild, Turnwheel Hollow): Seasons. Summoning him starts the Wheel; it turns Spring, Summer, Autumn, Winter each Round Start for both players. Almer grows each turn and gets a gift per season (Sprouts, an army buff, draw, Frostbite); his supports have season bonuses on a plain baseline. Levels at 3 and 7 turns.
- Engine: Combat._cadence/would_be_on_beat, start_season/turn_season (season in CLONE_FIELDS); op season; conditions on_beat, season_is; count season; triggers on_beat, drumroll, season_turns. UI chips show your song and the season. AI: small bonus for plays that land On the Beat, scoring for the season op.
- Content: tools/expansion1_batch8.py -> content/packs/expansion1/<kind>/expansion1_batch8.json. Art: 31 OpenAI pictures ($0.93).
- Balance (Ashen Road level 10, 60 runs): Kesh 20, Almer 17 (first runs 16 and 8: Kesh +1|+1 per Beat and levels at 5; Almer 3|4, grows when the Wheel turns, levels at 3/7 turns, supports got a baseline).
- Tests: tests/suites/expansion1_batch8.gd (9 tests).
## Worlds Beyond batch 4: The Gaslit Veil (2026-12-05, tools/beyond_batch4.py)
- A fifth themed set (region "The Gaslit Veil": gothic horror in a fog-bound city of lamplight), three original champions with
  two level-ups, champion spell, six star powers, signature relic and support cards each:
  Morwen Ashgrave (Embrace: when an enemy follower dies it rises on your side as an Ephemeral thrall, once a round per unit;
  her final form makes thralls permanent), Madame Ottilie Grisewood (seances: dead allies return as Ephemeral ghosts while
  staying in the grave), Dr. Ignatius Pike (Spare Parts from any death stitch Patchwork Horrors that grow with your dead).
- Engine: revive takes keep (a ghost revive; the card stays in the grave). Schema, vocabulary and EFFECT_ENGINE.md updated.
- Art: 30 public-domain museum pictures (Goya, Fuseli, Doré, Redon, Munch, Church; a Roman cameo, a hair-work mourning brooch,
  an 18th-century sundial), rows in tools/art/beyond_art.json, credits regenerated. No AI spend.
- Sims (Ashen Road L10, 60 runs; roster median 27): Morwen 33, Pike 26, Ottilie 24. Tests: tests/suites/worlds_beyond4.gd.

## Worlds Beyond batch 5: The Gilded Necropolis (2026-12-05, tools/beyond_batch5.py)
- A sixth themed set (region "The Gilded Necropolis": a desert kingdom of tombs, tithes and scarabs; invented names only,
  no real gods or pharaohs), three original champions with two level-ups, champion spell, six star powers, signature relic
  and support cards each:
  Vizier Teremun (Tithe: enemy hand cards cost more; shatters enemy mana gems; Thomas asked for a mana-tax champion),
  Queen Nefrekka (Embalm: grants allies Deathless and grows them when they refuse to die),
  Takharu, Scarab Warden (Sacred Scarabs dig back into the deck when they die and return stronger).
- Engine: ops `tax` and `shatter_gem` (enemy keeps at least 1 gem), trigger `ally_refuses_death` (counter refused_death);
  AI scores both ops. Schema, vocabulary and EFFECT_ENGINE.md updated.
- Art: 31 public-domain museum pictures (Met and Cleveland Egyptian collections: statues, coffins, canopic jars, scarabs,
  reliefs; Louis Haghe lithographs of the Nile), rows in tools/art/beyond_art.json, credits regenerated. No AI spend.
- Sims (Ashen Road L10, 60 runs; roster median 27): Nefrekka 35, Takharu 32, Teremun 24. Tests: tests/suites/worlds_beyond5.gd.

## Card power audit and power curve check (2026-12-05, branch claude/project-thread-y61kqm)
- Thomas asked for every card to match the power level we want (player cards "high and strong", enemy cards weaker), for
  the cards being made now as well. New tool tools/card_curve.py scores all 1,070 cards (base, Expansion 1, Worlds Beyond,
  the three Astralab packs) in stat points against a curve per type and cost, fitted to the median player card. It knows
  which cards the player can get and which only enemies use. The validator (and so CI) runs it: player cards must reach
  0.8 x curve, enemy-only cards stay under 1.15 x, and each inline enemy deck list must average at most 0.95 x the
  champions' starting decks. `python tools/card_curve.py` lists flagged cards; `--card <id>` explains one score.
- tools/card_power_pass.py lifted the 139 player cards under the floor (134, then 5 from Worlds Beyond batches 4 and 5 after rebases) to about 0.88 (units +1 to +3 stats, spells and
  landmarks +1 on their numbers with the text rewritten, faster countdowns, or cost -1) and swapped 332 copies in 52 enemy
  deck lists toward weaker cards of the same list, or of the same region, type and cost. Change list:
  docs/balance/card_power_pass_2026-12-05.md. The enemy-only Beacon Pyre and the engine test cards (Ashen Recruit, Spark,
  Cinder Bolt, Iron Edge) keep their numbers (tests rely on them; listed in card_curve.ALLOW).
- Sims, all 83 champions, before -> after: Ashen Road L10 (60 runs) median 28 -> 27/60, total wins 2496 -> 2510;
  Nightmare Ashen Road L30 all stars (10 runs) median 9 -> 9, mean 6.2 -> 6.3; Nightmare Crown median 6 -> 7, mean
  5.6 -> 5.6. Win rates hardly move because most adventure enemies play champion starting decks, which share the lifted
  cards; the enemy-only lists got weaker. Nightmares stay as hard as before.
- Tests: tests/test_card_curve.py (pytest); 12 Godot checks updated for the new card numbers.

## Worlds Beyond batch 6: The Starfall grows (2026-12-05, tools/beyond_batch6.py)
- Thomas asked for each of the first four Worlds Beyond sets to reach 10 champions. Three more for The Starfall (now 7):
  Vel-Orrun, the Gravity Well (Crush: enemies lose Power for good and collapse at 0 Power),
  Oxx, the Star-Eater (Hunger: unspent mana at Round End feeds him; holding mana back is the decision),
  Kessa-9, Clonemother (the first follower you play each round gets an Ephemeral clone). No engine changes.
- Art: 32 public-domain pictures (19th-century moon and eclipse photographs, NASA Lunar Orbiter frames, Klinger and Redon
  prints, Met orreries, microscopes and astrolabes), rows in tools/art/beyond_art.json, credits regenerated. No AI spend.
- Sims (Ashen Road L10, 60 runs; roster median 27): Kessa 27, Oxx 25, Vel-Orrun 22. Tests: tests/suites/worlds_beyond6.gd.

## Worlds Beyond batch 7: The Starfall complete (2026-12-05, tools/beyond_batch7.py)
- The last three Starfall champions (the set now has 10), each with its own pack keyword and tooltip:
  Ul-Shen, the Cataloguer (Study: when summoned, create a copy of the strongest enemy in your hand),
  Vrell, the Hive Queen (Hive drones: when one dies, every ally inherits its keywords),
  Aunee, the Ascendant (Ascended: at Round End your strongest ally with 6+ Power ascends: Elusive and +0|+2).
  No engine changes.
- Art: 31 public-domain pictures (Blake engravings and wood engravings, Met insect studies and
  Hoefnagel plates, Cleveland and AIC drawings, an Augsburg curiosity cabinet), rows in tools/art/beyond_art.json. No AI spend.
- Sims (Ashen Road L10, 60 runs; roster median 27): Aunee 32, Ul-Shen 28, Vrell 25. Tests: tests/suites/worlds_beyond7.gd.

## Worlds Beyond keyword retrofit (2026-12-05, tools/beyond_keywords_retrofit.py)
- Thomas asked whether every Worlds Beyond champion has its own keyword. Eleven champions had their mechanic only as
  card text, so it is now a named pack keyword with a tooltip, printed on the champion (every form) and the cards that
  use it: Signal (Ixa), Kindle (Kaiden), Brew (Hettie), Seance (Ottilie), Salvage (Pike), Tithe (Teremun),
  Embalm (Nefrekka), Rebirth (Takharu), Crush (Vel-Orrun), Hunger (Oxx), Clone (Kessa-9). 85 cards.
- They are markers (no abilities of their own): the cards keep their tuned abilities, so balance is unchanged.
  The script edits the JSON in place and is idempotent. tests/test_beyond_keywords.py checks every Beyond champion
  prints or plants a pack keyword.

## Worlds Beyond batches 8-9: The Moonward Isles complete (2026-12-05, tools/beyond_batch8.py, beyond_batch9.py)
- Six more Moonward Isles champions (the set now has 10), each with its own pack keyword:
  Sumi Kurogane (Inked: grows +1|+0 when you cast a spell; spells paint Ink Sketches),
  Daigo Raiko (Drumbeat: stacking, spent on attack or block for +1|+0 for good and +0|+1 this round each),
  Hisoka Tsumuji (Gust: when summoned, the weakest enemy returns to its owner's hand),
  Tsubaki (Foxfire: harmful stacking burn on enemies, 1 damage per stack at Round End, then one goes out),
  Hanae Shizuka (Serenity: Round End, if you didn't attack this round, +0|+1), Kenzo Matsuda (Prune: deal 1 to an ally,
  then +1|+2). Every new champion has a Journey story (also added for Ul-Shen, Vrell and Aunee).
- Engine/validator: pack keywords may now be named in value expressions ({"stacks": "<pack>:kw"}) inside the same pack
  (Validator._extra); Foxfire burns by its own stack count.
- Art: 67 public-domain ukiyo-e prints, ink paintings and tea/garden objects (Met, Cleveland, AIC). No AI spend.
- Sims (Ashen Road L10, 60 runs, main with hidden trails; reference Hayato 15, Silas 25, Quorra 26, Tomoe 28):
  Sumi 21, Daigo 17, Hisoka 30, Tsubaki 29, Hanae 26, Kenzo 31. Tests: tests/suites/worlds_beyond8.gd, worlds_beyond9.gd.

## Worlds Beyond batches 10-11: Hikari Academy complete (2026-12-05, tools/beyond_batch10.py, beyond_batch11.py)
- Six more Hikari Academy champions (the set now has 10), each with its own pack keyword:
  Koharu Ibuki (Tempo: when summoned, +1|+1 for each other card you played this round),
  Takumi Seno (Pilot: when equipped, +1|+1 and draw 1; Mecha Frames are equipment),
  Tokiko Minase (Rewind: when a Rewind ally dies, a copy returns to your hand, eight Rewinds a game),
  Ayame Kurosawa (Detention: harmful; at Round Start the unit is Stunned and loses Detention),
  Kyo Amane (Psi: when summoned, the strongest enemy gets -2|-0 this round),
  Reiko Shirogane (Council: when you summon another Council ally, I get +1|+1; uses condition event_is_other).
  Each has a final form, champion spell, six star powers, signature relic, Journey story and profile. No engine changes.
- Art: 68 public-domain pictures (Met, Cleveland, AIC): Japanese armour as mecha frames, clocks and watches, crystal
  balls, ukiyo-e and Mucha. No AI spend.
- Sims (Ashen Road L10, 60 runs): Koharu 23, Takumi 28, Tokiko 22, Ayame 28, Kyo 20, Reiko 23.
  Tests: tests/suites/worlds_beyond10.gd, worlds_beyond11.gd.

## Worlds Beyond batches 12-13: The Ashfall Frontier complete (2026-12-05, tools/beyond_batch12.py, beyond_batch13.py)
- Seven more Ashfall Frontier champions (the set now has 10), each with its own pack keyword:
  Ezra Thorne (Lockup: when summoned, capture the weakest enemy until I leave play; levels on units_captured),
  Grady Burke (Fuse: stacking; loses 1 each Round Start and the unit explodes at 0 for its Power on the strongest enemy and
  the enemy Nexus; Light the Fuse turns any ally into a bomb), Jed Cole (Prospect: Round Start, dig up a 0-cost Gold
  Nugget), Mae Holloway (Quickdraw: when summoned, deal 1 to the weakest enemy), Wren Calloway (Stampede: attacking allies
  get +1|+0), Odessa Wick (Venom: harmful and stacking, the unit takes 1 per Venom when it attacks or blocks) and Hosea
  Grant (Rails: Round Start, the costliest hand card costs 1 less). No engine changes. Note: a printed stacking keyword
  already brings one stack, so "start with Fuse N" adds N-1 on summon; effects may carry their own "conditions" (checked
  when that effect runs, used for the Fuse blast).
- Art: 78 public-domain pictures (Met, Cleveland, AIC): Remington bronzes and paintings, Winslow Homer, Rosa Bonheur
  horses, tintypes and daguerreotypes, Colt revolvers, railroad photographs, powder horns and snake jewellery. No AI spend.
- Sims (Ashen Road L10, 60 runs): Ezra 28, Grady 24, Jed 31, Mae 25, Wren 19, Odessa 27, Hosea 24.
  Tests: tests/suites/worlds_beyond12.gd, worlds_beyond13.gd.
- Koharu's keyword is now called Tempo (id beyond:momentum kept) so it no longer shares a name with the base Momentum.

## Worlds Beyond batches 14-15: The Gaslit Veil complete (2026-12-05, tools/beyond_batch14.py, beyond_batch15.py)
- Seven more Gaslit Veil champions (the set now has 10), each with its own pack keyword:
  Linnet Hargreave the Dollmaker (Gift: when summoned, give the enemy a Cursed Doll, a 0|2 token that can't block, is
  Vulnerable and carries Cursed, a harmful keyword that deals 1 to its own Nexus every Round Start; Linnet levels on
  curses; Thomas asked for a champion who hands the opponent units with heavy downsides), Ambrose Thale (Clue: striking a
  unit or the Nexus gathers a Clue; his levelled forms hit the strongest enemy for every 2 Clues), Edmund Gray (Feral: +1|+1
  when I survive damage), Aisling (Wail: when I die, 1 to all enemies), Father Lucan Ashby (Sanctify: when summoned,
  Silence the weakest enemy), Nell Blackwing (Carrion: +1|+0 when an enemy dies) and Grimwald (Vigil: +1|+1 when I
  block). No engine changes; the Cursed Doll is summoned with summon side "enemy".
- Art: 78 public-domain pictures (Met, Cleveland, AIC): 19th-century dolls and music boxes, Rowlandson watchmen, Tiepolo's
  old man with a magnifying glass, Oudry wolves, Hamlet ghost prints, a ghost stereoscope card, Manet's ravens for Poe,
  Kyosai crows, Meryon's gargoyles and cathedral photographs. No AI spend.
- Sims (Ashen Road L10, 60 runs): Linnet 31, Thale 19, Edmund 28, Aisling 29, Lucan 24, Nell 31, Grimwald 21.
  Tests: tests/suites/worlds_beyond14.gd, worlds_beyond15.gd.

## Worlds Beyond batches 16-17: The Gilded Necropolis complete (2026-12-05, tools/beyond_batch16.py, beyond_batch17.py)
- Seven more Gilded Necropolis champions (the set now has 10, so all six Worlds Beyond sets are at 10), each with its own
  pack keyword and invented names only: Mereku the Jar-Keeper (Canopic: when I die, create a Canopic Jar, a 0-cost spell
  that grants +2|+1; she levels on jars opened), Ashenti the Sand Witch (Shroud: when summoned, the strongest enemy gets
  -2|-0 for good), Nebkhet the Architect (Monument: Round Start, grant your strongest other ally +1|+1; statues with big
  health), Saphiri the Sun-Priestess (Solar: Round Start, gain 1 spell mana; levels on spells cast), Hekau the Riddling
  Sphinx (Riddle: when summoned, Foresee 2; levels on Foresees), Ourin Keeper of the Hours (Sandglass: stacking, +1 each
  Round Start, spent on attack for 1 damage each to the strongest enemy) and Abaket the Cat-Priestess (Pounce: when I
  attack, deal 1 to the weakest enemy and get +1|+0 this round). No engine changes.
- Art: 78 public-domain pictures (Met, Cleveland, AIC): canopic jars and mummy masks, veiled-woman sculptures, Hubert
  Robert ruins, obelisk and sphinx photographs, solar-hymn statues, water clocks and hourglasses, Egyptian cat bronzes.
  No AI spend. Pictures of human remains were left out.
- Sims (Ashen Road L10, 60 runs): Mereku 28, Ashenti 19, Nebkhet 28, Saphiri 20, Hekau 18, Ourin 21, Abaket 30.
  Tests: tests/suites/worlds_beyond16.gd, worlds_beyond17.gd. Gotcha: the champion() level-5 card and the fourth
  extra_items card must be units (they get unit items).

## Themed AI art for Worlds Beyond and boss loot (2026-12-05, branch claude/project-thread-hge5id)
- Thomas raised the art budget to $50 and asked for every royalty-free/museum picture to be replaced with AI art that
  fits each set's theme while keeping the game's look. All 1,042 pictures are new: 602 Worlds Beyond cards (every
  champion form, follower, spell, landmark and token), 60 Worlds Beyond relics, 360 Worlds Beyond star power icons (were
  drawn placeholders), the 18 boss loot cards, Pit Hunter's Fang and Treasure Hunter's Hook.
- Styles: The Starfall alien science-fantasy (crashed sky-ship, bioluminescent teal/violet), The Moonward Isles feudal
  samurai/shinobi/spirits under moonlight, Hikari Academy anime (a modern magic academy, adult students), The Ashfall
  Frontier weird west under volcanic ash, The Gaslit Veil gothic horror (fog, sickly gaslight), The Gilded Necropolis an
  invented tomb kingdom (gold, lapis, torchlit halls). All share the dark painted lighting. Thomas approved a 12-picture
  test sheet first. Every look is hand-written per card from its name and text (tools/art/themed_looks/<set>.json,
  boss_loot.json; star emblems tools/art/themed_star_motifs.json) and kept original: no franchise lookalikes (seal-card
  magical girl, silver/red giant hero, famous robots, deerstalker detective, flat-head neck-bolt monster were steered
  away from in the wording).
- Tools: tools/art/openai_batch.py (parallel generation with a dollar --cap and a ledger of each picture's real cost),
  make_art_list.py reads the themed looks and builds star power emblem prompts (motif + effect cue + rim by star tier),
  tools/art/themed_cards_shot.gd screenshots the real Cards library per set. Every contact sheet was checked by eye;
  20 pictures were remade (wrong framing, people in relic icons, a figure that leaned towards a known anime hero, four
  prompts the image filter refused). Spend: $35.60 of the $50 cap (ledger
  /mnt/project-files/art/openai_run/themed_ledger.jsonl, spend_log.csv).
- Removed: tools/art/beyond_art.py/.json, boss_loot_art.py/.json, art/LICENSES_BEYOND.md, LICENSES_BOSS_LOOT.md and
  assets/credits/art_*.json (the Credits screen now says every picture was made for the game; it still lists found
  art if a future art_*.json appears). Pack description updated.
- Phones: thumbnails of imported pictures (no file to stamp) now carry the game version in their cache name, so a new
  build that replaces pictures makes new thumbnails instead of showing the old museum ones.
- Tests: tests/test_themed_art.py (a look for every card/relic/loot id, looks name only real content, star emblem
  prompts and icons, no museum tools/credits left, openai_batch dry run skips ledgered pictures),
  tests/suites/themed_art.gd (loot pictures, phone thumbnail stamp), worlds_beyond.gd art/credits tests rewritten.

## Boss loot, relic sets, signature relic slot and Journey stories (2026-12-05, branch claude/project-thread-1skip3)
- Boss loot: 18 legendary boss-only cards (2 per region, tools/boss_loot_batch1.py -> content/base/cards/boss_loot.json,
  card field `loot: true`). Every boss carries one under its deck (Combat side "bottom": appended after the shuffle, so it
  is there to steal rather than to play). After a boss win the reward chain offers 3 loot cards (the boss's own first);
  the one you take joins your deck and goes to the profile's Treasury (profile["treasury"]), from where it can show up in
  later runs' card offers (20% of offers). steal_card with `from: "loot"` takes a loot card out of the enemy deck
  (new rare power Treasure Hunter's Hook does that from round 3). Adventures can switch it off with `"boss_loot": false`.
- Relic sets: content kind `relic_sets` (src/content/relic_sets.gd, tools/relic_sets_batch1.py): 18 sets (10 trios,
  8 pairs) over the existing universal relics; owning 2 (and 3) pieces adds hidden bonus powers (`set_bonus: true`,
  weight 0). Shown on the relic tab, on relic tooltips and in the adventure sidebar.
- Signature relic slot: every champion now has 4 relic slots, 3 free ones plus a signature slot for its signature
  relic (unlocked at its level 9 as before; Progression.signature_*). Free slots refuse the signature relic; old saves
  move an equipped signature relic out of the free slots once (move_signatures_to_slot), freeing that slot. The relic
  tab shows the signature slot with an on/off switch. Kael was the only champion without a signature relic: added Pit
  Hunter's Fang.
- Journey stories: every champion (base 40, Expansion 1 27, Worlds Beyond 24, Astralab 3) has hand-written original
  story text for its Journey (tools/journey_stories*.py -> journeys/stories.json per pack; Journeys.template_for merges
  the story into the default legs). New champions need a story (tests check).
- Art: 20 CC0 public-domain pictures from the Art Institute of Chicago open-access API (tools/art/boss_loot_art.py +
  boss_loot_art.json; credits art/LICENSES_BOSS_LOOT.md and assets/credits/art_boss_loot.json). Zero OpenAI spend.
- Sims (Ashen Road L10, 40 runs, all 85 champions): no loot median 21, mean 20.8; loot under the deck median 20, mean
  20.5 (neutral); loot + signature slot median 24, mean 24.0 (the signature slot adds a fourth relic, a deliberate power
  boost). Highest with the signature slot: Kettu 40, Veyra 40, Chiyo 39. tools/simulate_adventure.gd takes `relics=a,b`,
  `signature` and `noloot`.
- Tests: tests/suites/boss_loot_relic_sets.gd (9 tests); full suite 23992 checks, 0 failures.
## Run extras: curses, duos, secret bosses and high scores (2026-12-05, branch claude/project-thread-nfy8je)
- Curses (run mutators): 17 optional curses (content/base/curses.json) picked on the champion choice screen before any adventure or mode. Enemy curses (extra mana gems, Nexus, stats, Hard AI, extra draws, Wisps, burn), and road curses (less Nexus, no revives/rerolls, dearer shops, weaker healers, fewer reward options). Each has heat (tuned by sims: no curse 39% bot wins on the Undercity at level 15; one heat-1 curse 31-36%, heat 2 about 24%, heat 3 15-21%, heat 5 7%). Heat adds 15% per point to the run's XP and currencies (max +200%) and 3 gold per battle won (economy.json "curses"). Best heat won is shown per adventure.
- Champion duos: "Travel as a duo" on normal adventures (and Twin Banners): pick a partner whose cards join the deck. Duo bonuses (content/base/duos.json): 16 named pairs with their own power, plus Kindred Banners (same region), Sword and Shield (aggro + control), Quick and Steady (tempo + combo), Like Minds (same playstyle) and Two Banners (anyone). The partner earns half the XP.
- Secret bosses and hidden paths: every base adventure now has a hidden trail and secret boss (13 new, 3 already there) plus a hidden cache; new secret conditions: wins, flawless wins, curse heat, travelling as a duo. Random maps get a hidden trail and secret boss too. Secret bosses beaten are counted per adventure.
- High scores: every mode run scores points (battles, elites, bosses, secret bosses, flawless wins, Nexus left, floors, heat bonus); each mode keeps a top-10 table on the device (Modes > High scores; the daily shows today's best).
- Studio: Curses and Duos tabs (forms, undo, duplicate, validation). Validators: tools/validate_content.py and src/content/validator.gd know both kinds and the new secret keys.
- Engine: src/adventure/run_extras.gd; AdventureRun (curse rules, duo bonus, run_mutators, new secret conditions, flawless/elite/boss counts), Progression.apply_run (heat bonus, partner XP, secret and heat records), Modes (score table), MapGenerator (hidden path). Content script: tools/run_extras_batch1.py. Sims: tools/simulate_adventure.gd takes curses=..., duo=... and secrets.
- No new art: curses, duos and secret stops reuse existing pictures and map icons. Tests: tests/suites/run_extras.gd.

## Weaker enemies: foe deck copies and the Enemy strength setting (2026-12-05, branch claude/project-thread-y61kqm)
- Thomas asked for enemy cards to be weaker, "like a power modifier". Two parts:
  - Settings > Gameplay > Enemy strength (settings "enemy_strength": much_weaker 70%, weaker 85% (default),
    printed 100%). It multiplies the enemy side's unit and champion stats and effect numbers on top of the Power Fantasy
    level (PowerFantasy.with_strength, Combat config "enemy_strength"); Nexus health and level-ups are untouched. It is
    frozen per battle like the Power Fantasy level (run.state.combat.enemy_strength, encounters in main.start_game).
    tools/simulate_adventure.gd takes enemy=weaker|0.85.
  - Foe deck copies: champion starting decks that enemies play and that average over the enemy deck line get an enemy
    copy (base:foe_starter_<name>, format "enemy", content/base/decks/enemy_decks.json), with strong cards swapped for
    weaker ones; enemy references point at the copy. tools/card_power_pass.py rebuilds the copies from their source
    decks on every run; card_curve.py also checks decks named under "enemy" keys. Play local and Simulation hide
    "enemy" decks unless "Show all decks" is on.
- Sims (88 champions, enemy=weaker plus foe decks; before = current main at Normal):
  Ashen Road L10 median 27 -> 42/60; Nightmare Ashen Road L30 all stars mean 6.1 -> 7.0/10 (14/20, the target);
  Nightmare Crown 5.4 -> 6.5/10.
- Tests: tests/suites/enemy_strength.gd.


## Battle juice: bolts, sparks, shatters, pops and big moments (2026-12-05, branch claude/project-thread-84sejp)
Thomas asked for the battle board to feel alive and thrilling, with whatever PoC and astralab.win have that we lacked. Studied astralab.win with Playwright (look only, nothing copied); everything is drawn in code (no pictures, no AI spend, no shaders).
- src/ui/battle_juice.gd: plan side is pure data (BattleJuice.extra adds steps to BattleFx.plan), play side is small self-drawing Controls freed when done.
- Attacks: a light streak behind each lunging attacker (gold for you, red for the enemy); sparks and a star flash where an attacker and its blocker meet (step "clash"). Dying units break into shards and embers (full effects).
- Spells: a comet bolt flies from the cast card to its target, coloured by what it does (fire for damage, green heal, gold buff, violet curse, ice Frostbite, yellow stun) and bursts on arrival.
- Pops: stat changes show a "+2|+1" chip with rising (or sinking) chevrons, and Health that comes with a buff no longer shows as healing; keywords gained pop over the unit with their icon and name; FROSTBITTEN, STUNNED and SILENCED pop with a ring.
- Big moments: DOUBLE KILL / TRIPLE KILL / RAMPAGE when several enemies fall in one move; COMBO xN beside your hand from your second card in a round; the finishing blow slows time (0.3x for 0.7 s), shakes the screen, flashes and shatters the loser's Nexus, and VICTORY/DEFEAT waits for it (BattleJuice.hold_banner); FLAWLESS when you win without your Nexus taking damage (Combat players[p]["nexus_lost"], counted in damage_nexus). In adventures that pays economy `flawless` gold (Normal 10, Fast 15; AdventureRun.finish_combat(..., flawless_gold); Studio > Rewards edits it).
- Low Nexus: at 5 or less (or a quarter of a bigger Nexus) the screen edges glow red and beat like a heart, faster as it nears zero (main._danger_edges, BattleJuice.danger). One draw of four gradient bands; reduced effects keep it still.
- Sound: hits, deaths, clashes and the finishing blow after the first one now sound when they land (BattleJuice.sound_times, more["sfx"]), not all at once.
- Nexus damage without its own strike (Overwhelm spill, Impact) now lands with the blows instead of before them.
- Settings: everything follows Battle effects (full/reduced/off), Reduce motion (= reduced: no bolts, shards, slow motion or punches), Screen shake and Bright flashes (no sparks or screen flash); the screen flash ignores the slow motion so it never lingers.
- Record: xvfb-run -a godot --path . --audio-driver Dummy -s tools/anim_frames.gd -- <dir> full juice (screenshot scenario "fx_juice", main.fx_demo_step 7-11).
- Tests: tests/suites/battle_juice.gd (6 tests). Fixed on the way: tweens that used an interval then set_parallel started at once; the new code chains instead.

## Studio walkthrough: three champions built with the studio alone (2026-12-05, branch claude/project-thread-9lw6o7)
Thomas asked for the studio to be tested by making three champions with nothing but the studio, and for every gap to be fixed.
- tools/studio_drive.gd plays the studio like a player: it presses buttons, types into boxes and picks from lists found by their
  visible labels (never the data model), takes screenshots, and plays battles with the AI choosing your moves. Steps are JSON
  (tools/studio_drive/*.json); a step marked `gap` reports a known gap, or "now works" once it can be done.
  `xvfb-run -a godot --path . --audio-driver Dummy -s tools/studio_drive.gd -- tools/studio_drive/tolliver.json,tools/studio_drive/ysmay.json,tools/studio_drive/quillon.json,tools/studio_drive/trials.json,tools/studio_drive/export.json <out dir>`
- The champions (original): Tolliver Brask (Iron Dominion, equipment: levels after equipping 3 times; Patchwork Buckler,
  Quartermaster's Pike, Supply Runner, item Oiled Straps), Ysmay Candlewright (Hollowfen, landmarks: two level-up paths,
  Lamplighter after 2 countdowns or Ashkeeper after 4 allies die; Vigil Lantern, Candle Shrine, Lantern Wisp, item Tallow Seal),
  Quillon Varr (Starweald, spells: counts omens, levels at 5, wins at Round End with 12; Read the Stars, Falling Omen (2 + omens
  damage), Star-Chart Acolyte with his own keyword Omen-Touched, item Gilded Quill). Each has a champion spell, six stars, a
  signature relic, level rewards and a starting deck, and each was playtested on the champion page and in its own Battles entry.
  Art is borrowed from the game's own pictures (zero AI spend). The walkthrough ends by exporting them as the pack
  "Studio Champions" and installing it on the Packs screen.
- Gaps found and fixed (tests in tests/suites/studio_gaps.gd): id pickers show names, your entries first (StudioScreen._option);
  unsaved items/powers/keywords are offered; new entries' ids follow their names while automatic (StudioModel.is_auto_id) and
  undo/redo keep the entry selected; renaming a champion renames and re-ids its parts (ChampionKit.rename_changes); a new
  champion opens on Overview; forms get a write-text button; card item rewards on any starting-deck card; the champion
  spell takes three targets and opens in the card editor; multi-line text boxes; compare shows its sign; readable spell targets;
  keyword chips by name; optional keyword settings start empty; NOT / any-of conditions are editable; a value builder (Count
  of / Counter x multiplier + bonus, Advanced JSON otherwise; StudioScreen.value_parts/value_join); pictures for any card
  (ChampionKit.set_card_picture, the gallery is shared); a Keywords tab (StudioModel.KINDS has "keywords"); Export as pack
  (StudioModel.export_as_pack renames custom: ids, carries pictures; PackManager.import_pack/export_pack carry `images`).

## Studio walkthrough, second pass: the four open gaps (2026-12-05, branch claude/project-thread-9lw6o7)
Thomas asked for every gap the walkthrough found to be built, so the four left open are done (tests in tests/suites/studio_gaps2.gd,
walkthrough steps updated: 595 steps, 0 failures, 0 gaps).
- Trigger changes fit the words (src/studio/rule_fit.gd, no UI): changing a trigger drops "that unit"/"that card" conditions the new
  trigger can't meet (inside NOT too), re-aims effects at "that unit" when the new trigger has none (me on a unit, else your
  strongest ally; nested effects and random choices included), and rewrites the card text (the whole generated sentence when the text
  holds it, else the old trigger's name). The studio shows a "Trigger changed" box listing each change and an "Aim at that unit" button
  for effects aimed at a group of allies when the new trigger names a unit. EVENT_UNIT/EVENT_CARD list which triggers name a unit or card.
- Pictures for relics, powers and card items, icons for keywords: entries take `"image": "images/<name>.png"` in their pack (validator,
  schema for items). CardDB registers them with ArtFolder.add_pack_picture as packs load, so ArtFolder.find / keyword_icon show them
  everywhere (drop-in art still wins). Studio: Game art / Keyword icons gallery (ChampionKit.picture_choices with kinds, PICTURE_POOLS)
  or a file; ChampionKit.set_entry_picture / save_entry_picture / clear_entry_picture (512 wide, keyword icons 128 png). The champion
  page's signature relic and star powers have the same row. Exported packs carry every kind's pictures.
- Find in long drop-downs: any drop-down with more than 20 choices gets a Find button (StudioScreen.open_search, search_matches: every
  word must match the name or id; Enter or a click picks). The driver has a `find` step.
- Rules text names your unsaved cards, items and keywords (Describe.extra_names, refreshed by the studio) instead of their ids.


## Guided tutorial adventure and the Codex (2026-12-05, branch claude/project-thread-edg35k)
- **Guided adventure** "The Proving Path" (tutorials.json `guided`; src/tutorial/tutorial.gd guided/guided_tip/guided_lesson/check_guided;
  main.start_guided_tutorial / skip_guided_tutorial). A five-stop run on its own inline map (played as a generated run, so it is not in
  the adventure list): Training Yard (mana, summoning, passing, the attack token, attacking), Mentor's Gift (powers), a fork between a
  shop and a healer, Shieldwall Drill (keywords, blocking, trades) and a boss, The Drillmaster (enemy effects, spells, Kael's level-up).
  You play Kael's starter deck whatever is unlocked. Battle stops are coached with lesson steps (the same tip panel as the lessons, plus
  Skip tutorial); a won battle completes any steps left. Map, reward, shop, healer, defeat and end screens show a GUIDE box at the top of
  the run panel (AdventureScreens._guide_box; tips keyed "<status>:<last stop>"). The run pays nothing (no XP, relics, quests, wins or
  adventure counts; main._apply_run_result) and only marks profile["tutorials"]["first_path"] when won. Replay it from Tutorial
  (featured panel above the lessons). A new profile gets a "New here?" Start/Skip offer on the main menu once (menus.wants_tutorial_offer,
  profile["tutorial_prompted"]).
- **Codex** (main menu CODEX; model src/content/codex.gd, screen src/ui/codex_screen.gd): tabs for cards, champions, keywords, relics,
  powers, bosses (every boss stop of every adventure, secret and mid-bosses marked) and regions. Search (every word must match name,
  rules, caption, region or keywords), pack chips, rarity chips and a region picker; the entry shows its picture, short rules, lore,
  "where to find it" and See also links (with Back). "Where" comes from one reverse index over champions, decks, cards, powers, relics,
  items, constellations, relic sets, adventure stops and the economy, so pack and studio content is covered with no extra data. Lore:
  a card's own flavor, a champion's description, else a stable line per card from content/base/codex/lore.json (regions, keywords,
  rarity pools for relics and powers, boss lines; all original text). New regions need a lore entry (a test checks every region).
- Main menu items are a little smaller (21 pt) so the extra CODEX row fits above the footer.
- Tests: tests/suites/guided_tutorial_codex.gd (data checks, the first-launch offer, a bot plays the whole guided run, Skip part-way,
  codex coverage of every entry incl. packs, where/lore rules, the screen's search/filters/links). Screens:
  `tools/screenshot.gd -- guided_offer|guided_map|guided_battle|guided_reward|codex|codex_boss|codex_keyword|codex_beyond`.
## Run recaps, run history, cosmetics, Take back and battle speed (2026-12-05, branch claude/project-thread-ecec2x)
Thomas approved the last three items of the coordinator's list: a recap after each run with a list of past runs, unlockable
cosmetics, and a safe undo plus a battle speed option.
- Run recap (src/progression/run_recap.gd, no UI, tested): main._on_battle_done sums up every adventure battle from the
  finished Combat into run.state["recap"]["battles"] (result, rounds, Nexus damage dealt and taken, biggest single hit,
  cards, spells, level-ups, enemies destroyed, plays per card by base id). Combat keeps players[p]["plays"] (_recap_play in
  _note_play) and players[p]["biggest_hit"] (damage_nexus). The results screen adds four tiles (damage dealt, biggest hit,
  cards played, enemies destroyed), "Best plays" (biggest hit, boss down, fastest win, onslaught, star card, level-ups,
  flawless, reaper; up to five) and "Powers picked" by rarity.
- Run history (src/progression/run_history.gd + src/ui/run_history_screen.gd, Battles > Runs): finished runs are added once in
  main._apply_run_result, abandoned runs (with at least one battle) in main.abandon_run. Saved per profile in
  "<profile>_runs.json", newest first, up to 60, with champion/result filters, totals and an open recap per run.
- Cosmetics (src/progression/cosmetics.gd + src/ui/cosmetics_screen.gd, Quests > Cosmetics): 8 card backs, 6 board themes and
  6 Nexus styles in assets/cosmetics/cosmetics.json, all drawn in code (no picture files, zero spend). Each is a default or
  unlocked by an existing achievement being done (claimed or not) or a Legend level. Worn items live in
  profile["cosmetics"]; CardWidget.back_style (every card back, sigils star/sun/moon/rune/leaf/wave/crown/eye, lattices
  diagonal/grid/rings/dots), main.board_look (back rows, lanes, centre line), HudWidgets.shape (planet/sun/crystal/ring on
  your Nexus). Hotseat keeps the classic table. Cosmetics.check validates the list against the quest ids (tested).
- Take back (src/ui/undo_guard.gd): adventures now offer a one-step Take back by default (setting "take_back"). Your move can
  be taken back only while only passes followed it and nothing hidden came out: the random stream, both decks and the enemy
  hand are unchanged (no draws, random picks or enemy plays). Mulligans never. It rebuilds from the seed like Undo, so it
  is deterministic; Redo plays it again. "Full undo in adventures" (the old undo_in_runs) still replaces it; free battles
  keep full undo.
- Battle speed (settings "battle_speed" 1x/2x/3x, the 1x button on the battle bar and Settings > Gameplay): multiplies
  BattleFx/BattleJuice tween speed (clamp raised to 8) and divides the pause between enemy moves. Battle effects and Reduce
  motion still decide what plays.
- Screenshot scenarios: cosmetics, cosmetics_battle, run_recap, run_history. Tests: tests/suites/run_stats_cosmetics_undo.gd.

## Release 0.34 playtest and fixes (2026-12-05, polish thread)
- tools/playtest.gd: a fixed playtest route through the real game in a SceneTree (real timers, paced enemy moves, battle animations), your side played by the Hard AI, a screenshot of each new screen: `xvfb-run -a godot --path . --audio-driver Dummy -s tools/playtest.gd -- [phone] [out=<dir>] [only=oldsave,tutorial,menus,codex,duo,beyond] [old=<folder of older saves>]`. Steps: the guided tutorial, every main screen, every Codex tab, a base adventure with two curses and a duo (reports boss loot), an adventure with a Worlds Beyond champion, and with old= an older version's saves (profile plus a run left mid-battle) resumed and played out. Ends with "playtest: N errors" (exit code).
- Fixed from it and the bug hunter: the battle top bar's title, chips and seed now sit in a clipped box (an enemy effect chip made the bar wider than a 1280 window, pushing the Pass column off screen); the Cadence "Next beat" chip only shows for decks with Cadence cards; main.missing_content builds derived card ids (cards with items) before calling them missing, so a saved run with a card item resumes after a restart; the studio drops a selection whose entry a reload took away (playtest of a bundled pack card, Menu, Studio).
- Android: phone pictures are now cards 256 px, relics/items 288, powers 224, quality 0.65 (main built a 108 MiB APK with the Worlds Beyond art; now 87 MiB).
- Tests: tests/suites/bug_sweep2.gd.

## Renamed to Realmsworn (2026-12-05, rename thread)
- Thomas asked to drop "Path of Champions" (Riot's mode name) from the game and the repository. He picked Realmsworn from three
  options checked against existing games. The name lives in src/game_info.gd (NAME, TAGLINE) and must match project.godot
  config/name + custom_user_dir_name and the export presets (tests/suites/game_name.gd).
- Player-visible: title screen and footer, window title, Windows Realmsworn.exe/.pck/.console.exe and realmsworn-<v>-windows.zip,
  Android app label and realmsworn-<v>-android.apk, HOW TO RUN.txt, README, ANDROID.md, MODDING_GUIDE, release workflow titles,
  bundled pack authors. Old release notes (docs/releases/0.31-0.34) keep their old title as history.
- Saves: user:// is now <data dir>/Realmsworn (Windows %APPDATA%\Realmsworn) via use_custom_user_dir. On start, main._ready copies
  the old <data dir>/Godot/app_userdata/Path of Champions - Offline Edition folder once (src/save/user_dir_migration.gd: skips if
  the new folder has profiles or the marker file, never overwrites, never deletes the old folder). Android keeps its app folder
  and package id com.pathofchampions.offline with the same debug key, so updates install over old builds with saves intact.
- Repository renamed by Thomas from coketom101/Path-Of-Champions to coketom101/Realmsworn (GitHub settings; cloud sessions get a 403 there); GitHub redirects old clone and web URLs. Releases: github.com/coketom101/Realmsworn/releases.

## Fewer "virus" warnings: release APK, Defender scan, provenance (2026-12-05, branch claude/project-thread-0td6lh)
- tools/android/build_apk.sh now exports a release APK (not debuggable; same certificate SHA-256 08:0F:27:...:28:CF
  as every earlier build, checked against 0.31, so it installs over old versions). APK_MODE=debug keeps the old
  build. Target SDK 36 already.
- tools/windows/defender_scan.ps1: Microsoft Defender scan with fresh signatures. Build Windows scans the game
  folder; release.yml scans the zip and APK on a Windows runner and stops publishing on a detection
  (allow_flagged=yes overrides), then adds SHA256SUMS.txt and a GitHub build-provenance attestation.
- docs/SECURITY_WARNINGS.md: what each warning means, how to report false positives, and the paid/account options
  (Microsoft Store free, Certum OSS certificate, Azure not open to UK individuals, Google developer verification).
- Checked locally: exported exe carries FileVersion 0.34.0.0, product/company names and the icon; neither exe is
  signed.
- Microsoft Store (Thomas's choice, 2026-12-05): tools/windows/msix/ (make_msix_layout.py, AppxManifest template,
  store_identity.json, build_msix.ps1) makes the Store upload and a test-signed copy; Build Windows and release.yml
  install the test copy on a Windows runner and run the smoke test through its app execution alias. Steps for
  Thomas in docs/MICROSOFT_STORE.md; store_identity.json waits for his Partner Center values.
- Store identity filled in (2026-12-05): tools/windows/msix/store_identity.json holds Thomas's Partner Center values
  (LastBitOfColaProductions.Realmsworn, Store ID 9NDJ8Z3NR4TS), so Build Windows and release.yml now also make the
  unsigned -store.msix for upload.

## Realmsworn logo (2026-12-05, branch claude/project-thread-gng3fd)
- Thomas picked direction B of three ("Realm Card"): a tilted gold-framed card over a second card, an R monogram
  under an arc of nine linked stars (the nine realms as a constellation), and the wordmark REALMSWORN in Cinzel
  Black with a large R and N. All drawn in SVG by tools/art/logo/make_logo.py (rendered with Playwright's
  Chromium via tools/art/logo/render.js); the only outside piece is the Cinzel font (OFL, already in assets/fonts).
  No AI art. Editable sources: tools/art/logo/source/*.svg.
- Game: assets/icon.png (window), assets/icon.ico (exe; 16-48 px use a simpler drawing), assets/logo/wordmark.png
  (main-menu title, MenuScreens._title_logo, text title if the picture is missing), assets/logo/android/*
  (launcher_icons main 192 + adaptive foreground/background/monochrome 432 in the Android preset),
  assets/logo/emblem_512.png + emblem_small_128.png (MSIX tiles, make_msix_layout.write_logos).
- Store artwork: `python tools/art/logo/make_logo.py --store <dir>` (box art, posters, 300x300 logo, emblem,
  wordmarks); delivered to the project files at store/logo/. Tests: tests/suites/logo.gd.

## Thomas's 0.34 playtest fixes (2026-12-05, branch claude/project-thread-mg2hjp)
- **Back to the map after a win**: a won adventure battle now carries on by itself to the rewards (and from there the map) once the victory has shown: the last animations (at most 3 s) plus `main.WIN_PAUSE` (2 s, shorter at 2x/3x battle speed). CONTINUE on the ring still goes on at once; `_on_battle_done` ignores a second call. Settings > Gameplay "Go on after a win" (`auto_continue`, default on) switches it off. Losses still wait for the player.
- **Auto pass on by default**: `auto_pass` is in SettingsModel.DEFAULTS (true) and main.auto_pass_on reads it through SettingsModel.value. Older saves had it off unless switched on and can't tell a deliberate off apart, so SettingsModel.migrate turns it on once (marker `auto_pass_default_on`); switching it off later sticks.
- **Dragging units into the lane**: dragging already worked (PR 45); tools/drag_check.gd now proves it with real mouse and finger events, including press-and-hold before moving (`xvfb-run -a godot --path . --audio-driver Dummy -s tools/drag_check.gd -- touch 1778x800 out.png hold`). To make it easier on a phone: a drop counts as "into the lanes" once the finger is above the top 35% of your back row (`DROP_SLACK`; the finger covers the card), the lane lights up while you drag and says what a drop does (attack, block, keep home), and the prompts say "drag units up". Attack with all and Select all stay as extras.
- **Finished run**: the results screen has a "< MAIN MENU" Back in its title bar (the Android back gesture finds it) and a "Choose another adventure" button beside "Back to main menu" (main.end_run_to_adventures).
- Tests: tests/suites/playtest_034_fixes.gd.

## Faster long lists and card pictures (2026-12-05, branch claude/project-thread-kft758)
- Thomas: "major lag when looking at all champions" (130 champions since Worlds Beyond). Measured with the new
  tools/list_perf.gd (headless CPU times per screen; `-- screens` sweeps every menu, studio and Codex tab).
- src/ui/lazy_list.gd: LazyList.slot(parent, size, build) puts a cheap placeholder in a list and builds the entry
  only when it scrolls within a screen of view; entries four screens away are freed again (they keep their height).
  The first 24 of a list build at once. Outside the scene tree (the test runner) there are no slots: slot() calls
  build with the list itself and returns null, so tests see the same nodes as before. (The runner does all its work
  in _initialize, where nothing queued for deletion is ever freed; it already holds about 9 GB on main by the end,
  and a slot node per list row pushed it past 16 GB and got it killed.)
  LazyList.build_all(root) builds everything (tools/studio_drive.gd does, to find entries by label).
  Used by: Champions roster, adventure champion choice, Cards library (on screen it now lists every card, not the
  first 400; off screen it still builds the first MAX_SHOWN = 400), studio entry lists, Play local deck tiles,
  achievements.
- Champions page: picking a champion keeps the roster where it was scrolled to.
- Card pictures (CardWidget.card_texture): a third size, "thumb" (224 px) for cards up to 112 px wide; on screen,
  thumbnails and small copies decode on worker threads (WorkerThreadPool) and the card redraws when its picture
  arrives; shrunk copies are saved in user://art_thumbs (JPEG, WebP when see-through) so later visits read a small
  file. Full-size previews decode on a thread too when on screen, so a hover preview can show a dark wash for a
  frame or two. Imported pictures (Android) are read back on the main thread once, then use their saved copy. A card keeps
  the texture it shows, which fixed a reload loop on Battles > Play local (over 8,000 decodes, frames of ~1.8 s,
  because more deck pictures were on the page than the cache held). StyleBoxes in card drawing are shared.
- Before/after (desktop CPU, headless; a phone is several times slower): Champions open 150 -> 55-75 ms, picking a
  champion 190 -> 40-60 ms, a search keystroke 175 -> 25-45 ms, frames while pictures load 70 -> 9 ms; Cards library
  open 755 -> 180 ms; studio Cards 738 -> 150 ms; Play local frames 1,850 -> 19 ms.
- Tests: tests/suites/list_speed.gd (build/free plan, lists outside the tree, growing slots, roster, thumbnails,
  saved copies, worker decode, a card keeping its picture); tests/suites/art_cache.gd updated for the new tier.
- How it was checked: the times above are headless runs on the cloud machine's CPU (no drawing), not a phone.
  tools/scroll_check.gd at 2400x1080 touch: 0 problems (its "local" step used to crash when another Battles tab was
  open, so Play local was skipped; main.screenshot_setup now sets the tab first). Finger drags (real touch events)
  on the roster build the champions they scroll to; the other lists share that code but were not dragged the same
  way. tools/studio_drive.gd: 596 steps, 0 failures. Not checked: a real phone or an Android build; the imported
  picture path there is covered by tests/suites/phone_art.gd only and was not timed.
- tools/game_perf.gd times start-up, a bot battle through the real UI and the adventure map. First numbers (same
  headless measure): start-up 1.4-1.7 s (content load about 360 ms, the rest mostly script loading), a battle move
  with its redraw 14-17 ms median and up to 190 ms, map screens 30-90 ms to open. Not acted on in this change.

## Full-art cards in the battle lanes (2026-12-05, thread "Show full art on attacking units")
Thomas asked (with a Legends of Runeterra screenshot as a layout reference) for units that attack or block to show
their full art with every detail and keyword icon, while the units waiting on the board stay small. Our own frame
and icons; nothing copied.
- Back rows: units are small cards now (main.BOARD_CARD 112x116, was a 148x126 landscape tile): picture, name, Power
  and Health on the edge facing the centre line, three keyword icons then +n. The back-row band is 128 high (was 148)
  and each lane band 160 (was 140), so the table is the same height as before.
- Battle lanes: a unit that steps in becomes a wide full-art card (main.LANE_CARD 240x148; main._tile_info(..., lane)
  sets info.full_art, CardWidget.wide). The picture fills most of it, with the name over a light veil, big stats on
  the centre-line edge and a strip with every keyword, status (new drawn icons for Frostbitten, Stunned, Silenced),
  item and buff on the far edge; icons shrink down to ICON_SIZE_MIN before any is hidden. Its own trim: corner
  brackets and side studs (gold flourishes for champions). Champions show a gold pip per level gained under their
  crest (main.champion_level walks the level_up / level_paths chains, so final forms are 3).
- Many fighters: lane_card_size keeps the height and narrows the cards (six pairs still fit at 1280 and on phones);
  long names shrink a little before they are cut.
- Setting "Rules text on fighting units" (Settings > Gameplay, lane_text, off by default) lays two lines of rules
  text over the lane card's picture; hover / long press still shows the whole card.
- Picture cut: card art is portrait, so CardWidget.art_focus picks the landscape band with the most to see (row
  scores on a 32 px copy: detail, colour away from the picture's edges, centre-weighted, pulled towards the top where
  heads are). Worked out once per picture from the copy made while decoding (also on the worker threads from PR 99),
  so it works for new themed art and for players' own pictures with no data files. Lane cards use the "small" picture
  copy (art_width), so stepping into the lane never decodes a full-size picture.
- Battle effects: death ghosts and level-up flips are drawn as the tile the unit was (small or wide, judged by shape
  so a hover scale does not matter); keyword looks scale with the tile's shorter side; the fight preview marks
  (skull, damage, buffs) sit side by side over the top of a wide card. Checked with tools/anim_frames.gd (fight,
  level_up) at full effects.
- Tests: tests/suites/full_art_lane.gd (small vs wide cards, sizes for 1-6 pairs, all icons fit, statuses as icons,
  champion levels, ghosts, the picture cut on synthetic and real art, long names, the setting); keyword_fx.gd's
  landscape check now looks at the lane card.
- Look at it: xvfb-run -a godot --path . --audio-driver Dummy -s tools/lane_shot.gd -- out.png [W H] [touch]
  [mix|six|block] [text]. Screenshots for Thomas: /mnt/project-files/screenshots/full-art-lanes/.

## Start-up and battle speed sweep (2026-12-05, branch claude/project-thread-kft758, second PR)
- Thomas: "Can you do sweep optimisation throughout the game". Profiled with tools/game_perf.gd and
  tools/list_perf.gd (headless desktop CPU), then fixed the biggest costs found:
- Battle redraws (main._refresh rebuilds the whole table on every move): the old screen used to be kept for the
  animations by moving every one of its nodes to another parent, which made each node leave and re-enter the tree
  (about a third of each redraw). main._swap_screen_root now hands the old screen_root itself over as the stale
  layer (z 30, mouse_behavior_recursive disabled) and puts a fresh MarginContainer with the same margins in its place.
- Symbols font: texts holding a character the fonts lack (the ◆ between a card's keywords, ★, ⚔ on "Attack with
  all") made Godot search the device's system fonts every time the text was measured, about 1 ms each (the attack
  lane hint alone cost 10-20 ms per redraw). assets/fonts/DejaVuSans.ttf (DejaVu/Bitstream Vera licence,
  assets/fonts/DejaVu-LICENSE.txt, named on the Credits screen) is the fallback of the display font and of the
  engine's text font (UITheme.symbols, UITheme._with_symbols in UITheme.build). Symbols also look the same on
  every device now.
- Cards redrew 30 times a second while still: Godot switches processing on when a node with _process enters the
  tree, so card backs, hand cards and still tiles all redrew. CardWidget._ready now sets processing from the
  card's keyword looks (only moving looks animate). Card draws in a test battle: 4,400 -> 1,100.
- Start-up ("Start-up"): main.gd and menu_screens.gd load the studio, sandbox, packs, Cards, Codex, settings,
  tournament, simulation, history, cosmetics and cache screens and the smoke test with load() when first opened
  instead of preload (constants STUDIO_SCREEN etc.; main._smoke_test_wanted checks the switch without loading the
  smoke test). main.base_db (base content only, for the studio) is built on first use instead of reading the base
  pack twice on every content reload.
- Quests and the menu's quest count: Goals.batch(f) counts stats shared by many achievements once (every
  champion's stars, the best level), Goals.achievements(group) keeps its sorted list until the quest list is
  rebuilt, can_claim checks visibility before progress, and Progression.constellations_for uses an index by
  champion (it walked every constellation for each champion). The Quests sort computes each key once.
- Cards library: CardLibrary.all_ids makes each sort key once and keeps the order; the Cards screen keeps its
  library while the content stays the same (a search keystroke no longer re-sorts every card).
- Codex: tab counts no longer build every tab (Codex.count), keyword cards come from one index, and the reverse
  index checks repeats with a key set instead of comparing with every earlier source.
- Battle lab: the three add-a-card/power lists per side (over a thousand entries each) fill when first opened
  (popup about_to_popup; meta "fill" for tools; tools/monkey.gd calls it).
- Before -> after (desktop CPU, headless): start-up scripts + content about 1.9 -> 1.4 s; one battle move with
  its redraw median 15 -> 11-12 ms, frames over 33 ms in a bot battle 17-25 -> 6-10 of ~700; main menu 70-80 ->
  30 ms; Battle lab 230 -> 100 ms; Quests 230 -> 100 ms; Cards library 240 -> 175 ms; first Codex visit
  850 -> 380 ms. Still not timed on a phone.
- Tests: tests/suites/game_speed.gd (each shortcut against the slow way: Codex counts and indexes, card order,
  constellation index, claimable quests, symbols font, still cards, lazy screens, the screen swap, base content on
  demand, Battle lab lists).

## Release 0.35, the first as Realmsworn (2026-12-05, polish thread)
- Version 0.35 (main.VERSION + project.godot), notes in docs/releases/0.35.md: everything since 0.34 (PRs 90-102: rename
  and logo, install-warning work and the Store package, Thomas's playtest fixes, faster lists, the privacy policy,
  full-art lane cards, themed AI art, the speed sweep).
- Release checks on the finished main: 27,015 checks, 0 failures (the count fell from 28,388 because the themed art PR
  replaced the per-picture museum credit checks); validator and pytest pass; tools/playtest.gd at PC and phone (with a
  0.33 save) 0 errors; tools/studio_drive.gd 596 steps, 0 failures; tools/monkey.gd 2,000 steps on PC and phone, 0 errors.
- Android: the themed art made a 98 MB APK (AI pictures hold more detail than the museum ones, and 360 star power
  icons are new), so tools/android/stage_project.py MOBILE_WIDTH is now cards 240 (the width of a full-art lane card),
  relics 256, powers 176: 92.8 MB (88.5 MiB).

## Region music (2026-12-05, thread "Find royalty-free music for each region")
- Thomas asked for royalty-free music fitting each region. 25 new CC0 tracks from OpenGameArt (licence checked on each page): a map track for every base region and every Worlds Beyond set, and a battle track for 12 of them; five older tracks now name their region too (Hollowfen, Saltspire, Iron Dominion, The Gilded Necropolis). Credits in assets/music/CREDITS.md and the in-game Credits screen.
- Built by tools/music/region_music.py (download, -16 LUFS, Ogg Vorbis q0 stereo) into assets/music/regions and content/base/music/regions.json.
- Engine: track field `region_slots` (map/battle, default map; validator + validate_content.py). MusicLibrary.track_for plays a region's battle track on every other normal battle there (bosses keep the boss pools); outside adventures main.music_request passes the enemy champion's region (main._battle_region), so Play local, tournaments and sims against Worlds Beyond champions get their set's music.
- APK size: tools/android/stage_project.py re-encodes all music to mono 32 kbps Vorbis for phones (53 tracks: 39.8 MB -> 20.5 MB, against 22 MB of phone music in 0.35), so the APK gets a little smaller despite the new tracks. The Android workflows install ffmpeg; without it the stage stops (PHONE_MUSIC=keep skips).
- Tests: tests/suites/region_music.gd, tests/test_content.py (every region has map music; repo music limit now 45 MB), tests/test_android.py (phone music is mono and smaller).
- Listening page for Thomas: https://claude.ai/artifact/Fa7CCcW5n6KoQktv6Kpbxi (Keep/Swap per track). Picks were made from titles, tags and descriptions, not by ear.

## Full screen on PC, a map you can drag, and the shop's Leave button (2026-12-05, polish thread)
- Thomas: "can we make the pc version full screen as well". The window mode default is now "borderless" (full screen;
  SettingsModel.DEFAULTS). main.window_mode(settings) only uses that default for the real game (main.owns_window: the
  game's scene is the tree's current scene), so tools and tests that host the game keep their own window; Godot's
  --windowed / --resolution switches also keep a window. F11 and Alt+Enter switch between full screen and a window
  (main._input, toggle_fullscreen; saved like the Settings choice). Old saves: SettingsModel.migrate moves a save that
  says "window" without a chosen window size to the new default once (marker fullscreen_default_on); a save with a
  chosen window size keeps its window, and full screen choices are untouched.
- Screen shapes: the project's stretch kept 1280x800 with black bars. SettingsModel.desktop_fit / desktop_layout now
  decide the layout for the window's shape and main.fit_window_shape applies it when the window changes size or mode:
  16:10 and wider screens are filled edge to edge by a wider layout (1422x800 on 16:9, about 1900x800 on 21:9, like
  phones), wider than 1920 layout pixels keeps bars at the sides, and 4:3 / 5:4 keep 1280x800 with bars above and
  below (the battle table has a fixed height). A battle is laid out again when the layout width changes.
- Thomas: "can we navigate around the map using your mouse or finger" and "we are not locked to the position we
  currently are on the map". src/ui/map_pan.gd (MapPan) replaces the map's ScrollContainer: drag with the left, middle
  or right mouse button or a finger to move the map (a press that moves under 10 px still taps the stop; a drag cancels
  the press), mouse wheel, two-finger pinch or trackpad gestures zoom (0.5x to 1.6x, kept in main.map_zoom). The map
  opens centred on "you are here" (the middle of your stop and the stops open next), starts where the last map was and
  glides over after each stop (main.map_last; no glide with reduced motion), and a BACK TO ME button appears in the
  corner once you have moved the map away.
- Thomas: "the leave button disappears" in the shop. Two causes, both layout: every different card in the deck adds a
  removal chip, so buying cards grew that list until it pushed Leave shop off the bottom (about 30 different cards on a
  phone, 40 on PC); and six wares with a two-version upgrade among them were wider than the column at 1280, which
  pushed the run panel and the Leave button off the right edge. The wares (now a wrapping flow) and the removal list
  share one scroll list (ShopScroll) and Leave shop is pinned under it.
- Tools: tools/window_check.gd (the real game as current scene: layout at 16:9, 21:9, 16:10 and 4:3 with screenshots,
  F11, then real mouse or touch input on the map: drag does not enter a stop, wheel zooms, a short press enters) and
  tools/shop_check.gd (Leave shop stays on screen while 40 different cards are added; PC and phone sizes).
- Tests: tests/suites/fullscreen_map_pan.gd (defaults and migration, screen shapes, keys, pan/zoom/drag/pinch rules,
  follow and Back to me, the shop's structure); settings.gd and astral_screens.gd updated.

## Champion in hand from level 15 (polish thread, 2026-12-05)
- Thomas asked to check "the power that starts you off with a champion in hand" on the levels. Found: no level gave
  it. It only existed as a star power (drawn at Game Start), for 59 of the 130 champions: 39 base champions at 5
  stars and one at 3, the three Astralab champions, 16 Expansion 1 champions at 5 stars and one at 3. All 60 Worlds
  Beyond champions and ten Expansion 1 champions (Gilda, Peregrine, Agathe, Dorrit, Wenna, Corisande, Tessaly, Sabine,
  Kesh, Almer) never got it.
- Now a level reward: the default level track (base:default_levels, used by every bundled champion and by studio
  champions) gives the power Champion's Call (base:power_champions_call, content/base/powers/level_powers.json) at
  level 15 (Thomas chose level 15 over level 5 on a decision card, so the power jump comes later). At the start of round 1 it draws a champion from your deck unless one is already in your hand, so it adds
  nothing on top of a star power that already drew one (no second copy at 5 stars) and never draws again later.
- Engine: draw takes "unless_in_hand" (with "champion": true the draw is skipped while a champion is in hand).
- Tests: tests/suites/champion_in_hand.gd (draws the champion, no second copy, once per battle, every bundled
  champion gets it at level 15 and it works with its own starting deck, the level screen names it).
- Balance (tools/simulate_adventure.gd, level 10, 0 stars, enemy=weaker, 12 runs per champion, with the reward against
  without): Frostmere Crossing 73% -> 72% (39 champions), Crown of Ash 64% -> 71% (130), The Blood Pits 47% -> 50%
  (130). A few points, no enemy tuning. One icon was generated for the power (4 cents, in the spend log).

## Shop wares fit one page (polish thread, 2026-12-05)
- Thomas sent a 0.35 phone screenshot: a shop with eight wares (four cards, two powers, an item, a two-version
  upgrade) ran off the right edge of the screen and took Leave shop with it. PR 105 had made the wares wrap; he asked
  for everything on one page.
- AdventureScreens._fit_wares builds the shelf as one row and measures the row's own minimum size: full size if it
  fits, else the largest size between 1 and WARE_SCALE_MIN (0.55) that fits ware_room() (width of the shelf, and the
  page height left after the title bar, one row of removal chips and Leave shop). Cards, version cards, item icons,
  gaps and price chips (coin and number only when small) all follow the size. If the wares would be smaller than
  0.85 the run panel is put away and the shelf takes its width (not in the guided adventure, whose coach lives
  there). A shelf too full even at the smallest size wraps.
- Removal chips now pop up the card itself on hover or long press (they used to write to the run panel's Details).
- Measured sizes: Thomas's shop at his screen (1433x800 layout) 0.87; nine wares 0.76 there and 0.66 at 1280x800; the
  usual six wares 1.0 at 1280 and on a 20:9 phone.
- Godot notes: a wrapping Label reports one word per line until it has a width, and Label.set_autowrap_mode does not
  refresh the cached minimum size, so _settle_labels gives labels their column width and calls
  update_minimum_size() before the row is measured.
- tools/shop_check.gd takes wares=C,P,I,U and checks that every ware is on the page without scrolling; tests in
  tests/suites/fullscreen_map_pan.gd (test_shop_wares_fit_one_page).


## Unique star powers for every champion (2026-12-05, thread "Make every champion's star powers unique")
Thomas, playing Takumi: his 6-star only made another Training Frame, which his 1-/3-star and his own levelled card already make, so his hand filled with copies. He asked for every champion's stars to feel unique and powerful.
- `tools/star_audit.py` (in CI through tests/test_star_audit.py) checks every champion in every pack: no two stars create the same card (a 3-star replacing the 1-star is fine), no star makes a card every round that the champion's own forms already make, no 4-/6-star that only adds a head-start counter, and no 6-star that is one small effect. `--warnings` also lists repeated summons/effects. 0 errors now (was 120+).
- `tools/star_uniqueness_pass.py` rewrites about 180 star powers by id (and their constellation node names): all six Worlds Beyond sets, Expansion 1's pipeline-3 champions and the base/Expansion 1 repeats (Anselm, Hollis, Liesl, Orla, Tamsin, Juniper, Severine, Wynn, Skarn, Dagny, Specimen V), plus Malachar's 4-star (mirrored in tools/balance_astralab.py). Every 2-star now includes "Game Start: Gain 1 mana gem" (Worlds Beyond and Expansion 1 lacked it). 4-stars bend the champion's mechanic, 6-stars are capstones (Takumi's Full Squadron, Nebkhet's City of Stone, Hekau's Turned to Stone, Teremun's Debts Come Due, Rin's Endgame...).
- Engine: Combat broadcasts ally_kills with the killed card; new counts `attackers` (your units in the current attack) and `enemy_hand` (size only).
- Tests: tests/suites/star_uniqueness.gd (15 tests), six_star.gd follows the new Orla/Hollis/Skarn/Anselm stars.
- Sims (Nightmare Ashen Road, level 30, all stars, enemy weaker, 10 runs each, before -> after): base 384 -> 384 of 400 (unchanged), Expansion 1 172 -> 211 of 270, Worlds Beyond 138 -> 353 of 600 (median 1 -> 6.5 of 10), Astralab 17 -> 18 of 30. Abaket re-checked at 30 runs: 9 -> 19.

## Enemy blocks and picking a Challenger's target (2026-12-05, thread "Fix enemy blocking and Challenger")
Thomas (0.35 playtest): "the enemy does not block" and "no way to pick who my Challenger challenges".
- Why the enemy seemed never to block: the Easy AI (the default) skipped every block on a third of its decisions
  (its deterministic slip returned no blocks), and with Auto pass on the fight resolved in the same moment the
  enemy declared its blocks, so a block never stood on screen. Measured over every base champion's adventure with
  the player attacking with everything (Story, enemies weaker): Easy blocked in 52% of the attacks it could block,
  57% of those where a blocker survives; now 68% and 94%. Normal is unchanged. Player win rates did not move
  (80/80 Story, 61 vs 62 of 80 at Normal power), so the game is as beatable as before.
- AIPlayer: an Easy slip on defence now takes the "safe" block plan (only blocks its blocker survives) instead of
  none. main.gd: when the enemy has blocked and Auto pass would resolve the fight at once, the blockers stand in the
  lanes for BLOCK_PAUSE (0.9 s / battle speed) first (block_pause_due, _after_block_pause; not with effects off,
  Skip or outside the scene tree).
- Challenger: a unit that can pull an enemy in (Challenger, or any unit against a Vulnerable enemy; never a Titanic
  one: main.can_pull / challenge_targets) stays picked after you drop or tap it into the attack, with a prompt, the
  targeting arrow and the pullable enemies marked; tap an enemy to challenge it (tap it again to let it go). Tapping
  an attacker that is not picked picks it again instead of removing it (a second tap removes it). While you drag
  it, the enemies it can challenge glow red and the lane says "or on a glowing enemy to challenge it"; dropping on
  an enemy still challenges it. The open place across from it says "Tap here to challenge an enemy" and picks it.
- Tests: tests/suites/enemy_blocks_challenge.gd; tools/drag_check.gd now also drags a Challenger and taps/drops onto
  enemies with real mouse and touch events (0 failures, mouse and touch, 1280x800 and 1778x800).
## The Astralab court: 15 champions for the Torment, Eternal Light and Revelation packs (2026-12-05)
- Thomas asked for five new champions per Astralab pack at the same power level, each with a unique playstyle on the
  pack's theme and no clones. tools/astralab_court.py writes `content/packs/astra_*/<kind>/court.json`: Sorrowyn,
  Casimir, Ysgarde, Grizelda, Brask (Torment); Celestine, Aldwin, Mirabel, Seraphine, Halvard (Eternal Light); Ilyth,
  Azrakel, Vaeth, Thessilune, Morvath (Revelation). Design notes: docs/designs/astralab_court.md.
- Engine words (EFFECT_ENGINE.md "The Astralab court"): enemy discards, borrowing units until Round End, follower
  targets, nexus_damaged / nexus_overheals events, Hex cards planted in the enemy deck, execute, Barrier-break triggers,
  swap_stats, without_keyword / count_as, hand_growth keywords. Tests: tests/suites/court_engine.gd.
- Star powers follow Thomas's 16:42 feedback: six different stars per champion, 3-star replaces the 1-star, 6-star is a
  capstone; tools/star_audit.py finds no errors.
- Themed art for all 15 (182 pictures, $7.01, ledger /mnt/project-files/art/openai_run/court_ledger.jsonl).
- tools/export_astralab.py builds updated .astrapack files for astralab.win (Torment v5, Eternal Light v3,
  Revelation v4) with a ready-made deck per champion; copies in /mnt/project-files/astralab/.
- Sims (Nightmare Ashen Road, level 30, all stars + signature relic, 30 runs, after PR 106's level-15 Champion's Call):
  Sorrowyn 30, Casimir 30, Grizelda 30, Ysgarde 26, Brask 21 (lifted from 10: sturdier forms, level-ups 2/7, 6-star
  executes at 3); Celestine 29, Seraphine 29, Aldwin 28, Halvard 17, Mirabel 17; Thessilune 28, Vaeth 23, Ilyth 19,
  Azrakel 16, Morvath 16 (both lifted: +1 Health per form, easier level-ups). Pack originals: Malachar 18, Aurelian 18.
- astralab.win Simulation (Normal bots, 20 games each vs the core deck Executioners): every deck plays full games with
  no errors; 14 of 15 win 8-20 games. Ilyth won 1: Astralab's bot never casts Hatch or the Star-Seed spell.

## Release 0.37 (polish thread, 2026-12-05)
- Thomas asked for the finished work to be merged and published soon: the Astralab court (PR 109), unique star powers
  (PR 108) and enemy blocking + Challenger targets (PR 107) on top of 0.36. Version 0.37, notes in
  docs/releases/0.37.md.
- Checks on the combined main: 28,105 checks, 0 failures; playtest route at PC and phone sizes, studio walkthrough
  (596 steps) and the bug hunter (2,000 steps each on PC and phone) with 0 errors.
- The APK is about 95 MB (CI artifact 93.1 MB before the release build): 182 new pictures added about 3 MB. The
  next art batch needs a cut first (smaller phone pictures are at their limit: split art out or drop a tier).

## Champion page and relic picker usability pass (2026-12-05)
- Thomas (playing on Android): champion pages didn't explain keywords or the gameplan, too much was text, and relics
  couldn't be read before picking one from the drop-down list.
- New default Champions tab "Gameplan" (src/content/champion_guide.gd, built from data so every champion, pack and
  studio champion gets one): how it wins (playstyle), themes, how each form levels up, skill level, signature relic;
  the keywords its forms and starting deck use, each with its icon, rules text and how many starting cards use it
  (champion keywords first); every champion form as a card; the starting deck at a glance (units, spells, avg cost).
- Icons drawn in code (src/ui/stat_icon.gd, no picture files): the hero area's "Adventure bonuses" sentence and the
  fragment count are icon chips with hover/long-press explanations; level rewards show the relic, item or card
  picture they give (else a symbol); relic sets show a gem icon with each bonus on its own line.
- Relic slots: the drop-downs are gone. Each slot shows the relic's picture, name and full text with Change/Remove;
  "Choose relic" opens a picker of picture tiles under the slots (rarity frames, legendary first). Tapping (or
  hovering on PC) a tile shows its full effect, rarity, set bonus and an "Equip in slot N" button; nothing equips by
  just looking. The page keeps its scroll place and scrolls to the picker. The inventory lists relics with pictures.
- The adventure champion choice's hover/long-press now adds playstyle, level-up steps and keywords
  (menus.champion_summary).
- Screenshot scenarios: champion_gameplan, relic_picker, level_rewards (tools/size_shot.gd ... 2400 1080 touch).
  Tests: tests/suites/champion_clarity.gd. Marks tab untouched (the Marks thread owns it).

## A Champion Mark of its own for every champion (2026-12-05, thread "Give every champion a unique Mark")
Thomas: "make each mark unique to all champions to give different play styles". Until now every champion chose from the same 12 shared marks.
- `tools/champion_marks.py` gives all 145 champions (base, Astralab, Worlds Beyond, Expansion 1) a Mark of their own that leans into their game plan (Veyra rewards allies that survive damage, Idris mills two cards every Round End, Linnet leaves Cursed Dolls on the enemy side, Almer's Wheel freezes the enemy board when it turns to Winter...). It writes `<pack>/marks/champion_marks.json` and `<pack>/powers/champion_marks.json` (powers with archetype/kind "mark", never offered in adventures). `--check` (tests/test_champion_marks.py, CI) fails when a champion has no mark or more than one, or two marks share a name, rules text, flavour or abilities, or the JSON is out of date.
- Rules (src/progression/marks.gd): a champion mark (`"champion": id`) binds only to its own champion, costs 200 stardust + 50 gemstones (was 300 + 80 for a shared one) and opens at 3 stars. The old shared marks are no longer sold; saves that bought one keep it and can still bind it (listed under the champion's own mark). Packs can now ship marks (CardDB.USER_KINDS, validator `_mark`).
- Marks tab (menu_screens._marks_tab): the champion's own mark first, with a round seal cut from the champion's painting (src/ui/mark_medallion.gd), its rules text, flavour line and state. Screenshot: `xvfb-run -a godot --path . --audio-driver Dummy -s tools/systems_shots.gd -- marks out.png`.
- Balance: `tools/mark_sim.gd` plays each champion's starting deck against the 43 battles of five base adventures with and without its mark (same seeds) and counts how often each ability fired. 40 battles each way: 68.6% -> 74.1% wins on average (+5.5 points), no engine errors, every mark fired. Report: docs/balance/champion_marks_sim.md. Then 12 outliers were retuned and re-simmed at 60 battles: Rin (+32 -> +23, Elusive/Promote on the weakest ally), Ebba (+32 -> +17, recruits 1), marks that rarely fired (Mae, Wren, Koharu, Hosea, Orrin, Dagny) now fire every battle, and draw-based marks that dipped (Hollis, Quenna, Almer, Ixa) now give stats instead (all 0 to +8 now).
- Tests: tests/suites/champion_marks.gd (every champion's mark loads and plays a bot battle without engine errors, most fire; Veyra, Kessa, Teremun, Linnet and Lio checked effect by effect), tests/suites/marks.gd follows the new rules.

## Screens that fit: hidden buttons, hidden text, scrolling (2026-12-05, polish thread)
Thomas (0.37, Android): "Still have the error with shops getting rid of the Leave button", then "do a sweep through the
game and identify and fix any text that is hidden or scroll bars not working correctly; there have been times where I
can not see details such as rewards".
- Cause of the missing Leave button: the run panel listed every power and relic of the run as plain wrapped labels.
  With a dozen or more, the panel asked for more height than the screen has, the whole page grew past the bottom of
  the screen, and whatever sat at the bottom went with it: Leave shop, Reroll and Skip, the end-of-run buttons, and
  the lower part of every scroll list (which could then never be scrolled into view). The 0.36 shop work only looked
  at a long deck and wide wares, with a run that owned two powers.
- Run panel (AdventureScreens._build_sidebar): the Details text has its own box (DetailScroll: 96 px, grows with its
  text to 230 px and never shrinks back while the screen is up, so the lists under it do not jump under a scrolling
  finger); duo, curses, powers, relics and the deck share one scroll list under it (RunScroll > RunList). The panel's
  height no longer depends on what the run owns.
- Every adventure page (_layout): PageSide = PageScroll (the page's column, PageColumn) + PageFooter. A page that is
  still taller or wider than its room scrolls as a whole instead of leaving the screen. Ways out go in
  `page_footer()` (Leave shop, the end-of-run buttons): outside every scroll list.
- Rewards fit the page like the shop's wares: `_fit_row(build, room, least_scale)` is the shared fitter;
  `_build_reward_row` draws cards, powers, relics, items, upgrades and support champions at a scale
  (reward_scale, REWARD_SCALE_MIN 0.6; `reward_room()`). Three support champions were 34 px too tall for a phone's
  page and three two-version upgrades a few pixels too wide. The rooms use the run panel's real width
  (`run_panel_room()`, wider than 270 on phones) and leave out the shop list's scroll bar.
- End of a run: Rewards come right after "The run" numbers, before Best plays and Powers picked (a long run's powers
  filled more than a page above them).
- Phones: the Details box says "Hold a finger on anything to see its details."
- Studio: the editor form scrolls sideways when a row is wider than its room (EditorScroll; before, the widest row set
  the screen's width and pushed the right-hand side off a 1280 window and off phones); the long picture line and the
  Nightmare check box wrap; list rows end in "..." with the whole name as tooltip. Play local: long deck names are
  written smaller to fit their tile. Battle title: the full name on hover/hold when squeezed.
- Finger scrolling (TouchInput.scroll_candidates): a drag that starts on the typing part of a number box, or on a text
  box whose text fits (text_scrolls), scrolls the list under it; the arrows of a number box and a long text keep
  their own drags. The studio's reward tables and the sandbox set-up are mostly number boxes.
- Tools: `tools/scroll_check.gd` is the sweep. New reports TEXT (words that do not fit their label, button or card),
  CLIP, WIDE and OVER (a page or the whole screen needs more room than it has, with the chain of controls that makes
  it so); `heavy` adds 23 late-run adventure screens (about 20 powers and relics, a 60-card deck, four-choice
  rewards, full shop, trader, healer, removal, events, defeat, the end of a run); `shots=<dir>` saves each screen.
  `tools/shop_check.gd` takes `powers=N` and now uses the shop with real input: taps that buy a card, a power and an
  upgrade, a drag that scrolls the page, a tap that removes a card, a held finger on a ware and a tap on Leave shop,
  looking for the button after every step.
- Checked: scroll_check on all 77 scenarios plus the 23 heavy ones at 1433x800 and 1778x800 touch, 1280x800 touch,
  and 1280x800, 1422x800 mouse: 0 problems. shop_check: 0 failures at six sizes with 0, 14 and 25 extra powers.
  Tests: tests/suites/page_fits.gd.

## Release 0.38 (polish thread, 2026-12-05)
Holds the screens-that-fit work above, the Champions page (PR 111) and the unique Champion Marks (PR 112). Notes in
docs/releases/0.38.md. Thomas asked for it to go out as soon as the shop fix and the sweep were done.


## PoC look and feel, part 1: the battle table (2026-12-06, thread "Match the Path of Champions look and feel")
Thomas asked for the UI and game feel to match Legends of Runeterra: Path of Champions as closely as possible
(layout, flow, pacing and feedback; our own art, frames, icons and text). The gap list (17 items, ordered by
impact) is in docs/designs/poc_feel_gap_list.md. This first part is the battle table:
- The row of ten buttons across the top is gone. A drawn gear in the top-left corner (src/ui/battle_menu.gd,
  "BattleMenuButton") opens a panel ("BattleMenu") with Resume, Save & quit / Main menu, Restart, Redo, Battle log,
  Enemy pace, Animations and Sound. The gear carries the "back" meta, so the Android back gesture opens the menu, and
  Resume carries it while the menu is open. Take back / Undo is a round icon beside the gear; Skip (only while there
  is something to skip) and the battle speed chip ("BattleSpeed") sit at the top right. The seed shows only in the
  sandbox. main.toggle_battle_menu / battle_menu_open; a new battle starts with the menu closed.
- Each name plate (SidePlate0/1) sits against its own Nexus: ENEMY right above the enemy's, YOU right below yours,
  with a gold "ATTACK" mark by the side that holds the attack token. Your deck moved to the bottom right, under your
  mana (the enemy's stays top right); the secondary buttons under the ring sit side by side to make room.
- The board rows are table surface (src/ui/table_surface.gd): they fade out at their ends and carry a soft glowing
  edge, in the owner's colour, on the side facing the centre line. No more framed boxes or "YOUR BOARD" words.
- The hand fans from the bottom edge (deeper with more cards, cards overlap a little, the hovered one comes to the
  front); the enemy's card backs fan the other way.
- The turn button has a colour per kind of move (PassRing.tone): blue Pass, violet End round, orange Attack/Fight,
  teal Block, gold Keep/Continue, dull red ENEMY TURN (was WAIT).
- Screenshot scenario "battle_menu". Tests: tests/suites/poc_battle_layout.gd.

## PoC look and feel, part 2: keyword moments (2026-12-06, thread "Match the Path of Champions look and feel")
Thomas asked for combat animations that make keyword interactions and the game feel strong. Until now a keyword
only showed a small tag when a unit gained it; nothing showed when it did its job in a fight.
- src/ui/keyword_moments.gd: `extra()` (pure data, tested) adds steps {"anim": "kw", "what"} to BattleFx.plan from the
  strikes and the before/after snapshots; `play_step()` draws them; `sound_times()` schedules their sounds.
  Barrier bursts (dome cracks, shards, "BLOCKED"), SpellShield (rune dome, "SPELL BLOCKED"), Tough (clang badge
  "-1"), Formidable, Quick Attack (speed lines as it charges in first), Double Attack (crossed slash on the second
  blow, "DOUBLE STRIKE"), Overwhelm (a spear of force from the blocker into the Nexus), Lifesteal (red motes
  streaming home into its owner's Nexus), Impact (shockwave rings on the Nexus), Fury (roar ring and swell on a
  kill), Regeneration (green rise at Round Start), Deathless (gold ring, "DEATHLESS"), Frostbite (ice creeping in
  from the corners), Stun (stars circling), Ephemeral (burns away in violet) and Last Breath (a soul rising).
- Every keyword with an ability of its own (Bloom, Thorns, Sunder, Grudge, Momentum, pack keywords...) pops its
  icon in its own colour (from its keyword_fx look) whenever that ability goes off. The engine reports it with a
  UI-only fx entry {"t": "keyword", "uid", "kw"} in Combat._resolve_events (keys "k<uid>:..."). At most 8 pops per
  move, one per unit and keyword.
- Reduced effects keep the flashes, badges and words and drop the moving pieces (blur, slash, drain, spear).
- Sounds: 12 new clips made in code (Sound.KW_NAMES: glass, rune, clang, boom, drain, whoosh, roar, heal, soul,
  frost, stun, pop); no files, so nothing is added to the APK. At most six per move.
- The Nexus cracks as it loses health (HudWidgets.crack_level: none above 3/4, glowing hot near the end).
- tools/keyword_moments_frames.gd records a fight with Barrier, Tough, Overwhelm, Lifesteal, Quick Attack, Double
  Attack and Fury as PNG frames. Tests: tests/suites/keyword_moments.gd.
- Does not touch the paused Volley blade work (branch claude/project-thread-el42wk): that adds its own steps.
## Full card view, champion levels on one view, living cards (thread "Add animated cards and full card view", 2026-12-06)
Thomas asked for animated cards, a way to look at any card full size everywhere, and champion cards that show all
their levels on one view.
- Full card view (src/ui/card_zoom.gd): right-click any card (mouse), or hold a finger on it and let go without
  moving (touch; the hold still shows the quick hover preview, and a hold that turns into a drag stays a drag), on
  every screen: battle hand and board, deck lists, shop, rewards, drafts, removal, collection, champion page, Codex.
  main.zoom_at finds the topmost card under the pointer whatever its mouse filter (CardZoom.card_at, cards clipped
  out of a scroll list don't count); rows that only name a card carry meta "zoom_card" (run panel deck rows, which
  also open on a tap, and the removal chips). One card: a big card (420x588) with its type line, rules text,
  keyword boxes (icons), rules reminders, flavour and Related cards (cards its rules create or summon; they open in
  the same view and Back returns). Esc, right-click, a tap on the dark backdrop or CLOSE shut it; the phone back
  gesture presses CLOSE. Battle hover panels say how to open it.
- Champion levels (src/content/card_forms.gd chain/root_of/label): every form side by side, "LEVEL 2 · Apex Hunter"
  above each, how it is reached under it; pick a form to read its keywords below. Any form opens the whole chain;
  forms reached from a champion's own card belong to that chain first (Oren's masks, Rosalind's stances). A board
  unit's live stats and gained keywords show on its own form.
- Living cards (src/ui/card_shine.gd): a ColorRect with a canvas shader over the card (no per-frame redraw of the
  card): a foil band sweeps the picture every 4.5-7 s (rainbow on epic and legendary), champion frames breathe in
  gold, sparks drift up through champion and legendary pictures. The big card in the full view always shines, its
  picture drifts inside the frame and follows the mouse (CardWidget.art_zoom/art_pan), and the foil follows the
  pointer. Settings > Display "Living cards": Every card / Champions and rare cards (default) / Off; Reduce motion
  keeps the glow only. Cards make the layer in _ready (on screen), so tests and off-screen lists stay light.
  main._card_info now carries "rarity". Board tiles keep their keyword looks and get no shine.
- No art, no AI spend. Tools: tools/card_zoom_shot.gd -- <screenshot scenario> <card id|under|none> <out.png> [WxH]
  [frames] ("under" right-clicks the first card through the real input path; frames N saves N pictures 0.4 s apart).
- Tests: tests/suites/card_zoom.gd.


## Music that never cuts off (2026-12-06, thread "Find royalty-free music for each region")
- Thomas: "each region will need their own battle music and not cut off when playing; test all areas where music does not work".
- Every region has its own battle music now, played in every normal battle there (no longer every other one; bosses keep the boss pools): four more CC0 OpenGameArt tracks for Frostmere, Hollowfen, Saltspire and The Rift (tools/music/region_music.py batch 2); Iron Dominion's also plays in Ashfall Keep.
- Why music cut off: (1) many tracks had silence at their ends (Medieval: Battle 7.6 s, several 1-2 s), so loops went quiet and jumped; (2) a fast screen change could let an old fade-out tween stop the track that had just started on the same player; (3) after a victory/defeat stinger on a screen that stays (a battle's result, a finished run) nothing played.
- Fixes: tools/music/loop_points.py writes `start` / `loop_end` per track; MusicPlayer loops tracks itself with a 1.2 s crossfade before loop_end back to loop_offset/start (and restarts at once if a track ends first), keeps one fade tween per player and kills it before reuse, and emits stinger_ended so main.music_request hands back to the map or menu music ("after:<key>").
- Checks: tests/suites/music_flow.gd (loop points, looping, stinger hand-back, every menu screen and run stop has a track that loads), tests/suites/region_music.gd (every region's battles play its own battle music). tools/music_check.gd plays the playtest route in the real game (Dummy audio plays in real time) and reports every stretch over 2 s without music; `loops` jumps every track to just before its loop point and listens through the loop.

## PoC look and feel, part 3: stack, plays, rounds, opening hand, result (2026-12-06, thread "Match the Path of Champions look and feel")
Gap list items 6-10 (docs/designs/poc_feel_gap_list.md).
- Spell stack on the table: src/ui/stack_view.gd shows the spells waiting to resolve as cards at the right end of
  the lanes, newest on top (it resolves first), each glowing in its owner's colour, the top one pulsing. The aim
  layer's stack arrows (aim_layer._draw_stack) now start from those cards (StackView.card_point). main.stack_view
  is built in _build_overlays while game.stack is not empty. Screenshot scenario "stack".
- Plays land: a card put on the table (both sides, not from your hand) drops onto it large, falls faster as it
  nears the table and lands with dust and a small shake (BattleFx._arrive; your own plays already flew from the
  hand with a thump).
- Round start: on a new round BattleFx.plan marks the mana steps "refill" (full effects; once the banner is up)
  and the gems light one after another (HudWidgets.gem_t); a "token" step pops the attack token of the side that
  holds it (HudWidgets.pop_token; main passes token_widgets in `more`).
- Opening hand: the cards lie flat side by side (no fan), with an OPENING HAND heading and a caption counting the
  cards going back; each picked card carries a SwapMark (dark veil, turning arrows, SWAP). src/ui/table_moments.gd.
  Screenshot scenario "mulligan_swap".
- Result: TableMoments.ResultScreen replaces the VICTORY/DEFEAT label: a veil over the table, a crest (crown and
  rays for a win, a broken blade for a loss), the word and a line on how it went (TableMoments.result_of). It never
  takes clicks; the finishing blow still holds it back (main.result_banner). The "victory" screenshot scenario now
  plays the battle on the engine and draws once (redrawing after every move ran out of memory).
- Tests: tests/suites/poc_battle_feel.gd.

## PoC look and feel, part 4: the adventure map (2026-12-06, thread "Match the Path of Champions look and feel")
Gap list items 12 and 13 (docs/designs/poc_feel_gap_list.md).
- The run panel (details, powers and relics, deck) is a drawer on the map, reward, event and healer pages:
  AdventureScreens._layout(title, drawer = true) puts it over the right edge under the title bar (RunDrawer,
  solid glass) instead of beside the page, so the page has the whole width; the title bar's DECK & POWERS button
  (RunPanelToggle) opens and closes it without redrawing (toggle_drawer; drawer_open is kept from page to page).
  run_panel_room() is 0 there. Guided runs keep the panel beside the page (the coach lives in it); the shop,
  trader, removal and end pages are unchanged (the shop already hides its panel when the wares need the room).
- Your champion's portrait stands on the map at the stop you are at (AdventureFeel.ChampionToken, bobbing; still
  with reduced motion or effects off).
- Pressing a battle stop (battle, elite, boss) opens StopPreview: the enemy's champion card, the stop's name and
  its details (enemy, effects, powers, reward) in a scroll box, Close (the back gesture) and FIGHT / FIGHT THE
  ELITE / FACE THE BOSS when the stop is open. Stops further on can be looked at but not entered. Other stops are
  entered at once as before. AdventureScreens._on_stop -> open_stop_preview / go_from_preview -> _on_node.
- Phone battle screen fits again: the bar's icon buttons draw without theme padding (still 40 tall from
  TouchInput.MIN_BUTTON_H) and the hand strip asks for 84 px instead of 96 on touch (scroll_check had the combat
  screens 12 px too tall at 1433x800).
- tools/window_check.gd opens the map at zoom 1.6 (with the whole width the map almost fit at 1.0).
- Screenshot scenarios map_preview and map_drawer. Tests: tests/suites/poc_adventure_feel.gd.

## Gameplay overhaul, Phase 0: save safety (2026-12-06)
Thomas approved a large gameplay overhaul (spec and costs: Claude Doc "Realmsworn gameplay overhaul: spec and costs"). Before any rule or map changes land:
- A run keeps the map it started with: `AdventureRun.start` stores the adventure's nodes in `state["map_nodes"]`; saves from before keep the map they are loaded with. `AdventureRun.adventure()` uses the content's own entry while its map is the same and otherwise the content entry with the run's own nodes. Changing an adventure's stops in content can no longer break a run in progress (it finishes on its old map).
- Battles carry a rules version: `Combat.RULES` (now 1), config `rules` (missing = 1), frozen per battle in `run.state.combat.rules` by `main.start_run_battle` and passed on by `encounter_config`. Gate any rule change that would make old saved moves replay differently with `rules_at_least(n)` after raising `RULES`.
- Tests: tests/suites/save_safety.gd.

## Synergy buckets for shop and support offers (2026-12-06, thread "Group champions into synergy buckets", overhaul Phase 1c)
- 16 playstyle buckets as data (content/base/synergies.json, new content kind "synergies"; packs may add their own): Swarm, Empower, Giants and ramp, Spellcraft, Equipment, Healing and lifesteal, Bulwark, Assault, Evasion, Removal, Frost and stun, Death and revival, Card engine, Discard and Toss, Landmarks and countdown, Thievery. Each bucket's rules (card types, cost, keywords, triggers, ops with targets) decide which cards fit it, so new cards are sorted automatically.
- Every one of the 145 champions names 1-3 buckets, main one first (champion field "synergies", written by tools/synergy_buckets.py from its TABLE; `--report` shows cards and champions per bucket, `--check` reports drift). New champions: add a TABLE row (tests/test_synergies.py fails until they have one) and re-run the script after batch scripts that rewrite champion files.
- Offers (AdventureRun): card rewards and shop cards keep 2 of 3 from the champion's region and now also 2 of 3 that fit the champion's buckets (cards that do both first; the first fitting card fits the main bucket when one exists). Adventure settings synergy_offers / support_synergy_offers (default 2). Support champion offers: at least 2 of 3 share a bucket with your champion, those whose main bucket is one of yours first. Draft suggestions add +1 for fitting cards.
- Screens: offered cards that fit carry a gold SYNERGY ribbon and "Fits your synergy: ..." in the hover text; shop card wares say SYNERGY instead of CARD; support offers list their buckets (gold "SYNERGY: ..." when shared).
- Measured (tests/suites/synergy_buckets.gd): Orla 68 of 90 offered cards fit her buckets (47 without the quota), about one Equipment card per offer; Tibbet shops 23 of 30 swarm-fitting cards; every base bucket fits 14-175 cards of the 495-card offer pool.
- Checks: validate_content.py (CI) runs synergy_buckets.check(); pytest tests/test_synergies.py; the in-game validator accepts pack buckets and champion synergies (unknown ids refused).

## PoC look and feel, part 5: menus (2026-12-06, thread "Match the Path of Champions look and feel")
- Home screen: three picture tiles beside the menu list (MenuScreens.home_tiles_plan, pure data; _home_tiles builds
  them as ArtTile): HomeTilePlay (CONTINUE with a saved run, else ADVENTURE, adventure picture), HomeTileChampions and
  HomeTileQuests (claimable count). Existing pictures only, no new art.
- Adventure champion choice: champions are tall portraits (src/ui/champion_portrait.gd, drawn in code): picture cut
  around the face (face_rect), name band, six star pips, level badge or lock. Named Portrait_<id>, meta zoom_card opens
  the full card. Portraits hold their own texture reference (the shared picture cache drops full-size pictures past
  40, which drew white boxes) and load the "small" copy on a worker thread.
- Screens slide in 44 px from the right while they fade in (main._fade_in, SLIDE_IN; follows battle speed).
- Tests: tests/suites/poc_menu_feel.gd. scroll_check (phone, menu + adventure_pick) 0 problems; phone monkey clean.

## Run viewer and battle History (2026-12-06, thread "Match the Path of Champions look and feel")
Thomas asked for detail on every card and power in the deck, pictures of all cards, items and the champion on the
map screen, and a history button to see what happened on the board.
- Run viewer: src/ui/run_viewer.gd, opened by "VIEW ALL: CARDS, POWERS, ITEMS" (RunViewerOpen) at the top of the run
  panel, so it is in the DECK & POWERS drawer on the map and beside the shop. Tabs: CHAMPION (big card, level and
  stars, Nexus, gold, its level-up forms with what each takes, supports and duo partner), DECK (every card as a real
  card, copies and items under it, LazyList slots), POWERS & RELICS (picture, rarity colour, full text, stacked
  copies, relic set bonuses), ITEMS (picture, text, the card it rides on). Any card opens the full card view, which
  sits above it (layers: viewer 90, card view 100). main.open_run_viewer / close_run_viewer; a new screen closes it.
  RunViewer.sections() is pure data.
- Battle History: a clock icon (HistoryButton) on the battle bar opens BattleHistory (src/ui/board_history.gd):
  rows newest first by round with the card's picture: plays and casts, Nexus hits, strikes, deaths, level-ups,
  champion calls and Nexus damage or healing that no strike explains. main.board_log is UI-only, built by
  main._record_board from BattleFx snapshots and Combat.fx (no engine changes); a new battle starts it afresh, a
  rebuilt one (undo) keeps the lines of the moves it still has. The old text Battle log stays in the gear menu.
- Fixed a monkey-found warning in part 3's SwapMark (size set with full-rect anchors).
- Tests: tests/suites/run_viewer.gd, tests/suites/board_history.gd. Screenshot scenarios run_viewer,
  run_viewer_powers, run_viewer_champion, run_viewer_items, battle_history.

## Tidier home screen and an Exit button (2026-12-06, thread "Match the Path of Champions look and feel")
Thomas: "main menu does look cluttered now with so many options can this be streamlined and have an exit button
for pc and phones".
- The home list went from twelve entries to six (MenuScreens.menu_plan, pure data): COLLECTION (opens in place to
  Cards, Codex, Weekly Cache), BATTLES, CREATE (Studio, Sandbox, Packs), TUTORIAL, SETTINGS, EXIT. Play, Champions and
  Quests are the picture tiles; the tiles now carry what the old list's captions said (the run's adventure, Nexus
  and gold, or the missing-pack warning; Legend level, quests to claim, new cosmetics). "Abandon this run" sits
  under the tiles. Buttons are named Menu_<key>; a group opens with toggle_menu_group (menu_group).
- EXIT opens a small in-game panel (ExitConfirm: STAY / EXIT GAME); EXIT GAME saves the profile and calls
  get_tree().quit() through main.quit_game, which closes the app on Windows and Android alike. EXIT carries meta
  "back", so the Android back gesture on the home screen asks to leave, and STAY is the panel's back button.
  tools/monkey.gd already skips buttons with "exit" in them.
- Tests in tests/suites/poc_menu_feel.gd; scroll_check (phone touch and PC, menu / menu_open / menu_exit) 0
  problems; monkeys clean. Screenshot scenarios menu_open, menu_exit.

## Adventure setup page, Journeys tab, starting a new adventure (2026-12-06, thread "Smooth the adventure start and restart flow")
Thomas asked to change a champion's star powers and relics while setting up an adventure without going to the
Champions section, for "Start a new adventure" after a finished run to go to the adventure choice instead of the
main menu, and to pick a Journey from the adventure flow once the champion is chosen.
- Setup page src/ui/adventure_setup.gd (screen "adventure_setup", menus.adventure_setup(), loaded on first use):
  picking a champion for an adventure or a mode (after the partner, for duos) opens it instead of starting the run.
  Left: the champion card, level, stars, adventure bonuses. Tabs: RELICS (the champion page's slots, picture picker,
  sets, builds and inventory), STARS (variant buttons, every star as a row with its full text and an Unlock button,
  "Open star map" whose Back returns here via show_constellation(id, back_to)), JOURNEY (choose a leg: its adventure
  becomes the run's; not for modes), MARK, GAMEPLAN. EMBARK sits in a footer bar outside every scroll list.
- The champion page's handlers now call menus.refresh_champion(id), which rebuilds the setup page when it is showing.
- A normal adventure that is the champion's next open Journey leg counts as that leg by itself (start_journey now
  passes the partner and curses on).
- Adventure list tab JOURNEYS (show_journey_champions): champion first (portraits, playable first, "LEGS n / 4",
  next leg), then the setup page opens on the Journey tab with the next leg chosen.
- Finished run: primary "Start a new adventure" (adventure list), "Play again" (setup page of the same adventure or
  mode, champion, partner and curses; main.play_again_plan), "Main menu"; the title-bar Back is "< ADVENTURES".
- Tests: tests/suites/adventure_setup.gd (own profile "setup_test"). Screenshot scenarios adventure_setup,
  setup_stars, setup_journey, journey_pick (also in tools/scroll_check.gd): 0 problems at 1433x800 touch and 1280x800.
## Phone card art as a separate download (2026-12-06, thread "Move phone art into a separate download")
Phase 0 of the gameplay overhaul: the APK was about 96 MB with the art inside and phones must stay under 100 MB.
- tools/android/build_apk.sh now builds the APK without the art folders (keyword icons stay) plus
  realmsworn-<version>-phone-art.pck beside it (tools/android/make_art_pack.gd packs each picture's .import file and
  imported texture with PCKPacker). Measured on 0.38 content: APK 55.5 MB (was about 95), art pack 40.7 MB with
  2757 pictures. ART=inside keeps the old single APK; release.yml's copied scripts fall back to it for older refs.
- The APK carries res://art_pack.json (file name, size, SHA-256, GitHub release download URL, art_id from
  stage_project.art_id: a hash of the art files and phone sizes, so an update without new art asks for nothing).
- In game: src/content/art_pack.gd (status inside / missing / outdated / ready; install copies a file into
  user://realmsworn-art-<id>.pck only when its SHA-256 matches this build, then mounts it with
  ProjectSettings.load_resource_pack; main._ready mounts the installed pack at every start and clears leftovers),
  src/ui/art_download.gd (HTTPRequest with progress and Cancel; follows GitHub's redirects), and a CARD ART panel on
  the main menu (Download, Install from file through the system picker, Later). An outdated pack keeps working until
  the new one is in. Thumbnail names carry the pack's id (CardWidget._thumb_path).
- The Android preset now asks for the INTERNET permission (only this download uses it).
- release.yml and the CI Android build publish/upload the .pck with the APK (SHA256SUMS covers it).
- Checked: a real split build (mini SDK), the APK's exported files run headless with the pack installed through
  ArtPack.install and mounted again at start-up (smoke test: 2823 pictures found, card art loads), and Godot's
  HTTPRequest downloads a release asset through GitHub's redirect. Not checked on a real phone.
- Tests: tests/suites/art_pack.gd, tests/test_android.py (split preset, art_id, release workflow).

## Volley blades and ability damage animated (2026-12-06, thread "Animate Volley blade damage")
Thomas: the Volley keyword's blades did not animate hitting the Nexus or units.
- Cause: a Volley's Spectral Blades are Ephemeral, so they strike and vanish in the same move. The screen is
  rebuilt after the move, so there was no widget left to lunge (the same was true of any attacker that dies in
  the move), and blades summoned and spent between two renders (Auto pass) were never drawn at all.
- Combat.volley marks its blades (unit "volley": true); strike fx carry "card" and "blade". A blade strike plans a
  lunge step with blade true; BattleFx.play draws Juice.blade: a sword of light that flies point first from its
  card (or from your side of the table if it was never drawn) into the target in LUNGE_IN, with a wake, a ring and
  a crossed slash where it lands. Its card dims as the blade leaves; the Ephemeral moment (keyword_moments.gd)
  burns it away after.
- Death ghosts are now made before the other steps, so attackers that die in the move charge in as their ghost
  (lunge with stay: no way back) instead of standing still.
- Non-combat damage: Effects op damage/drain adds a UI-only fx "zap" {p, src, dst | nexus, amount}; the Wyrm's bite
  counts too, and Duel adds strike fx (the fighter charges, the target strikes back, with clash sparks). plan()
  turns zaps into "zap" steps (full effects only, at most ZAP_MAX = 12 a move): a Juice.bolt from the source unit
  (else from the acting side of the table) to the target; the target's hit, death or Nexus hit lands when the
  bolt arrives (ZAP_FLIGHT). A spell's own bolt to its chosen target is not doubled; damage to itself shows none.
  This covers every keyword or card whose ability deals damage (Foxfire, Fuse, Venom, Cursed Dolls, Toll, Prune...).
  Corrupted's Round Start tick still shows only the hit (no source to fly from).
- Recording: xvfb-run -a godot --path . --audio-driver Dummy -s tools/anim_frames.gd -- <dir> full volley
  (Storm of Edges, then Static Burst; main.fx_demo_step 12-14). Tests: tests/suites/volley_fx.gd.
- Second pass (Thomas: "check all the other keywords that work similarly and don't have animations yet"). A probe
  ran every effect op on a board and listed what the battle screen planned. Missing or wrong before: recall,
  capture and obliterate showed a death; seize and Fickle showed nothing; Invert and transforms showed a damage
  number; discard, deck burn and cards shuffled into the enemy deck showed nothing; engine-run keywords never
  popped. Now:
  - Effects on a unit from abilities fly a bolt from their source (Effects.ZAP_KINDS: kill, recall, obliterate,
    transform, Invert, seize, capture, stun, frostbite, silence; Execute too), and the result waits for it.
  - Combat fx "gone" (recall, obliterate) and the old "capture" fx make the death step carry `how`: the unit says
    RECALLED / CAPTURED / OBLITERATED and slides back to its owner's hand, is pulled into its captor, or flares
    out (BattleFx._vanish). It no longer counts for DOUBLE KILL.
  - Combat fx "turn" (seize, cross, home, invert) and a card change without a level-up plan a "tag" step
    (SEIZED, CROSSES OVER, GOES HOME, INVERTED, TRANSFORMED); units that change sides are hit where they stood and
    only then slide across (settle waits).
  - Hits and heals need the unit's damage to change (snapshot max - health), so Health that moves with a stat
    change shows only the stat chip.
  - Combat/Effects fx "cards" (discard, mill, shuffle into the enemy deck) plan a "pile" step: up to PILE_SHOWN
    card faces at that side's deck (discards rise from that side's hand) burn away or fly into the deck, with
    DISCARDED / BURNED xN / SHUFFLED IN.
  - Engine-run keywords add the "keyword" fx that keyword_moments.gd pops: Corrupted, Wither, Rivalry, Fickle,
    Attune, Oathbound, Hallowed.
  - Recording: tools/anim_frames.gd -- <dir> full effects (main.fx_demo_step 15-17). Tests:
    tests/suites/effect_fx.gd.

## In-game updates on PC and phone (2026-12-06, thread "Add an in-game updater for PC and phone")
Thomas asked for the game to update itself instead of him downloading each version from the releases page.
- src/update/updater.gd (rules and file work, no UI, no network; tested) + src/update/update_service.gd (main.updater:
  the GitHub requests, download progress, unpacking thread, install). Menu: an UPDATE AVAILABLE panel under the home
  menu list (menu_screens._corner "CornerOffers", covers no tile; the phone CARD ART offer moved there too, and only
  one notice shows at a time: an art download in progress, else a new version, else the art offer; Update now / Later / Skip version, release
  notes preview); Settings > Updates (Check for updates on start, on by default; Check now; Releases page).
- Check: the public GitHub API (releases/latest of coketom101/Realmsworn, no account or key; drafts and pre-releases
  never offered), at start at most every 6 hours, only in exported Windows-zip and Android builds. Offline = nothing
  is said and nothing changes.
- Download: the build's own asset (realmsworn-<v>-windows.zip / -android.apk) and SHA256SUMS.txt from the release;
  the file is used only when its size and SHA-256 match.
- Windows (zip builds): unpacked into <game folder>/_update/new, then the NEW exe runs
  `--headless -- --apply-update <game folder> <pid>` (main._ready, before anything loads) and the old game quits.
  The applier waits until the old .exe can be opened for writing (Godot can't watch processes it didn't start),
  moves every new file over the old one (old ones to _update/previous; all put back if any step fails; its own
  running exe and pck are copied), records the outcome in user://update_state.json and starts the game again; the
  next start shows "Updated to Realmsworn <v>" and removes _update/. Player files such as drop-in art/ pictures stay.
  No scripts or PowerShell, and the files never pass through a browser (so no SmartScreen prompt). A game folder the
  game can't write to (Program Files) gets "download it from the releases page" instead.
- Android: the APK is saved in the app's own storage and opened with OS.shell_open (Godot's FileProvider) in the
  system installer; the preset adds REQUEST_INSTALL_PACKAGES (custom permission) and INTERNET. Android asks to
  confirm, and the first time to allow "Install unknown apps" for Realmsworn. Same package id and key: saves stay.
- Microsoft Store copies never check (marker file STORE_BUILD beside the exe, written by make_msix_layout.py, or a
  WindowsApps path): the Store updates them.
- Checks: tests/suites/updater.gd (versions, release parsing, checksums, zip unpacking incl. path escapes, the file
  swap and its roll-back, the applier's outcome, menu and settings panels), tests/test_updater_release.py (release
  names agree), tests/test_android.py, tests/test_msix_layout.py; build-windows.yml now runs the real swap on a
  Windows runner while an "old" copy is still running. tools/update_check.gd tries it against the real release page
  (`-- as=0.37 kind=windows_zip download unpack`): the 0.38 APK (95 MB) and Windows zip (519 MB, 2831 files)
  downloaded, matched SHA256SUMS and unpacked in the cloud.
- Keep the `--apply-update <folder> <pid>` arguments the same in every version (the version being installed runs
  them), and keep the release asset names and SHA256SUMS.txt (tests/test_updater_release.py).

## Astralab champions repainted (2026-12-06)
Thomas: Malachar, Aurelian and Eternus (his three Astralab packs) still used the pictures from the import. All 58 of their
cards (champion forms, champion spells, followers, spells, landmarks) now have repainted pictures in the game's style in
art/cards, from themed looks in tools/art/themed_looks/astra_*.json that keep each character's look from his originals
(Malachar: ashen skin, silver hair, red eyes, spiked crown; Aurelian: bearded paladin king in white and gold; Eternus:
platinum-haired cosmic being in gold). The final forms (_l3) were redone to match. The drop-in picture wins over the
pack's images/*.webp, which stay (re-imports and the phone/import tests use them). make_art_list.py now lists a card that
has a pack image when a themed look repaints it. tests/test_themed_art.py checks every original Astralab card has a look
and a picture. tools/art/themed_cards_shot.gd takes region names after the card width. Cost $2.19 (61 pictures).
The 15 court champions (PR 109) were already in style. The .astrapack exports still carry Thomas's original pictures.
## PoC look and feel, part 6: rewards, stop backdrops, token walk, XP bar (2026-12-06, thread "Match the Path of Champions look and feel")
- Full-screen rewards (src/ui/reward_feel.gd): the reward page has the whole screen (run panel in its drawer), a big
  "CHOOSE A ..." title, the choices centred and drawn up to 1.45x bigger when the page has room (RewardFeel.grow,
  AdventureScreens.reward_grow; reward_scale still only shrinks), Reroll and Skip under them. Powers and relics are
  round medallions (RewardFeel.PowerMedallion: picture in a rarity ring, name, rarity, words) that turn over like the
  cards (RewardReveal.hold/play call set_face_down on them instead of laying a card back over them).
- Stop backdrops (src/ui/scene_backdrop.gd): events, healers and traders paint their scene picture over the whole page
  (dimmed, slowly drifting closer with full effects) and the story panel sits low on it. The shop is a drawn market
  stall (striped awning, lanterns, counter top) around the wares; shop and trader now keep the run panel in the
  drawer like the map, so the wares have the whole width. No new paintings (a painted shop scene can follow the
  phone art pack).
- The champion token walks (a short hop) to the stop you pick, then the stop opens (AdventureScreens._walk_token_to,
  AdventureFeel.token_spot/walk_time/walk_point). Outside the scene tree, with effects off or Reduce motion, the stop
  opens at once.
- The end-of-run XP bar (RewardFeel.XpFill, segments from RewardFeel.xp_segments) fills through every level reached
  with a flash and LEVEL UP at each, while "+N XP" counts up.
- Shop card removal (Thomas, 2026-12-06: "can the remove a card display the cards as well make it unique"): the chips
  became the cards themselves in an ember-lit tray (RemovalTray, cards in LazyList slots, meta remove_card); the
  card under the pointer glows and shows REMOVE and the price (SceneBackdrop.RemoveMark). tools/removal_hover_shot.gd.
- Title bar gaps shrink on a 1280-wide layout with the DECK button (a late run's numbers overflowed at 1280x800).
- Screenshots: tools/screenshot.gd takes frames=N to wait for animations; new scenarios power_reward, relic_reward,
  healer_stop, trader_stop. Tests: tests/suites/poc_adventure_feel2.gd (6 tests); page_fits, fullscreen_map_pan and
  poc_adventure_feel updated for the shop's drawer. Checked: scroll_check heavy (phone touch, 1280x720), shop_check
  (15 wares, 20 powers, phone), monkeys PC and phone. Not seen on a real phone yet.
## Star pictures on the star map and Stars tab (2026-12-06)
Thomas: "no icons are showed for star powers". The star map (MenuScreens.show_constellation) and the adventure setup Stars tab drew a plain star for every node. Now `MenuScreens.star_picture(node)` finds the picture of the node's first power with one (ArtFolder "powers"), NodeButton.picture draws it inside the orb as a disc (dimmed while locked), and the Stars tab rows show it at 56 px (StarPicture). Nodes without a picture keep the drawn star. Today 408 of 876 star powers have a picture (none in the Astralab packs); the overhaul repaints all of them as their powers are rewritten. Tests: tests/suites/star_pictures.gd.

## Keyword icons for every pack keyword and simpler card wording (2026-12-06, thread "Match the Path of Champions look and feel")
- Thomas asked whether any keyword had no icon: 87 pack keywords (59 Worlds Beyond, 28 Astralab) showed none. Each now
  has its own icon (OpenAI low quality, 91 pictures with retries, $2.29 logged in the spend log; one symbol per keyword
  in tools/art/pack_keyword_icons.py). tests/test_keyword_icons.py checks every keyword of every bundled pack has an
  icon, that no two share a symbol or a picture, and that no icon file is left over.
- Thomas: "make the wording on cards simple as possible". tools/card_wording.py (rules R1-R4, see CLAUDE.md) fixed 163
  texts by itself: 90 cards no longer repeat their keywords in the text (the keyword line and icons show them;
  keyword-only units now have no rules text, like equipment), every trigger uses one wording ("When summoned:",
  "When I attack:", set in bold on the card), 5 "Whenever"s. 81 long texts were shortened by hand (tools/card_wording_rewrites.json; champions and
  their level-ups, boss powers, a few relics and powers), meaning kept. 5 stay over the limit on purpose (LONG_OK).
  Star powers were left alone for the gameplay overhaul. tests/test_card_wording.py runs the check in CI.


## Release 0.39 (polish thread, 2026-12-06)
Version 0.39 (main.VERSION, project.godot). Holds PRs 114-132 (see docs/releases/0.39.md): the PoC look and feel parts
1-6, keyword moments and Volley animations, full card view and living cards, region battle music, synergy buckets,
save safety, the phone art pack (APK about 55 MB + realmsworn-0.39-phone-art.pck), the in-game updater, the Get ready
page, the tidier home list, the Astralab repaint, star power pictures, pack keyword icons and the simpler card wording. It is the first release with the updater,
so the last one installed by hand.
- Release sweep found the adventure title bar about 30 px too wide late in a run at 1280x800 (map, rewards, events,
  healer: DECK & POWERS button plus three-figure gold), which pushed the page's right edge off the window. PR 129
  narrowed the gaps on 1280-wide layouts; this release replaces that fixed rule with AdventureScreens._fit_title_bar
  (steps: gaps 12, 8, 5, slim chips, then titles cut short with "..." and a tooltip; title_bar_step is a pure sum),
  so four-figure gold or a long adventure name cannot do it again. Tests: tests/suites/title_bar_fits.gd.
- Checks on the release code: see docs/releases/0.39.md.
- tools/shop_check.gd turns the mouse wheel at PC sizes before it removes a card: the removal tray holds whole
  cards since PR 129 and starts partly under the fold on a 1280x800 window, so the tool found nothing whole to tap
  (the game was fine; a mouse user scrolls).


## 0.39 fix: EMBARK off the screen; champion first (2026-12-06, thread "Smooth the adventure start and restart flow")
Thomas on 0.39: he could choose a champion but could not begin the adventure; the Champions section's Journey was
redundant; he wants the champion first, then its Journey or any adventure, editing the champion on the way.
- Cause: the PoC feel part 5 slide-in tweened `screen_root.position`. Setting position on that full-rect control wrote
  its current size into all four offsets, so once any screen had been taller than the window every later page kept
  that height and its bottom row (EMBARK, footers) sat below the screen. main._fade_in now moves only offset_left and
  offset_right (main._slide_offset).
- tools/adventure_start_check.gd starts adventures with real taps or clicks on the running game (adventure first,
  champion first from the Play tile, then "Start a new adventure"): `-- <w> <h> [touch] [shots=<dir>]`, must print
  0 failures. Passed at 1433x800 and 2400x1080 touch, 1280x800 and 1920x1080 mouse.
- Champion first: Play (home tile and menu), "Start a new adventure" and the end-of-run Back open the BY CHAMPION tab
  (first tab of the adventure list). A champion opens the setup page on its new Adventure tab: its Journey legs,
  then every adventure it can take (Choose; the next leg's adventure counts as the leg). Relics, Stars, Mark and
  Gameplan tabs on the same page. The Champions page has an Adventure button, and its Journey legs' "Set out"
  became "Get ready", which opens the same page with that leg chosen.

## Release 0.40 (polish thread, 2026-12-06)
Hotfix for 0.39, version 0.40: PR 134 (EMBARK off the screen, champion first). Notes docs/releases/0.40.md. First
release that reaches Thomas through the in-game updater.
- Why the 0.39 release checks missed it: scroll_check and shop_check open each screen in a fresh session, and the bug
  needed one tall screen earlier in the same session. tools/monkey.gd now measures the page on every step ("MONKEY
  LAYOUT ... taller than the window", counted as an error). On 0.39's code it reports within 50 steps at PC size and
  150 at phone size; on 0.40: 0 in 2,500 steps each.
- Release routine from now on: tools/adventure_start_check.gd at phone and PC sizes, and the monkeys with at least
  2,500 steps at both sizes, besides the sweeps.
- The new page check then found three more things on main, fixed in the release PR:
  - The battle shake (BattleFx._quake) set `position` on the page as well, so a shake while the battle page was
    too tall could leave every later screen that tall: the same bug as 0.39 by another door. The slide-in and the
    shake now both go through BattleFx.shift_page(page, key, by): offsets only, the shifts add up, and the page
    ends exactly where its layout had it (tests/suites/page_shift.gd).
  - PR 134's slide tween belonged to main and kept running after a battle redraw freed the page it moved ("Lambda
    capture at index 0 was freed", 19 engine errors in one phone run; harmless). The page owns the tween now.
  - On the phone layout the battle page has 4 px to spare, and choosing attackers put Select all, Pass instead and
    Clear on three rows: the page grew 21 px taller than the screen (46 px with the Challenger hint). Clear now sits
    beside Select all, and main.fit_prompt gives a prompt of more than four lines smaller letters.
    tools/battle_fit_check.gd measures the real page in four states (0 failures at five sizes).
- Still open (KNOWN_ISSUES.md): two phone pages that ask for about 12 px more than the screen has.

## Overhaul Phase 1, part 1: subtypes, Siege, Fleeting (2026-12-06, branch claude/project-thread-6xohoh)
Thomas's gameplay overhaul (spec: the "Realmsworn gameplay overhaul: spec and costs" doc). First engine part, so the
content threads can write to it:
- 27 unit subtypes in content/base/subtypes.json (two per region: Bloodsworn, Gladiator, Soldier, Knight, Rimeborn,
  Giant, Construct, Inventor, Smith, Elemental, Wraith, Witch, Pirate, Deepkin, Monk, Celestial, Thistling, Treant;
  across regions: Beast, Drake, Acolyte, Mage, Vermin, Hunter; the old token families Broodling, Morsel, Blade).
  Tonic is listed by the Worlds Beyond pack. Engine words in EFFECT_ENGINE.md; cards are not tagged yet (a Phase 2 job).
- Siege: spells that may aim at the enemy Nexus, printed or added by a card item. The enemy Nexus orb is a target on
  the battle screen (click, drag, arrow), the AI scores it as Nexus damage and takes lethal shots.
- Fleeting: created cards that leave the hand at Round End (create op `fleeting`), FADED pile animation.
- Two keyword icons (Fleeting, Siege; OpenAI low, $0.05, logged).
- Tests: tests/suites/overhaul_rules1.gd.

## Overhaul Phase 1, part 2: one champion of each kind (2026-12-06, rules 2)
- Combat.RULES is 2. Under rules 2, while a champion is on your board, copies of it in your hand (any form; the
  champion family comes from CardDB.champion_root) turn into its champion spell (CardDB.champion_spell_for) or, until
  the champion has one, base:champion_echo (1 mana Burst: draw 1, your champions +1|+1). Both sides. A champion of
  a kind already on your board can't be played. Turned cards stay spells; casting a champion spell still puts the
  champion back into the deck. Counter champion_copies_turned; fx cards/champion_spell (CHAMPION SPELL word, the
  enemy's card face stays hidden).
- New battles get the current rules: main.start_config fills config "rules", AdventureRun.encounter_config uses the
  current rules for a battle not started yet (so sims play them too); saved battles and match replays without a
  "rules" field keep rules 1. Tests: tests/suites/overhaul_rules2.gd.

## Overhaul Phase 1, part 3: keyword rules (2026-12-06)
- New op keyword_rule and Combat.kw_bonus (EFFECT_ENGINE.md "Keyword rules"): about 15 core keywords can be twisted per
  side by relics, powers and items (Corrupted hurts more, Impact hits harder, Gloom from 15 Nexus, more stacks of any
  stacking keyword, your spells deal more...). Validator, studio and schema know it. Tests: tests/suites/overhaul_rules3.gd.

## Overhaul Phase 1, part 4: two Mark slots (2026-12-06)
- Every champion has a 3-star and a 6-star Mark slot (src/progression/marks.gd SLOTS, slot_of, bound6, powers_for);
  both bound powers join adventures. Old saves keep their mark in the 3-star slot. The Marks tab shows the 6-star slot
  once a champion has a 6-star mark (content comes with the Marks rework). tools/champion_marks.py writes 6-star marks
  from rows with "stars": 6. Tests: tests/suites/overhaul_rules4.gd, tests/test_champion_marks.py.
- One legendary relic per champion (Progression.is_legendary_relic in why_cannot_equip; the signature slot counts;
  an old save holding two takes only the first into adventures; sandbox may stack them).

## Overhaul Phase 1, part 5: no round gates or per-round caps (2026-12-06)
- tools/uncap_pass.py removes per-round caps from player cards, keywords, relics and powers (Astralab included) and
  "from round N" gates from relics and powers; star powers (the star rewrite owns them) and enemy powers keep theirs.
  A cap stays where the ability fires itself again (spell copies, copy-to-hand, rally, countdown advance) and on
  every triggered draw (Thomas, 11:44: uncapped draws decked champions out in the sims, Aldous's Mark 72% -> 52%).
  A once/twice-per-battle ability that lost its gate now waits for a dead ally or an enemy, so round 1 never wastes it.
  Rules text is rewritten with it (hand fixes in TEXT_FIXES). tools/champion_marks.py runs it on the marks it writes;
  re-run the pass after batch scripts (after balance_astralab.py and power_level_pass.py, before card_wording.py --fix).
  tools/card_power_pass.py re-run: three enemy starter copies swapped a card. Tests: tests/test_uncap_pass.py; old
  once-a-round tests now expect every trigger to pay. Sims (tools/power_sim.gd, mark_sim.gd, before/after): Call to
  Arms common -> rare and Muster Drums rare -> epic (pushed over their rarity budget); the rest within noise.


## Tougher enemies: foes, enemy powers, longer fights (overhaul, 2026-12-06, branch claude/project-thread-rczg25)
Thomas: Nightmares were too easy with any champion, enemies need powers and more encounters with different deck
styles, and fights should last 2-5 minutes instead of ending on turn one.
- Foes (src/adventure/foes.gd, content kind `foes`): 90 enemy line-ups in 15 archetypes (horde, frost, pyre, giants,
  raiders, arcane, grave, blood, bastion, clockwork, forge, wild, legion, hex, hunters), six per archetype across
  tiers (three encounter tiers, two elite tiers, one Nightmare elite). Every run rolls a foe into each encounter and
  elite stop of its own map (AdventureRun.cast_foes, also on new floors and chapters), so the same adventure plays
  differently each run; bosses, secret stops, `fixed` stops and the guided tutorial are untouched. A stop can name
  `foe`. The map details show the foe's archetype line. Built by tools/foes_batch1.py (24-card decks from archetype
  filters, every deck at or under the enemy deck line, highest 1.040).
- 90 enemy powers (content/base/powers/foe_powers1.json, one per foe, `base:foe_*`, weight 0) and 20 new enemy
  effects (node_effects3.json: 10 general, 10 Nightmare-only via `node_effect.only`), all original text.
  Enemy powers grow from about 63 to about 173; the rest of the ~200 come with the overhaul's boss/elite work.
- Enemy tuning 2 (AdventureRun.ENEMY_TUNING, frozen per battle): enemy Nexus x1.5 encounters, x1.6 elites, x1.7
  bosses; growth from your powers 8% each up to +150% (was 4%, 60%); a threat from powers held now raises enemy
  stats/effects/gems in every adventure (THREAT), and faster in Nightmares (NIGHTMARE_THREAT). Battles saved before
  keep the old numbers (enemy_tuning 1).
- Codex lists foe cards and powers; validators (GDScript and Python) check foes; card_curve checks foe decks.
- Tools: tools/foe_sim.gd (every foe vs spread champions, with/without its power, per foe/archetype/tier);
  simulate_adventure.gd `rounds` (average rounds of won battles, enemy starting Nexus per stop type).
- Sims (bots, Story + enemy "weaker" defaults, 8 champions x 3 runs): Nightmares at L30 6 stars went from about
  100% to Ashen Road 14/24, Crown 11-12/24, Gauntlet 9-12/24, battles 3.5-5.5 rounds. Normal adventures: L1 Ashen
  Road 21/24, Crown 15/24; L15 3 stars Crown 23/24 (4-6 rounds); L30 6 stars still 24/24 in about 3 rounds.
- Tests: tests/suites/foes.gd (8 tests); adventure_flow and run_tests enemy Nexus checks use the new numbers.
- Every bundled pack has foes too (Thomas: "i want new content to be added to all packs"; tools/foes_packs.py):
  Worlds Beyond 30 (five per set, decks from the set's own cards), Expansion 1 12 (six champion themes), Astralab
  4 per pack, each with its own power and a "style" line in the set's flavour. They join every adventure's roll while
  their pack is on; a rolled pack foe keeps the stop's own enemy beside it ("fallback") and Foes.playable uses it if
  the pack is switched off later. Studio Champions is an exported pack, not bundled, so it has none. Foe sims at
  level 1 match the base foes (encounters 89-96% bot wins, elites 71-78%). Tests: tests/suites/foes_packs.gd.
- Enemy power icons: 164 painted (OpenAI low, $4.17 in the spend log): looks from tools/art/foe_power_looks.py
  (tools/art/foe_power_looks.json for base/Expansion 1, the themed_looks set files for Worlds Beyond and Astralab).
## Champion spells for every champion, summon effects for keyword-only units (2026-12-06, thread "Write champion spells and summon effects")
Gameplay overhaul, Phase 2 content. Thomas: one copy of each champion on the board, each with its own champion spell.
- `tools/champion_spells_batch2.py` writes a champion spell for the 67 champions that had none
  (`content/<pack>/cards/champion_spells2.json`: base 37, Expansion 1 27, one per Astralab pack) and puts two copies in
  each starting deck in place of two filler copies, so deck sizes stay the same. Veyra's, Orla's and Nerra's older
  spells now sit in their decks too (Tempering Call costs 0 and follows Orla to Cinderholt). Thomas's Astralab
  champions get Verdict of Light, Herald of the End and Sentence of Thorns (he chose these over the token spells of
  his own packs, 11:29); his old tokens stay as they were. Each spell feeds its
  champion's plan (Kael duels, Ysolde advances landmarks, Idris mills, Nim grants learned keywords, Sola grafts...).
  Casting one calls the champion as before (Combat._champion_spell). `--check` reports a champion without a spell in
  its deck. Re-run the script after a batch script or an Astralab re-import rewrites a starting deck.
- `tools/summon_effects_batch1.py` gives 94 units that had keywords and nothing else a small "When summoned:" effect
  (base 46, Expansion 1 4, Worlds Beyond 44), trimming a stat point or two where a card would pass 1.35 x the power
  curve. Cards named by tests, tools or other cards were left alone. Safe to re-run (it only touches units that still
  have no abilities). Astralab court: 25 more (Eternal Light 11, Revelation 9, Torment 5), written only with words
  tools/export_astralab.py translates (Thomas, 11:28: these changes live in the game only, no new .astrapack files); units whose own keyword already acts
  when summoned (Anoint, Petrify, Doom, Despair, Strings, Hexcraft) were left alone, and court cards are trimmed less
  (ASTRA_SLACK). Re-run it after tools/astralab_court.py.
- Foe copies of starting decks and three enemy deck lists were re-trimmed by `tools/card_power_pass.py`.
- Art: 67 painted spell pictures ($2.33, medium; scenes in `tools/art/champion_spell_looks.json`, read by
  make_art_list.py), shrunk into art/cards. They ship in the phone art pack like all card art.
- Tests: tests/suites/champion_spells_all.gd (every champion has a spell in its deck; every spell plays on a plain
  board and calls its champion).

## Longer adventures (2026-12-06, thread "Make adventures longer", gameplay overhaul)
Thomas asked for much longer adventures, using the inspiration game's lengths per difficulty as the yardstick (it does
not publish stop counts; its XP per adventure grows about 15x from 1 to 5 stars, and its long maps have a mid-boss at
about the halfway mark plus extra bosses at the top end).
- tools/adventure_length.py puts a new stretch of stops (ids `ext_*`) in front of every base adventure's final boss:
  battle columns (an encounter and, from 2 stars, an elite to pick between), stop columns (2, or 3 from 5 stars, of
  shop, event, champion item, power, treasure, healer, relic, upgrade, removal, gold), extra mid-bosses (champion item +
  power, each followed by a rest column) and a rest column before the final boss. The hidden trail and secret boss move
  to the new end of the road with their tuned enemies kept. Re-runnable (it takes out its own stops first); run it
  after adventures_batch3 -> wayfarers_batch1 -> run_extras_batch1.
- Stops on one walk, before -> after: 1 star 9 -> 13, 2 stars 11 -> 15, 3 stars 10 -> 17, 4 stars 11 -> 18,
  5 stars 13 -> 20, 6 stars 10 -> 21, 7 stars 12 -> 23, Nightmares 9-13 -> 26-28 (four or five bosses on the road).
  Stops on a whole map: 16-23 -> 24-55.
- New battle stops reuse enemies of that adventure plus the region's enemy starter decks (least-used first); the enemies
  thread's foes (PR 139) roll on top at run time. Names and flavour per adventure live in the script (T).
- Generated maps: MapGenerator takes up to 28 columns and puts a second mid-boss on long maps; mode lengths in
  modes.json went up (random 10, daily 11, weekly 13, monthly 16, nightmare week 18, drafts 10, double 13, trials 13/10).
- tools/map_shot.gd draws a whole map zoomed out; tools/simulate_adventure.gd allows 200 steps per run.
- Sims (enemy=weaker): max-star Nightmares at level 30, old -> new wins of 290: Nightmare Ashen Road 248 -> 235,
  Ninefold Gauntlet 216 -> 199. Level 1 bots of 580: Ashen Road 230 -> 159, Crown of Ash 208 -> 184, Undercity 42 -> 25.
  The Phase 3 balance pass tunes these together with the new foes and Nexus.

## Pack adventures (2026-12-06, thread "Make adventures longer", gameplay overhaul part 2)
Thomas: new content goes to every pack. No bundled pack had an adventure, so tools/pack_adventures.py writes one long
adventure per Worlds Beyond set, Expansion 1 and each Astralab pack (Studio Champions is not a bundled pack):
- The Hikari School Festival (2 stars, 15 stops on a walk), Pilgrimage of the Moonward Isles (3, 17), The Starfall
  Crash (4, 18), The Last Train Through Ashfall (5, 20), The Gaslit Masquerade (6, 21), Descent into the Necropolis
  (7, 23), The Uncharted Marches (Expansion 1, 5, 20), The Dawn Crusade (Eternal Light, 6, 21), Nightmare: The Thorned
  Throne (Torment, 8, 26) and Nightmare: The End of Days (Revelation, 10, 28). Maps hold 28-56 stops.
- Every pack adventure has "foes": "region" (PR 139 rolls run-time foes of its own region, then its pack).
- Standard structure (power, forced battle, armed support, mid-bosses with item + power, item stops), a trader and
  library event, a hidden trail with a secret boss, the pack's champions as mid-bosses and final boss, and one new
  final-boss power per adventure (round-start effect plus a half-health phase; <pack>/powers/pack_adventures.json).
- Enemy lists: each pack champion's starting deck without champion cards, champion spells and tokens, cut from the
  strongest card down to the card curve line (1.0, Torment 0.9; a deck of only strong cards, Eternus, borrows its
  pack's weakest cards). Small packs rotate battles through the mid-bosses' lists. ENEMY_SKIP keeps Malachar's
  "your opponent draws, then their Nexus burns" cards out of enemy hands.
- Completion rewards: an adventure may carry its own `rewards` {win, loss}; Progression.apply_run uses it when the
  economy has no entry for that adventure (a base economy entry cannot name a pack adventure). Validators check it.
  Unlocks are by wins only, so a pack never names another pack's adventure (packs can be turned off one by one).
- Pictures: 10 OpenAI paintings ($0.35, medium), cut to map tiles (art/adventures/<pack>--<adv>.jpg) and used as
  the adventure's screen background (backgrounds.json; the Worlds Beyond ones also cover their region).
  `python tools/pack_adventures.py --art` places them.
- Sims (145 champions, level 30, all stars, enemy=weaker): the eight normal adventures 144-145 wins of 145;
  The End of Days 84; The Thorned Throne 42 at first, 68 after ENEMY_SKIP, deck line 0.9 and 12-point healers.
- Tests: tests/suites/pack_adventures.gd (structure, walk length, pictures, own rewards, boss powers, a battle of
  each kind in every adventure).


## Bonus stars that change how champions play (2026-12-06, thread "Make bonus stars change how champions play")
Thomas: bonus stars should have real impact instead of +Nexus, gold and healing (overhaul Phase 2). The five bonus stars of all 146 constellations (730 nodes) now follow the inspiration game's pattern of items on the right cards, and go further:
- Blessing Star (2 stars): an item on the champion's key starting card (its champion spell when the deck has one, else its most-played card of its main synergy bucket), e.g. Echo Rune on a spell champion's key spell.
- Bounty Star (3 stars): +1 reroll and a run perk for the main bucket: one more card or power to choose from, shops 25% cheaper, or one more support champion offered and supports arriving with one more item.
- Discovery Star (4 stars): cards of the champion's second bucket gained during the adventure arrive with that bucket's star item (32 new unit/spell/equipment/landmark items).
- Wonder Star (5 stars): one of 16 bucket powers (a team keyword or rule twist, no per-round limit), e.g. Unbroken Line (allies you summon gain Tough), Endless Charge (allies gain Scout), Spellstorm.
- Legend Star (6 stars): a playstyle champion item (6 new, legendary) on your champion's cards and on every support champion that joins.
Engine: src/progression/star_effects.gd (acquire_items, support_items, perks; describe() for the star map, Stars tab and studio), AdventureRun (_star_item_card, perk(), support items in _add_support, shop discount, extra options in _grant). Studio constellation and champion editors edit the new keys (StudioScreen.star_run_effects). The six main star powers are unchanged (the overhaul thread rewrites them). Pictures: 56 medium OpenAI icons ($2.47, art/items/base--bonus_*, art/powers/base--bonus_wonder_*). Re-run `python tools/bonus_stars_pass.py` after batch scripts that rewrite constellations or add champion spells; `--check` reports drift. Every bundled pack is covered (base, Expansion 1, Worlds Beyond, the three Astralab packs; the .astrapack export has no constellations); `--pack-file` updated the Studio Champions pack export (/mnt/project-files/studio/studio_champions_pack.json; champions without synergies get the two buckets their starting deck fits most). Tests: tests/suites/bonus_stars.gd.
Sims (Nightmare: The Ashen Road, level 30, enemy weaker, 10 base champions x 5 runs): all stars with the new bonus stars 50/50, average Nexus left 24.8-32.8; main stars only 48/50 (Ysolde 3/5), 26-32; the old bonus stars 50/50, 29-37 (they gave +5 max Nexus). Max-star Nightmares are still too easy for every champion; that is the enemy thread's job (overhaul Phase 3).

## Adventure powers batch 3 (2026-12-06, thread "Add 300 new adventure powers", gameplay overhaul Phase 2)
Thomas approved ~480 player powers (184 + 200 + 100), Path of Champions as the design direction (patterns only:
rarity ladder, keyword givers and twists, build-arounds, run-shaping, chains, game-breaking legendaries).
- 303 new universal powers: base 90 (tools/powers_batch3.py -> content/base/powers/adventure_powers3.json), Expansion 1
  48, Worlds Beyond 105 (17-18 per set), each Astralab pack 20 (tools/powers_batch3_packs.py -> <pack>/powers/
  adventure_powers3.json; Studio Champions is not bundled, so its 10 went to base). Pack powers join every adventure's
  pool while their pack is on.
- Mix: 27 subtype powers (one per subtype, offered once the deck holds 3 of that subtype or its token maker), ~80
  keyword givers and twists (op keyword_rule at Game Start, pack keywords included: Iai, Rewind, Venom, Foxfire,
  Valor, Spite...), 20 run-shaping, 10 combo chains (`requires` an older power), 41 legendaries.
- New power fields (AdventureRun): `synergies` (bucket ids; offer weight x2, x3 for a champion's main bucket),
  `boss_offer` (x4 on boss rewards and Nightmare elites, x0.15 elsewhere; every new legendary has it),
  `run` {price_percent, heal_percent, reward_options, gold_percent} added to the curses' numbers (AdventureRun.run_rule),
  `after_elite` / `after_boss` (paid for those wins). Validators (Godot and Python) and CONTENT_SCHEMA.md know them.
- 12 dull legendaries rewritten or re-tagged by id (Star Well, Champion's Ascent, Titan's Stride, Library of Ages,
  Hive Mother, Crown of Conquest, Phoenix Ember; Everwinter, Gravekeeper's Lantern, Giant's Footfall, Endless Winter
  and Blade Tempest became boss offers).
- Icons: 303 OpenAI pictures at low quality (base and Expansion 1 looks in tools/art/power_looks3.json, themed sets in
  tools/art/themed_looks/powers3_<set>.json with each set's style), shrunk to art/powers.
- Sims (tools/power_sim.gd, 96 battles each): strongest new legendaries Sundial of Ruin +33, Sovereign's Decree +28,
  Colossus Engine +27, Thousand Banners +25 (cut from +46), Infinite Library +21 points of win rate.
- Tests: tests/suites/adventure_powers3.gd (counts, validity, tags, every new power in 102 bot games, offer weights,
  run rules, elite/boss pay).

## Update offer missing on the main menu (polish thread, 2026-12-06)
Thomas's first in-game update (0.39 to 0.40): the main menu showed no UPDATE AVAILABLE; Settings > Updates > Check now
found it. Cause: the automatic check ran only at start-up and at most every 6 hours (Updater.CHECK_HOURS). He had
started 0.39 about two hours earlier, when 0.39 was the newest, so the next start asked nothing.
- The check now runs at start-up and every time the main menu opens (MenuScreens.show_menu -> UpdateService.auto_check),
  at most every Updater.CHECK_MINUTES (10), and not within a minute of a try that failed. A phone keeps the game open
  for days without a new start, so asking only at start-up would miss releases there anyway.
- Automatic checks are quiet (UpdateService.quiet): no CHECKING panel on the menu, and the menu is redrawn only when
  what it shows about updates changes (MenuScreens.update_signature), so nothing moves under a finger.
- Settings text and PRIVACY.md say when the game asks GitHub. tools/update_check.gd has `auto=<minutes>` to try the
  automatic check against the live release (as=0.39 auto=120: asks, offers 0.40; auto=5: asks nothing).
- 0.39 and 0.40 keep the old rule, so the first update away from them may still need Check now (KNOWN_ISSUES.md).
## Adventure picture choice and regional Journey pictures (2026-12-06)
Thomas's phone playtest of 0.40: he missed the paged picture view of adventures on the champion-first setup page and
wanted Journeys shown the same way, with background art, after setting up his champion.
- The setup page opens on the champion (Relics, Stars, Mark, Gameplan); the Adventure tab is gone. CHOOSE ADVENTURE
  (CHANGE ADVENTURE once chosen) in the footer opens the paged picture choice (src/ui/adventure_picker.gd).
- Page 1: the champion's Journey, its four legs as tall picture tiles (story, adventure, first-clear reward, DONE /
  CHOSEN / locked). Then every adventure the champion can take as picture tiles, as many per page as fit (4 x 2 on a
  phone, 3 x 2 on the 1280 layout), Nightmares on their own pages. Arrows, page dots, Journey/Adventures/Nightmares
  chips, finger or mouse swipes and the wheel turn pages. The chosen tile's picture becomes the screen backdrop.
- 72 regional pictures (OpenAI medium, $2.51): four per region for the 9 base regions, the 6 Worlds Beyond sets and
  the 3 Astralab realms, one per Journey leg (setting out, a trial, the enemy stronghold, the legendary place). Shared
  by every champion of the region and free for future adventures (RegionArt.find). Phones get them in the art pack.
- Tests: tests/suites/adventure_picker.gd, adventure_setup.gd (updated), tests/test_region_art.py; real taps and a
  swipe in tools/adventure_start_check.gd (PC and phone layouts: 0 failures).

## Star powers rebuilt, batch 1: base champions (2026-12-06, thread "Rewrite star powers for all champions", overhaul Phase 2)
- tools/star_rewrite.py (framework, apply/--check/--list) + one design module per pack (tools/star_rewrite_base.py now;
  _exp1, _beyond, _astra follow). It rewrites the six star powers of every listed champion in place by id, renames
  the constellation nodes and writes the signature items. Run it LAST, after any script that rewrites star powers or
  constellations (star_powers_rework, star_uniqueness_pass, balance_astralab, beyond_batchN...).
- Style (Thomas approved the six examples, 08:29): 1/3-star = level-up head start + an engine (3 replaces 1), 2-star =
  Game Start +1 mana gem + a small perk, 4-star = a rule change of the champion's mechanic, 5-star = a signature card
  item on the champion card (keyword + stats, `<pack>:sig_<champion>`) + an ongoing team effect (replaces the old
  "when summoned grant +1|+1 and a keyword" stars and the 5-star champion draw cards), 6-star = capstone.
- Engine words: op echo, op share_keywords, op mirror_strongest, `max_power` filter, keyword rules frostbite.shatter and
  deep.threshold (EFFECT_ENGINE.md). Tests tests/suites/star_rewrite.gd, tests/test_star_rewrite.py.
- tools/star_uniqueness_pass.py now skips rewritten champions; tools/uncap_pass.py covers their star powers
  (no per-round caps except triggered draws).
- Batch 2 (PR 152): Expansion 1, tools/star_rewrite_exp1.py (27). Batches 3 and 4: Worlds Beyond
  (tools/star_rewrite_beyond.py, 60) and Astralab (tools/star_rewrite_astra.py, 18, game only, no .astrapack export).
  All 145 champions now use the new style. Signature item keywords must be base keywords (the pack loader refuses
  pack keywords on items; star_rewrite.py reports it). tests/suites/star_uniqueness.gd is gone (all its tests were for
  the old Worlds Beyond stars); star_rewrite.gd fires all six stars of every Worlds Beyond and Astralab champion.
- Icons: every star power (870) and signature item (145) has a new picture (OpenAI low, $25.80, spend_log.csv).
  Prompts come from tools/art/star_motifs.json (one emblem motif per base, Expansion 1 and Astralab champion; Worlds
  Beyond keep themed_star_motifs.json) + the star's name, what it does and a rim by star number (make_art_list.star_prompt).

## Test run split into three parts on GitHub (polish thread, 2026-12-06)
The Godot suite passed 31,000 checks and one process no longer fitted in a GitHub runner's memory: the job was killed
(exit 143, "runner received a shutdown signal") on main and on every pull request, and once hung for 40 minutes with
no log. tests/run_tests.gd now takes `TEST_SHARD=<part>/<parts>` (its own tests are dealt out one by one, the suite
files one file at a time, in name order) and prints its peak memory; tests.yml runs three parts side by side
("Godot tests (part N of 3)") and keeps the required check "Godot headless test suite" as a summary job that is green
only when every part passed. tests/suites/test_shards.gd checks that the parts cover every entry exactly once.

## 0.40 phone playtest: hand, spells, result screen, battle stops (2026-12-06)
- Hand at a glance: each resting hand card shows its name on a ribbon under the cost gem (fitted to the part the next
  card leaves uncovered) and units their Power|Health; spells, equipment and landmarks get a ribbon in their own colour
  and a tag ("BURST SPELL", "EQUIPMENT", "LANDMARK"). src/ui/hand_peek.gd; hidden while the card is lifted. The
  spell keystone on every card frame is bigger and filled with its speed colour.
- A hovered hand card rises far enough to show whole (HAND_LIFT 108, touch 118); the hover panel's card is bigger
  (250x350, touch 296x414).
- Touch layout: a tap on a hand card opens the full card view with PLAY (CardZoom action; main.hand_tap_shows_card,
  open_hand_card, hand_action, use_hand_card). Drag still plays at once; the opening hand and a card picked for
  targets keep their taps; Settings > Controls "Tapping a card in your hand" (hand_tap: details/play). Keys and
  mouse clicks play as before.
- Result screen (TableMoments.ResultScreen) covers the whole screen, edge margins too, with the feats in their own
  row (FLAWLESS from result_of, DOUBLE KILL... from the last move's callouts via add_feat, kept across redraws in
  main.end_feats) and its own buttons (main.result_actions: CONTINUE/RESULTS, AGAIN + MAIN MENU, BRACKET...). No
  floating callout or combo counter over it any more; the banner punch is 1.18x.
- Adventure map: an open stop is entered at once; a battle further on still shows its preview; Settings > Gameplay
  "Battle details before going in" (stop_preview, off) brings the box back for open battles.
- Tools: tools/hand_shot.gd (rest/hover/tap, spells), tools/feel_video.gd (movie writer demo). Tests:
  tests/suites/phone_hand_result.gd, poc_adventure_feel (preview with the setting on).




## PC full screen: clicks land where things are drawn, 1080p window (2026-12-06, thread "Fix PC fullscreen click misalignment")
Thomas: on the PC in full screen, buttons and clicks were out of step; he wants the PC version to be 1080p by default and work normally.
- Cause: main.fit_window_shape (the screen-shape fit from 0.36) changed the root Window's content scale inside its size_changed signal. Godot emits that signal in the middle of Window._update_viewport_size, so the rest of that update attached the picture to the screen with the old scale's rectangle. Going full screen from the 1280x800 window on a 1920x1080 monitor, the game was drawn 1728 px wide, 96 px in from the left (cards and art 10% narrower, black bars), while clicks were mapped over the whole screen: up to 96 px off near the edges. Same on 21:9 and 4:3 screens.
- Fix: the signal is connected deferred, so the fit runs after Godot's update. The real game opens its window at 1920x1080 (default window_size), shrunk to fit the screen with its title bar and keeping 16:9 (SettingsModel.window_fit); tools keep their own window. Phones are unchanged (TouchInput.fit_window, no window code on mobile).
- Checks: tools/fullscreen_click_check.gd captures the real X screen (ImageMagick import) and compares it with the game's picture placed where input puts it, for 1920x1080, 2560x1440, 1024x768, 2560x1080 and 1280x800, plus a battle and the card library at 1080p, and clicks a home tile at its drawn centre: 6 failures before the fix, 0 after. Before/after pictures in docs/screenshots/fullscreen_1080p/. Tests: tests/suites/window_1080p.gd.
## Signature relics and Champion Marks rebuilt, 6-star Marks (overhaul Phase 2, 2026-12-06)
- Thomas: signature relics and Marks follow the overhaul style (repeating effects, keyword givers and twists,
  build-around), with a second, stronger Mark for the 6-star slot. All 145 champions, Astralab included (game only).
- One kit per champion in tools/kits/<pack>.py (base, expansion1, beyond, astra; helpers in tools/kits/fx.py):
  - signature relic: a steady engine around the champion's own plan (Round Start Fleeting copies of its key card,
    keyword twists such as Frostbite/Stun dealing damage, per-event growth);
  - 3-star Mark (keeps its id, name and flavour, so saves keep it): a team keyword giver or a twist;
  - 6-star Mark (new, `<pack>:mark_<champ>_6`, legendary, 500 stardust + 150 gemstones): a big build-around.
- tools/signature_relics.py edits each champion's signature relic in place by id (text after "<Name> only.",
  abilities, champion field; rarity, art and ids unchanged). tools/champion_marks.py reads the kits for both Mark
  rows. Both run uncap_pass on what they write: no per-round caps except triggered draws and self-looping copies.
- Schema: keyword_rule keyword may be "frostbite" or "stun" (damage twists, on "enemies").
- tools/mark_sim.gd takes piece=mark|mark6|relic. Sims (8 battles a side, base + Expansion 1, with vs without):
  relic 57.6% -> 67.5%, 3-star Mark -> 67.0%, 6-star Mark -> 73.3% (the old Marks gave about +5.5 points).
  Worlds Beyond + Astralab (78 champions): relic 59.5% -> 67.8%, 3-star Mark -> 67.5%, 6-star Mark -> 75.2%. Every piece
  fires; no piece loses more than 2 of 8 battles (noise at this size).
- Tests: tests/test_signature_relics.py (--check, one kit per champion, no repeated text), champion_marks tests
  (exactly one 6-star Mark per champion), tests/suites/champion_marks.gd (Veyra, Kessa, Teremun/Linnet updated).
- Pictures: relic names were kept, so their pictures still fit; no repaint was needed.

## Items batch 2: 400 new card items in every pack (2026-12-06, thread "Add 400 new card items", overhaul Phase 2)
Thomas asked for many more card items (68 -> ~470) with playstyle variety, effects tied to champions and subtypes,
keyword givers and twists, items that grant Siege, and game-breaking legendaries, split over every pack. 400 in all:
326 below plus 74 subtype items (tools/items_batch2/subtypes.py, on the subtypes of PR 144).
- Designs: tools/items_batch2/<pack>.py (base, expansion1, astra, beyond; small builders in kit.py); run
  `python tools/make_items_batch2.py` to write each pack's content/<pack>/items/items_batch2.json and the picture
  looks in tools/art/item_looks.json (make_art_list.py reads them). `--check` reports drift.
- Base 150: one item per base champion that feeds its own counter or plan (offered only in that champion's runs),
  36 keyword givers (Elusive, Double Attack, Muster, Herald, Afterimage, Thorns/Bloom/Sunder/Ember/Brood stacks...),
  15 keyword twists (keyword_rule for the rest of the battle: Impact, Frostbite, Stun, Vulnerable, Corrupted, Wither,
  Tough, Fury, Lifesteal, Regeneration, Overwhelm, Ephemeral, Barrier, spells, Gloom), 11 spell items (Siege Sigil,
  Battering Glyph, Trebuchet Rune legendary, ally and enemy spell riders), 12 equipment/landmark items, 5 champion
  items, 22 playstyle items and 9 legendaries (Eclipse Diadem, Phoenix Ember once a battle, Grand Orrery...).
- Expansion 1 37 (27 champion-tied on Fortune, Guard/Hunt, Gambits, Knots, Masks, Seasons, Volley, Recruit...),
  Astralab 47 (game only; 18 champion-tied, each pack's own keywords, a Siege glyph and a legendary per pack),
  Worlds Beyond 92 (60 champion-tied, the sets' keywords, a Siege glyph and a legendary per set).
- Engine: item `subtypes` and `fits` (CardDB._item_fit), offer rules `champions`/`requires`/`synergy`/`weight` and
  AdventureRun.ITEM_NOT_OFFERED (upgrade, burden, bonus_star, star_signature: the star rewrite's 5-star signature
  items stay out of random offers); the item pool for support items no longer hands out burdens. The validator takes
  pack keywords on items and lets targeted spell items name "chosen". keyword_rule may name frostbite and stun in
  the schema (they were in vocabulary.gd already).
- Draws on repeating triggers carry "Once per round"; nothing else is capped (Thomas, 11:44).
- Tests: tests/suites/items_batch2.gd (every new item validates, fits some collectible card and plays; fit rules;
  Siege at the Nexus; offer rules; a champion item feeds its counter; a keyword twist), tests/suites/items_subtypes.gd.
- Subtype items (74: base 27, Expansion 1 12, Worlds Beyond 26, Astralab 3 per pack): each fits one subtype
  (field "subtypes") or pays off for it (with_subtype, subtype_count, event_card_subtype, draw/recruit/conjure by
  subtype), and is offered only when the deck holds enough of that subtype (requires/synergy on the subtype id).
  Pack subtypes (alien, samurai, templar...) are used only inside their own pack; Expansion 1 uses base subtypes.
- Icons: 400 OpenAI pictures at low quality ($10.12, ledger art/openai_run/items_batch2_ledger.jsonl), shrunk to
  art/items/<pack>--<item>.jpg. Two looks were re-worded after moderation blocks (word weapons as objects softly).

## Tests give their memory back (polish thread, 2026-12-06)
Where the 14 GB went: tests run outside the scene tree and never see a frame, so every page a test's UI redrew
(queue_free waits for a frame) and every UI a test left behind stayed until the end of the run. tests/run_tests.gd now
frees every node that hangs on nothing after each test (free_leftovers: Node.get_orphan_node_ids, the ones from before
the first test are kept). Measured here, same checks and 0 failures before and after: part 1 of 3 from 7.1 GB to
1.4 GB, part 2 from 4.2 to 1.0, part 3 from 7.1 to 1.3; the whole suite in one process 1.9 GB (31,731 checks, 959
tests, 9 minutes). The three parts stay (they finish in 3 minutes side by side); the memory guard now warns from
3 GB and stops from 6 GB. A frame between tests was tried first and dropped: it also runs every deferred call the
UIs queued, which changed what two tests saw.
## Overhaul relics: ~300 new, 30 legendaries, 24 dull relics rewritten (2026-12-06, gameplay overhaul Phase 2)
Thomas: relics should grant keywords and twist how keywords work, follow the inspiration game's relic philosophy
(common = small edge, rare = repeating effect, epic = build-around through the champion, synergy-gated offers), add
game-breaking legendaries for Nightmares, and upgrade the dull ones. Built by tools/relics_batch2.py from the design
tables in tools/relic_designs/ (base.py, exp1.py, beyond.py, astra.py, upgrades.py; helpers in dsl.py).
- 300 new universal relics, split by Thomas's pack rule: base 85 (75 + the 10 for Studio Champions, which is not a
  bundled pack), Expansion 1 50, Worlds Beyond 105 (17 per set + 3 pack-wide), each Astralab pack 20 (game only, no
  .astrapack export). Rarities: 74 common, 113 rare, 83 epic, 30 legendary. Files: `<pack>/relics/relics_batch2.json`.
- About a quarter give or twist keywords with op keyword_rule (Corrupted/Wither/Frostbite/Stun/Impact/Gloom and more);
  pack-keyword relics carry `requires` (2-3 cards with that keyword in the deck) so they are only offered to decks
  that use them, and every relic names a `synergy` bucket tag that raises its offer weight.
- Legendaries drop only from Nightmare final bosses and secret bosses (a choice of 3 after the boss's own reward) and
  the Weekly Cache's new top tier (450 embers; economy.json, Vault.DEFAULTS). One per champion (Phase 1 rule).
- 24 of the 57 old universal relics that did one small thing were rewritten in place (guarded by their old text).
  Old tests that read Rime Pin, Briar Bracer and the Whetstone rank fallback were moved to the new texts.
- Engine: `you_heal` now carries the healing done as event_amount; relic `start_bonus` rerolls/revives apply at run
  start; relic `after_win` is paid like a power's; the validator accepts relic start_bonus.
- No per-round caps except on triggered draws (tools/uncap_pass.py --check: 0). Card wording check: 0 problems.
- Tests: tests/suites/relics_batch2.gd (counts per pack, validator, universal pool, legendary offers only at
  Nightmare/secret bosses and the cache, requires gates, three keyword-twist relics by number, and every new or
  rewritten relic in a 7-round AI battle: no engine error, 290 of 324 fire; the quiet ones need a champion, landmark,
  subtype or keyword the test deck did not draw).
- Art: looks in tools/art/relic_looks.json (base, Expansion 1) and tools/art/themed_looks/<set>.json "relics"
  (Worlds Beyond, Astralab). 300 OpenAI pictures in art/relics/ ($9.73: epic and legendary at medium, common and rare
  at low; ledger /mnt/project-files/art/openai_run/relics_batch2_ledger.jsonl, contact sheets art/relics_batch2/).
## General reward cards and the open card pool (2026-12-06, thread "Write general cards and support cards", overhaul Phase 2)
- 300 new general cards, original designs, spread over every bundled pack (Thomas: new content goes into all packs):
  base 85 (tools/general_cards_base.py), Expansion 1 50 (tools/general_cards_exp1.py), Worlds Beyond 105, 17-18 per
  set (tools/general_cards_beyond.py), Astralab 20 per pack (tools/general_cards_astralab.py). Each script writes its
  own fragment `<pack>/cards/general_overhaul1.json` through the shared helper tools/overhaul_cards.py (Batch: id/name
  clash checks, picture subjects into tools/art/overhaul_card_looks.json or the set's themed_looks file, a curve report).
- They build on each region's or set's own subtypes and keywords (Drones, Samurai, Templars, Foxfire, Detention,
  Despair, Petrify...); about half of the new units do something when summoned; damage spells in every region print
  Siege (they may hit the enemy Nexus). All are player cards on the curve (0.8 floor; most 0.95-1.45).
- Open card pool (src/adventure/adventure_run.gd `_pool`, `_open_cards`, `champion_cards_in`): cards with
  `reward_pool: true` join every adventure's card pool, and champion cards (`support_of: <champion id>`, for the
  coming support cards) join the runs of that champion only. `champion_card_chance` (default 50) swaps one offer
  slot for a champion card when none is offered; an adventure can opt out with `open_card_pool: false`. Schema,
  validator (support_of must name a champion), CONTENT_SCHEMA.md, tests/suites/open_card_pool.gd.
- Art: 300 medium OpenAI pictures ($10.47, spend_log.csv), display copies in art/cards; contact sheets in
  /mnt/project-files/art/general_cards1/.
- Tests: tests/suites/overhaul_general_cards.gd (every pack has its cards; every general card can be played on a
  plain board and the round then turns over).

## Enemy powers on the stop preview, champion Record tab (2026-12-06, thread "Show enemy powers and champion stats")
Gap list #6 and #7 (Thomas approved): the stop preview listed enemy powers as text only, and the champion page had no record of a champion's runs.
- Stop preview (src/ui/adventure_feel.gd): the enemy's style (archetype chip, the foe's style line) and deck at a glance (units/spells, average cost, its three most common keywords) under the stop's name, then ENEMY POWERS: each power and the stop's enemy effect as a round painted icon (red ring for powers, violet for the stop effect, a drawn crest when there is no picture) with its name and full words. The words below keep the Nexus, growth and reward lines (AdventureScreens.node_details(n, drawn=true) leaves out what is drawn). AdventureRun.stop_enemy_powers(n) lists the same powers encounter_config() gives the enemy (foe, adventure, mutators, effect); AdventureFeel.enemy_brief/deck_summary are pure.
- Holding a finger on a battle stop (or right-clicking it) opens its preview even when a tap goes straight in (stop buttons carry meta preview_stop; main.zoom_at falls back to AdventureScreens.preview_at). Settings text updated.
- Champion page Record tab (src/progression/champion_stats.gd, pure): wins, losses, win rate, adventures cleared, Nightmare clears from Progression.record(id)["adventures"] (kept for good), the best adventure (Nightmares first, then difficulty), recent-run numbers from the run history (battles won, damage, biggest hit, fastest win in rounds, last results) and every adventure with its won/lost. A "N wins, M losses" chip sits by the stars. The champion tabs now wrap (HFlowContainer "ChampionTabs") so seven fit on 1024-wide pages.
- Checks: tests/suites/stop_preview_record.gd; screenshot/scroll_check scenario champion_record; scroll_check 0 problems at 1280x800, 1024x768 and 1733x800 touch.
## Champion support cards (2026-12-06, thread "Write general cards and support cards", overhaul Phase 2)
- 580 new cards, four for every one of the 145 champions, built on that champion's own engine words, keywords,
  subtypes and tokens (Fortune, Graft, Reflect, Knot, Foxfire, Venom, Detention, Despair, Awakening...): base 160
  (tools/support_cards_base.py), Expansion 1 108 (tools/support_cards_exp1.py), Worlds Beyond 240
  (tools/support_cards_beyond.py), Astralab 72 (tools/support_cards_astralab.py, game only). Each prints
  `support_of: <champion id>`, so it only shows up in that champion's runs (open card pool above). Every card is on
  the curve (0.8 floor); triggered draws on repeating triggers keep a once-a-round limit, nothing else is capped.
- Each champion's `support_cards` (what it brings as a support or duo champion) are now its two best own support
  cards: tools/support_cards_pick.py (one unit and one other card, rare first, then curve ratio; `--check`). Re-run it
  after the support card scripts or anything that rewrites champion files (balance_astralab.py, astralab_court.py
  and the roster batches write their own old picks). Note tools/foes_packs.py reads support_cards for pack foe pools:
  re-check the enemy deck line (validate_content.py) if it is re-run.
- Art: low quality OpenAI pictures (base 160 $3.00, Expansion 1 108 $2.09, Worlds Beyond 240 $4.58, Astralab 72),
  logged in spend_log.csv; display copies in art/cards.
- Tests: tests/suites/overhaul_general_cards.gd also plays every support card on a plain board (a Volley opens an
  attack, so the loop confirms blocks); describe.gd names subtype counts.

## Smaller starting decks (2026-12-06, thread "Write general cards and support cards", overhaul Phase 2)
- tools/smaller_decks.py cut all 145 starting decks from 24-40 cards to 20 (122 at exactly 20; 23 keep 21-23 because
  their champion copies, champion spells and the cards their champion or its level rewards name all stay). Copies of
  the cards with the most copies go first, generic (shared by many decks) and weaker cards before the champion's own.
- The 731 cut cards are listed on each champion as `reward_cards`: AdventureRun._pool adds them to the card pool of
  that champion's runs (main, second or support) and champion_cards_in counts them as its own cards.
- tools/card_power_pass.py rebuilt the foe copies of the starting decks from the smaller decks (two adventure stops now
  use base:foe_starter_lio / base:foe_starter_hessa, since the cut starters average over the enemy deck line).
- Tests that pinned old deck sizes or contents now take 18-23 cards (roster suites, skarn_lio_balance, six_star
  Kettu); skarn_lio_balance games last past round 6 (was 7); ai_upgrade margin 5 (was 8: 20-card decks leave less
  room to outplay); take-back test seed 2024 (the first Ashen Road battle ends by round 3-5 now). New suite
  tests/suites/smaller_decks.gd.
- Re-run tools/smaller_decks.py (then tools/card_power_pass.py) after anything that rewrites starting decks.
## Move saves between PC and phone (2026-12-06, thread "Move saves between PC and phone")
- Settings > Saves (src/ui/saves_tab.gd) exports the whole profile in use: the profile, the adventure in progress
  (mid-battle too), match history and run history. "Save to file" writes realmsworn-save-<date>.json (system file
  picker on Android, as Packs > Browse); "Copy as code" puts the same save on the clipboard as `RWSAVE1.` + base64 of
  the gzipped JSON (a fresh profile is about 2 KB). "Open a save file" / "Paste code" read one back.
- src/save/save_transfer.gd (no UI, tested): bundle/to_text/to_code; read() treats imports as untrusted (size cap
  32 MB, format and versions, newer saves refused with "update this copy first", every profile part the game reads
  as a dictionary or list, champions/currencies/adventure records, the run's status/deck/powers/relics, history
  entries), then SaveSystem.migrate brings old profile versions up. Nothing is written until the player confirms on
  a summary (champions levelled, adventures won, battles, adventure in progress, packs this device lacks).
- apply() backs up this device's files to <save root>/import_backups/<profile>_<time>/ first (newest 5 kept), keeps
  the device's display/sound/accessibility/controls/updates settings unless the box is unticked (gameplay settings
  come with the save), notes profile["imported"], and main.use_profile reloads everything. "Undo last import" puts
  the newest backup back. A sandbox save only imports into the sandbox.
- Tests: tests/suites/save_transfer.gd (round trips by file and code, wrapped codes, 20 kinds of damaged or newer
  saves, migration, sandbox rule, backups capped, undo, and the Settings tab end to end).



## Gap check fixes: combat tricks, effect gaps, deck view (rules 3, 2026-12-06)
Thomas asked what players of the genre would expect that is missing; this section builds gaps 3, 4 and 5 of that list
(memory player-expectation-gaps.md; save transfer, AI, stop preview, champion stats and studio leftovers are other threads).
- Combat tricks go back and forth (Combat.RULES 3): blocking is the defender's pass; after spells resolve in a fight
  both sides may answer again and the fight starts on two passes in a row (Combat._pass, _fight_left). Rules 1-2
  battles replay with the old window. The combat preview runs the fight out after a predicted spell.
- Effects: op `unequip` (back to hand, destroy, steal) with target kinds `*_equipped_unit`; `summon` places landmarks
  (param kind board_card); counter `spells_cast_round`; copied spells keep every target (rules 3); a Nexus at 0 ends
  the game between triggers (rules 3). Vocabulary, schema, both validators, studio pickers and AI scoring updated.
- Deck and graveyard view: tap either deck pile in battle (src/ui/deck_viewer.gd, panel "DeckView", main.toggle_deck_view):
  your deck sorted by cost (never in draw order), what each side played, each side's fallen units; the enemy deck
  shows only its size. Shares the right side with History.
- Tests: tests/suites/gap_rules3.gd (17 tests: the trick window under rules 1 and 3, two bots finishing a rules 3
  battle, copies, mid-chain win, unequip into hand/destroy/steal and death from lost Health, target kinds, AI score,
  landmark summon, the round spell count, deck view data and panel), tests/test_content.py (summon/unequip validation).

## Keyword buffs (2026-12-06, gameplay overhaul Phase 3)
Thomas: buff the current keywords since enemies get stronger, so every archetype is worth building (all packs,
Astralab in the game only). tools/keyword_sim.gd measured every keyword in bot battles: each follower of 20 champions'
starting decks gets the keyword (harmful ones go on the foe's followers), 320 battles per row, read in stat points per
follower against +1|+0 ... +2|+2 rows. About 30 keywords played far below what cards pay for them
(tools/card_curve.py KEYWORDS). Report: docs/balance/keyword_buffs_2026-12-06.md.
- Engine (combat.gd, rules version 4 = Combat.KW_RULES, so battles saved under older rules replay unchanged): Challenger strikes the
  enemy it pulled first, Fearsome/Brash need 4+ Power/Health to block, Overwhelm +1 on every Nexus hit, Fated grows
  every time (no round cap), Hallowed +1|+0 for good, Lurk grows in hand and deck, Gloom wakes at half the Nexus
  maximum (or 10), Augment +1|+1, Evolve counts itself and needs 5, Attune 2 spell mana, Regeneration also +0|+1,
  Fury +2|+2, Formidable +0|+1 per strike, Vulnerable takes 1 more damage. AI combat math knows the Challenger and
  Overwhelm changes; its keyword worths moved with them.
- Ability keywords: tools/keyword_buffs.py rewrites 34 keyword texts/abilities in every pack in place by id and keeps the
  old abilities as `abilities_before` {rules: 4} (Combat.keyword_abilities picks them for older battles): Scout,
  Warcry, Oathbound, Mantle, Martyr, Inspire, Echo of Legend, Spellbound, Grudge, Momentum, Afterimage, Undertow,
  Pickpocket, Omen, and Worlds Beyond Iai, Psi, Vigil, Carrion, Riddle.
- Result (same battles, old rules against new): the buffed keywords went from about +0.2 to about +0.9 stat points per
  follower on average (Regeneration 0.5 -> 1.8, Fearsome 0.2 -> 1.2, Scout 0.5 -> 1.3, Afterimage 0.3 -> 1.1). The
  foes' printed keywords got the same buffs, so the plain baseline fell from 58.1% to 55.3% wins; to keep the
  player ahead, Power Fantasy levels now give the player side keyword rules (`keyword_rules` in power_levels.json):
  Story (the default) Impact, Lifesteal and Overwhelm +1; Heroic adds Fury, Barrier and Gloom; Mythic adds Tough,
  Regeneration, Ephemeral and Deep.
- The pack keyword changes raised three Necropolis foe decks and two pack-adventure hidden bosses over the enemy deck
  line: tools/foes_packs.py and tools/pack_adventures.py were re-run (small deck swaps only).
- BatchSim (Simulation screen, tournament bot games) now plays the current rules; it ran rules 1 before.
- Tests: tests/suites/keyword_buffs.gd (each engine change under rules 4 and the old behaviour under rules 3, ability
  keywords and abilities_before, Power Fantasy keyword rules), tests/test_keyword_buffs.py (the pass is applied).
- Not changed (for the balance pass): card_curve keyword weights (so enemy deck lines did not move), Quick Attack and
  Tough (a bit under their cost), SpellShield/Titanic (situational against these foes), Deep (strong, and stronger
  with 20-card starting decks).
## Smarter enemy AI, part 2 (2026-12-06, thread "Make the enemy AI smarter")
- Gap 2 of the player-expectation check: the enemy now handles the situations it used to fumble. All of it lives in
  src/ai (combat.gd and effects.gd untouched) and reads only public state and its own cards.
- Every level: on a full board it replaces its least valuable unit or landmark (never a champion or a unit in a fight)
  with a clearly better card, using the engine's own `replace` play (`AIPlayer._play_actions`, `_replace_victims`,
  `_replace_cost`; only when the new card is worth at least double and 4 more). It swaps equipment for a clearly better
  piece (the old one returns to hand, Forging is lost; `_score_equipment`). Mill is worth more when the enemy deck will
  run dry before the game is likely over, and double when its own cards read `enemy_deck` (`_plan_reads`; evaluate()
  also counts every milled card then). Own discards cost less from a full hand. Landmarks are worth their round effects
  and their countdown payoff, more as the countdown nears 0 (`_landmark_worth`, also used for playing and destroying
  them). Units and landmarks that hold a win_game effect are worth more on either side, much more as their owner nears
  the win (`Goals.win_threat`), so removal and blocks go after the player's win conditions.
- Normal and Hard: the round's mana plan (`_add_plan`, `_best_rest`): each play is ranked with the best set of other
  good cards it still leaves mana, spell mana and board room for (so 2 + 3 beats a lone 5-drop when that is worth
  more), and spells to the enemy Nexus that together with the board's attack are lethal get a large bonus (two
  3-damage spells finish a 6-Nexus enemy). Normal tries its best three plays on a copy and adds how far they move its
  win conditions and level-ups along (`_goal_lookahead`, only when it has such goals). Easy keeps the plain one-card
  choice (plus the full-board, equipment and value fixes).
- Tests: tests/suites/ai_smarter.gd (8 tests, 38 checks; the pre-change AI fails 12 of them).
- Sims (tools/foe_sim.gd, 90 base foes x 8 champions x 3 battles, level 1, no foe powers, Story + weaker; the player bot
  held at the old AI with the new `player_ai=` option, the enemy level with `ai=`): player wins vs Easy 84.4% -> 84.0%,
  vs Normal 75.8% -> 76.2% (noise about 1%), so Normal is not harder. AI against AI over base starter decks
  (tools/ai/ai_versus.gd; new options `vs=` / `a=` take another AI script, `seed=` another sample): new Normal vs old
  Normal 209-189 over two samples (control, old vs old: 105-93 on the first), Hard the same as its control. The new
  moves rarely come up between starter decks (about 3% of plays replace on a full board; equipment swaps are rare);
  they matter in the board states players make (full boards, equipment decks, landmark and deck-out plans).
- Still open (KNOWN_ISSUES.md): no plan that spans several rounds; Hard still assumes the player answers only with
  blocks.

## Champion kit audit (2026-12-06, thread "Audit champion kits for fit", overhaul Phase 3)
Thomas asked whether any champion has a kit that doesn't fit it. New checker `tools/kit_audit.py` (in CI via
tests/test_kit_audit.py) reads each champion's plan from its own cards (every form, level-up counters, tokens,
subtypes, keywords and what their definitions do, champion spell, keywords its deck is built on, synergy buckets) and
scores every kit piece against it: star powers 1-6, signature relic, 3- and 6-star Marks, 5-star signature item,
champion-tied items, support cards, starting deck and declared buckets. `--dump [champion]` prints the whole kit with
each verdict; `--warnings` also lists loose fits and signature keywords. Deliberate exceptions live in its ALLOW list.
- Almost every kit already fit. Reworked: generic 2-stars ("champions +1|+0 this round") of Grask (now on ally
  deaths, his Rage), Oren, Ilse, Seren and Orrin (now a Game Start card of their own plan); Ilse's 5-star (Quick
  Attack on her first card each round); signature item keywords Nerra Lifesteal->Elusive, Mordaunt
  Overwhelm->Fearsome, Aldous Overwhelm->Lifesteal, Hessa Quick Attack->Tough; Orrin's Sigil Chalk marks a sigil;
  Lucan's 3-star Mark pays off Sanctify; Ilse's support card Matins Warden grows on her first card each round;
  synergy rows Hoshi lockdown->removal, Thessilune giants->empower, Brask lockdown->spells, Sabine bulwark->swarm.
- Starting decks: 108 of the 20-card decks still held plain engine filler (Recruit, Shieldbearer, Duelist, Troll,
  Skirmisher, and Bolt/Spark/Pyre/Iron Edge where the plan doesn't use them), often 4-6 slots.
  `tools/deck_filler_pass.py` swaps every filler copy for an on-plan card of that champion (its own support cards
  first, then fitting reward/deck cards; max 3 copies) and drops the filler from its reward_cards. Run order after
  anything that rewrites starting decks: smaller_decks.py, deck_filler_pass.py, card_power_pass.py (foe copies),
  bonus_stars_pass.py (Blessing targets).
- Not simulated yet: player decks are stronger without filler; the Phase 3 balance pass measures it.
## Studio leftovers from the gap check (2026-12-06, thread "Finish studio editor gaps")
- Value editor: a "Subtype count..." mode (`{"subtype_count": id, "in": board|enemies|hand|deck|dead}`, times and plus
  like the other modes); the hand pick (reduce cost, tax...) lists "the <subtype> cards in your hand" for every
  subtype (`hand_subtype:<id>`, studio `hand_picks()`); Describe names both (no more "?").
- Reward profiles: the last JSON-only blocks have forms: revive at full health, the comeback boon (on/off, battles,
  choices, rarity, rerolls), curse heat pay and the duo partner's XP share, relic rank numbers (scale per rank, the
  Nexus/gold fallback) and the max-level wild fragment pay, the cache's name. The GDScript validator now accepts
  and checks `curses` (the bundled profiles have it, so a copy of one failed in the studio) and the rank scale list.
  Maps: an adventure's own payout ("rewards" win/loss, used when the profile names no entry for it).
- Pack export (src/packs/pack_manager.gd): every kind CardDB loads (foes, journeys, marks, subtypes... were dropped
  before), fragment files merged, art-folder pictures of cards, relics, powers, items and keywords carried as
  images/<kind>-<name> with the entry pointed at them (imported Android textures are saved again as JPEG), music
  `.ogg` files in "files" (import checks path, size and the Ogg header). Written as a stream, one picture at a time
  (Worlds Beyond export: 297 MB peak instead of 2.4 GB). "Export without art" on the Packs screen. An Update removes
  the old copy's fragment files so entries are not doubled. Round trip checked on the bundled packs: Worlds Beyond,
  Expansion 1 and Eternal Light install from their files into an empty folder with 0 problems and keep every
  picture (707 of 707 Worlds Beyond cards). Studio Export now carries relic/power/item/keyword pictures too.
- Tests: tests/suites/studio_gaps3.gd.

## Phase 3 balance pass (2026-12-06, thread "Balance the overhaul before release")
Report with every number: docs/balance/balance_pass_2026-12-06.md. Thomas's rule: nothing on the player's side gets
weaker; the enemy side is tuned instead.
- Enemy rules version 3 (AdventureRun.ENEMY_TUNING 3; a battle that started under version 2 keeps version 2's
  numbers): star and level powers count as powers held, so a max-star champion met version 2's top Nightmare threat
  (enemy stats x2.5, 4 gems) from the first stop and won 10-25% of max-star Nightmares. NIGHTMARE_THREAT now tops out
  at enemy stats x1.7, effects x1.5, 2 extra gems; the Nightmares keep version 2's Nexus growth (NIGHTMARE_SCALING).
  Outside the Nightmares the enemy Nexus grows faster with your strength (ENEMY_SCALING per_power 8 -> 18, max 150 ->
  200), so max-star fights last longer while fresh champions meet the same enemies as before.
- Deck-outs with 20-card decks: the Hollow Archive foe had eight milling cards plus a power that milled 2 a round, and
  210 of 305 lost battles in max-star Nightmare Hollowfen were deck-outs (57 of 268 now). tools/foes_batch1.py keeps
  milling cards out of foe decks, Torn Pages and Hollow Archive mill 1 a round and hurt the Nexus instead, The Blank
  Page mills 2 (was 3). Re-running the script also redrew the 90 foe decks from today's card pool (same rules, every
  deck under the enemy deck line).
- Card rewards and shop cards add 2 copies (AdventureRun.CARD_COPIES; boss loot stays one copy), Thomas's idea
  against running out of cards. The reward prompt and the shop header say so.
- Tools: tools/balance_sweep.py splits tools/simulate_adventure.gd over several processes (shard=i/n) and adds the
  results up; simulate_adventure.gd takes enemy_ai=, threat=, nexus_mult=, scaling= (try enemy numbers without code
  edits) and prints battles lost by running out of cards.

## 0.50 release sweep (2026-12-06, polish thread)
The gameplay overhaul release (everything from PR 135 to PR 167 except new champions). Notes: docs/releases/0.50.md.
- Version 0.50 (the updater compares the numbers, so 0.50 is newer than 0.40).
- Release checks on main before and after the balance pass: start/fit/shop/drag/HUD/touch/window/click tools 0
  failures, sweeps (heavy and rich, PC and phone) 0 problems, playtest PC and phone 0 errors, studio walkthrough 597
  steps 0 failures, random play about 25,000 steps over ten seeds 0 errors.
- Fixes from the checks:
  - Reward medallions (RewardFeel.PowerMedallion): long power and relic texts were cut after three lines. fit_words
    shrinks the words (down to WORDS_MIN 9) until they fit; tests/suites/medallion_words.gd holds every bundled
    power and relic text to it.
  - Studio preview column: a tall preview (a champion with long star texts) made the page taller than a phone
    screen. The preview now scrolls inside itself (PreviewScroll). New sweep scenario "studio_champion".
  - tools/touch_check.gd follows the phone hand of PR 143 (a tap opens the card with PLAY).
  - tests/run_tests.gd removes a run left in user://test_profiles by an earlier, filtered run before it starts (a
    left-over run made two music tests fail locally: start_adventure refuses while a run is saved).
- Old saves: six 0.40 saves (two from random play, four built with stars, Marks, relics, a run on the map, a run in
  a battle, a Nightmare run) open in 0.50 and play to the end. A battle saved half way in 0.40 cannot replay its
  moves on today's cards, so main.start_run_battle restarts that battle from round 1 (the designed fallback).
  How to make such saves again: `git worktree add <dir> <old tag or commit>`, run that version's tools/monkey.gd or a
  small script there with its own save root, copy the profile folder, then `tools/playtest.gd -- only=oldsave
  old=<dir>` on the new version.
- Sizes: phone art pack 81 MB (5,501 pictures; 0.40 had 42 MB), APK about 60 MB, desktop art 673 MB (the Windows zip
  grows to about 800 MB).


## Realmsworn 2.0, astralab look part 1 (2026-12-06, thread "Rebuild the UI to match astralab")
- Research notes and timings: docs/designs/astralab_ui_research.md (gap list doc linked there).
- Shared style (src/ui/ui_theme.gd): navy title bar with a gold line, pale-rimmed panels, box buttons with gold
  chosen rims (UITheme.choice_box), gold call-to-action button, dark fields, drawn pill toggles (switch_icon).
- Menu pages use a navy starfield (Starfield mood "page"; main.ASTRAL_PAGES) instead of painted backdrops.
- Play local (src/ui/local_screen.gd): centred column, MODE / STYLE bar, a panel per side with the chosen deck as a
  wide banner (src/ui/deck_banner.gd: diagonal split of the deck's champion pictures, region badges drawn in
  code), search, two-column deck tiles, START bar. Region badges are letters until we have region icons.
- Cards library (src/ui/cards_screen.gd): group headings with counts, sizes 160-300, a Board frames toggle that
  shows each unit's board tile under it, and a details panel on the right (card, other forms, keyword chips, facts).

## Realmsworn 2.0, astralab look parts 2-8 (2026-12-06, same thread, branch claude/project-thread-xpaz25)
- Deckbuilder tiles and strip rows with cost gems and a stats box; Simulation, History, Runs and Tournament in a
  centred column (MenuScreens.centred_column). Home: the six-entry list on the left and a CardFan of the run's or
  a daily champion's cards on a galaxy sky (Starfield mood "home"); battles on a nebula sky (mood "nebula").
- VS intro (src/ui/vs_intro.gd, timings in src/ui/astral_motion.gd, which solves CSS-style cubic-bezier curves for
  tweens): Play local and every fresh adventure battle (main._run_intro: your champion and region picture against
  the stop's name, the adventure painting and its two biggest units when it has no champion). Leaves after 5 s.
- Adventure setup (adventure_setup.gd) in the Play local layout: CHAMPION and ADVENTURE banners left (tap the
  adventure banner for the picture choice), Relics/Stars/Mark/Gameplan right, START bar with EMBARK.
- Motion: hand cards lift and grow to 1.45x in 0.24 s (CardWidget.HAND_HOVER_SCALE), draws fly 0.52 s and turn
  over (BattleFx.DRAW_FLIGHT), units land 0.4 s with a 0.52 s ring, deaths shrink toward their owner over 0.55 s,
  mana fills 0.55 s / drains 0.45 s. Opening hand rises in card by card with the table dimmed (main.MULLIGAN_DIM).
  Back rows: sky-blue rim for the enemy, gold for you (TableSurface.FOE_RIM/OWN_RIM).
- Sounds: Sound.UI_NAMES (hover, flip, round, vs_whoosh, vs_impact, dial, rise) are made in code, no files.
  astralab also makes its interface sounds with Web Audio oscillators.
- Checks run: full suite, scroll_check heavy (PC + phone 0 problems), battle_fit_check, fullscreen_click_check,
  adventure_start_check, drag_check, monkey seeds. Fixed on the way: defeat page width, results chips, power
  medallion text size (shrinks once laid out), Play local list height, one file window in Settings > Saves.
- Still open: a Studio page and a phone battle were 4-10 px too tall once each in random play (not reproduced).

## Reward units come armed, items on every copy (2026-12-06, thread "Give reward units items on every copy")
Thomas: "picking a unit from a node should come with an item of [its] rarity and have your star power items upon
them" and "every copy of same card in your deck should get the items".
- A unit offered as a card reward, boss loot or a shop ware arrives with one card item of its own rarity (common
  card -> common item, rare -> rare, epic -> epic, legendary -> legendary; the nearest rarity below, then above, when
  none of its own fits). AdventureRun.roll_unit_item follows the item offer rules (never upgrade, burden, bonus-star
  or signature items; champion-only items only in that champion's runs; synergy weights) and is rolled from a hash of
  the run seed, stop and card, so the run's own random stream (and every seeded test) is untouched. Reward offers
  keep the rolls in offer.unit_items (rerolls roll again), shop wares in ware.unit_item. The reward and shop cards
  show the item (AdventureScreens.arrival -> AdventureRun.arriving_card); the prompt says "Units come with an item."
  Spells, landmarks and equipment get none.
- Items on every copy: economy item_scope now defaults to "all_copies" (AdventureRun, main and the studio switch).
  An item put on a card goes on every copy of it (matched by base card, not exact id), and a copy gained later
  (rewards, shop, support cards, draft, trader copies) first takes the items its copies already wear: the starting
  deck's level and star items, items found earlier. A new copy's own items spread back to the older copies.
  Trader burdens stay on the copy that came with one. Old runs saved with "card" keep it.
- Bonus-star items (Discovery Star acquire_items) still go on gained cards of their bucket, on top of the above.
- Balance (tools/balance_sweep.py, 145 champions, 1 run each, main vs this branch): Nightmare Ashen Road max stars
  66.9% -> 67.6%, Undercity max stars 91.0% -> 91.0%, Ashen Road level 1 66.9% -> 73.8%; fight lengths unchanged
  (within 0.3 rounds). No enemy change needed.
- Tests: tests/suites/reward_unit_items.gd; marks.gd item-scope test follows the new default.

## 2.0 release sweep (2026-12-06, polish thread)
The release of the new look (PR 165 on top of 0.50; Thomas calls it Realmsworn 2.0), with PR 169 (reward units
come with an item, items on every copy), which merged while the release was prepared. Notes: docs/releases/2.0.md.
- Version 2.0 (the updater compares numbers, so 2.0 is newer than 0.50; the Store package version becomes 3.0.0.0).
  No art changed since 0.50, so the phone art pack is the same file and phones do not download pictures again.
- Checks on main with the new UI: start/fit/shop/drag/HUD/touch/window/click tools 0 failures; sweeps at 1280x800,
  1422x800, 1934x1080 touch and 1778x800 touch (heavy, and rich at two sizes) 0 problems; playtest PC and phone 0
  errors; studio walkthrough 597 steps 0 failures; six 0.50 saves resume and play on with no battle restart
  (content did not change); random play 24,000 steps over eight seeds.
- Fixes from the checks:
  - Play local (src/ui/local_screen.gd): each deck list asked for 150 px, so a two-line message above the page made
    it 811 px tall in an 800 px window (three seeds, PC and phone). The lists now ask for one tile row
    (LIST_MIN_H). Sweep scenario "local_message".
  - VS intro (src/ui/vs_intro.gd): a picture's name label was 90 px wider than its picture, so two long names side
    by side overlapped. In a row each name keeps to its own column and takes two lines (VsIntro.name_width).
  - Settings > Saves > Paste code says so on a screen without a clipboard instead of raising an engine error
    (headless runs; found by random play).
  - Tests: tests/suites/release_200_sweep.gd.
## Realmsworn 2.0 polish, batch 2: battle motion and sounds closer to astralab (2026-12-06)
- Table: decks float and glow (src/ui/deck_stack.gd; your deck sits in the left column under your Nexus), the turn dial's moons orbit (90 s / 60 s) and its core breathes (3.2 s), a light runs along the centre line (7 s), and your hand sinks 18 px while the enemy acts (HandRise layer, 0.3 s glide).
- Hover: a lifted hand card is not shown a second time; its keyword boxes stand beside it (main.lifted_hand_rect) and the details list only what the face does not say (main.hand_inspect_text). Board cards keep the enlarged copy.
- Hits: damage numbers follow astralab's 1 s curve (HudWidgets.FLOAT_STEPS); a struck Nexus swells and flares, nudges up 5 px and shows a "-3" tag beside its number (BattleFx._land_nexus).
- Turn and token: the acting side's name plate lights (0.4 s), the attack token glows and pulses once when it arrives.
- Enemy plays: a unit, landmark or equipment the enemy plays is shown big in the middle first, turning face up, then flies to its place; the rest of the move follows (BattleFx "reveal", REVEAL_LEAD 0.7; frames: tools/anim_frames.gd -- <dir> full enemy_play).
- Sounds, all made in code: pass, token, clash, buff, debuff, keyword, resolve, explode, sweat (1 health left), flex (big boost) for battle moments picked by src/ui/battle_sounds.gd, plus back/confirm for buttons by their label (main.click_sound).
- Tests: tests/suites/astral_hover.gd, astral_sounds.gd. Full suite 38,594 checks, 0 failures; scroll_check 0 problems at 1422x800 and 1778x800 touch; hud_check bad=0 on both; battle_fit_check 0 failures; monkey 2,500 steps 0 errors.

## Realmsworn 2.0 polish, batch 3: starting deck view, rising hand, more sounds (2026-12-06)
- Starting deck (Thomas: "we do need a way to see a champion starting deck"): the adventure setup page has a Deck tab (menus.starting_deck_view, shared with the champion page's Starting deck tab): a count line by card kind, every card once with its copies, cheapest first, click/tap to read it full size. Screenshot scenario setup_deck (in scroll_check).
- Hand: with the pointer on it the whole hand rises to show the cards in full (astralab), the hovered card lifts and grows from there and ends where it did before; it sinks 0.12 s after the pointer leaves and stays up through a redraw while the pointer is still on it (main.set_hand_peek, hand_peek_px; CardWidget.small_lift marks the opening hand). The name ribbons hide while it is up.
- Sounds (made in code): tabs (UITheme.tab marks the button), switches and drop-down lists anywhere (main._sound_control on node_added), a soft swell on a new screen, card added/removed in the Deckbuilder.
- Tests: tests/suites/starting_deck_view.gd, astral_hover.gd (rising hand). Full suite 38,809 checks, 0 failures; scroll_check 0 problems at 1422x800 and 1778x800 touch; phone monkey 2,500 steps 0 errors.

## Realmsworn 2.0 polish, batch 4: "pick one" choices, overkill, story choice boxes (2026-12-06)
- Battle choices (Conjure, Foresee, level-up paths, Gambit) look like astralab's "pick one": no boxed panel; the table dims (0.22 s), a title and one line sit over big cards (main.CHOICE_CARD 200x280, shrinking when many) on the centre line, and the cards rise in (0.34 s, 28 px, 0.9 -> 1 with a little overshoot, 0.06 s apart) once the move's own animations are over (main._start_choice_rise waits up to CHOICE_WAIT_MAX for BattleFx.duration). A redraw of the same choice does not replay it (choice_seen). Hovering a choice card shows its keyword boxes beside it without a second copy (choice_widgets, choice_card_rect). Screenshot scenario "choice" works again (the enemy keeps its hand and passes at once).
- Overkill (astralab's "thrown"): a strike that leaves a unit OVERKILL_BY (3) or more below 0 Health throws it spinning off the table (BattleFx death step "thrown", _thrown, full effects only) with a code-made thump-and-whistle (Sound "overkill", BattleSounds.moments now reads the move's Combat.fx strikes). Frames: tools/anim_frames.gd -- <dir> full overkill (fx_demo_step 19).
- Event outcomes and trader services are astralab choice boxes (UITheme.option_box, split_option): the choice in the display font over a gold line of what it does or costs, gold rim on a warm fill under the pointer, a red line when it cannot be picked. The buttons keep their whole text, so tools still find them by it.
- Tests: tests/suites/astral_choice.gd.

## Realmsworn 2.0 polish, batch 5: sandbox lab and tutorial coach (2026-12-07)
- Sandbox Battle lab in astralab's sandbox layout (src/ui/sandbox_screen.gd): a GAME panel (mode chips Vs bot/Hotseat, Start from, Attacks first, Seed + Random, PLAY, Unshuffled decks switch, Clear setup), one panel per side (deck, Nexus/Mana gems/Spell mana fields, AI style/level for the opponent, BOARD n/6 and HAND n/10 zones showing their cards, powers list) and a card picker on the right (search, cost chips, at most PICK_MAX cards). Click a zone to aim the picker (target, set_target), a picker card adds there (add_picked: board takes units and landmarks only, zones stop at LIMITS), a placed card is taken out by a click (take_out). Only the powers lists are lazy OptionButtons now (tests/suites/game_speed.gd expects 2).
- Tutorial coach (astralab's tutorial rings what it teaches): Tutorial.point_of(step) picks mana / ring / hand / token / board / enemy_nexus from the step's wait and words, or a step's own "point" ("" for none); main.coach_target finds it and CoachRing (CoachPoint) breathes a gold ring around it, following its place each frame (calm with effects off or reduced motion). The coach panel (CoachPanel) now sits over the left end of the enemy row, clear of the Nexus column.
- Bigger resting hand: looked at and left as it is (it costs table height; the whole hand rises on hover since batch 3). Hand, card and battle motion code belongs to the thread "Make cards feel weighty and alive" from 2026-12-07.
- Tests: tests/suites/sandbox_lab.gd, tutorial_coach.gd.

## Realmsworn 2.0 polish, batch 6: Studio home like astralab's workshop, astralab form controls (2026-12-07)
- Studio CONTENT tab (src/ui/studio_overview.gd, kind "overview"): astralab's workshop home in our style. Panels with a spaced caption, a thin rule and a count: REGIONS (region badges), PACKS (round medallions with initials), SUBTYPES (trapezoid tiles), YOUR PACK (entries you made per kind; each opens its tab), KEYWORDS (icon tiles, a + tile makes a new keyword) and EFFECT WORDS (chips, most used first), plus a detail panel on the right ("Pick an item, or + to make one"; a pick shows its name, text, pack and counts; keywords have Open in editor). StudioOverview.data(db, pack_names, your_pack) is pure. The home menu opens the studio with main.open_studio (first visit on CONTENT, later visits on the tab you left); show_studio() is unchanged for tools and tests. New, Duplicate and Delete do nothing on the CONTENT tab.
- Studio tabs (StudioScreen._tab, buttons Tab_<kind>) are a little closer so all fifteen fit one row at 1422x800 and on phones; the editors gain about 40 px of height.
- Drop-downs, number fields and scroll bars in astralab's look everywhere (src/ui/ui_theme.gd): drop-downs have a pale rim on navy (select_box), room on the left and a gold chevron (chevron_icon, theme icon "arrow"); SpinBox up/down use the same chevrons; scroll bars are slim rails (rail_box: 8 px on PC, 12 on touch screens; they were about 24).
- Screenshot scenarios studio_overview, studio_overview_pick (also in tools/scroll_check.gd). Tests: tests/suites/studio_overview.gd, astral_controls.gd.

## The 63 new champions, batch 1: Crimson Reach and Iron Dominion (2026-12-07, thread "Build the 63 new champions")
- Thomas approved 63 new champions on 2026-12-06 (every base region and Astralab pack to 10, plus two Worlds Beyond
  sets: The Drake Clans and The Hollow Carnival). Designs: /mnt/project-files/designs/champions63/designs.md.
- Everything of one champion lives in one block of a batch module, tools/champions63/b<N>_*.py (forms, own cards,
  champion spell, four support cards, 20-card deck, reward cards, stars and signature item, signature relic, both
  Marks, synergy buckets, subtype, Journey story, champion item, every picture subject). `tools/champions63/build.py`
  writes the fragments `content/<pack>/<kind>/champions63_<batch>.json`; the shared tools read the rest through small
  hooks (star_rewrite_new63.py, kits/new63.py, champion_marks.py MARKS, synergy_buckets TABLE, subtype_tagging
  CHAMPION_SUBTYPE, journey_stories_packs, items_batch2/new63.py, make_art_list, pack_keyword_icons).
  `sh tools/champions63/run_chain.sh` rebuilds and runs every tool in order; never run build.py alone.
- Batch 1 (Expansion 1 pack): Ruska Redmane (Bloodrush, payoffs once an ally struck the enemy Nexus this round),
  Domina Vexa Pitcaller (Spectacle, kills raise the Crowd), Hrodna Skullbreaker (base keyword Rampage), Marshal
  Ottavia Linewright (Flank, the allies beside a unit and the ends of the line), Ensign Aldric Banneret (Allegiance,
  Iron Dominion cards), Treasurer Livia Coinwright (Levy, unspent mana banked in the Treasury), Sergeant Hask
  Drummond (Drill, 3+ attackers Rally once a round), Warlord Ulfra Gorehelm (Mighty, allies with 5+ Power).
- Engine words: see EFFECT_ENGINE.md "Words for the 63 new champions"; tests tests/suites/champions63_engine.gd.
  kit_audit knows the line targets as one plan ("position").

## The 63 new champions, batch 2: Frostmere and Cinderholt (2026-12-07, thread "Build the 31 regional champions")
- Ten Expansion 1 champions from tools/champions63/b2_frostmere.py and b3_cinderholt.py, each with the full kit
  (three forms, champion spell, 20-card deck, 8 support cards, 2 general cards, stars, signature item and relic,
  3-star and 6-star Marks, champion item, level rewards, Journey story, art):
  - Frostmere: Queen Isveig (Rime, a harmful stacking keyword that re-Frostbites enemies each Round Start; WIN when the
    enemy has no units and no cards in hand at Round End), Skald Brynja (Saga recasts the last spell at Round End),
    Tharald Runecarver (five Rune spells, all five carved unleash the Worldstone), Ulla Barrowmother (Slumber,
    Frostbitten/Stunned allies grow at Round End), Sigrun Ice-Reader (Augury, top-of-deck payoffs with Foresee).
  - Cinderholt: Ignatia Cole (Blaze, Siege burn spells that grow every 3 spells cast; The Last Page deals the spells
    cast this game), Kilnmother Hadda (Kiln, Constructs grow with every other Construct; units in hand bake),
    Mother Caldera (Fireproof, a growing Round End eruption), Garn Sootbeard (Quenchfire, destroy equipment to strike
    with its bearer's Power; quenches make Forge hotter), Smelter Hulda (Smelt, spells that kill create Ingots).
- kit_audit: your own Frostbitten/Stunned targets and source_has_status count as a lockdown plan.

## The 63 new champions, batch 3: the last 13 regional champions (2026-12-07, thread "Build the 31 regional champions")
- Thirteen Expansion 1 champions from tools/champions63/b4_gearhaven.py, b5_starweald.py, b6_thornwild.py and
  b7_hollowfen_saltspire.py, with the same full kit as batches 1 and 2. All nine base regions now have 10 champions.
  - Gearhaven: Curator Ambrel Quist (Exhibit, different cards played; WIN at 12, 6-star at 10), Pell Ratchet (Prototype
    units Iterate: every Prototype in hand and deck grows), Vosk the Overclocker (Redline, double Power this round,
    Stunned next Round Start unless it kills).
  - Starweald: Ilvane Stormvigil (Storm spells repeat once per other spell this round, up to 3; WIN at 7 spells in a
    round), Selka Starwright (Constellate, Celestials make each other cheaper; 6-star summons a copy of each),
    Brother Teodric (Rebuke, a Fleeting copy of each enemy spell, once a round per Rebuke unit).
  - Thornwild: Rowanne of the World-Root (Rings, gems past 10; WIN at 5 Rings), Fen Barrowby and Bramble (Companion:
    feeding Bramble is kept for the whole adventure in the adventure counter bramble_growth), Mother Morel
    (Sporeburst, units split into Spores).
  - Hollowfen: Sabeth Nine-Candles (Rite, the Rite of Unmaking landmark: Countdown 12, you win when it completes),
    Mordecai Inkwell (Redact, Ink from spells; Expunge mills the enemy deck once per Ink).
  - Saltspire: Marisol Tidewarden (Swell, overhealing raises the Nexus; WIN when it has Swelled 20 in total, not a
    flat 40 Nexus, because Power Fantasy and level rewards already start some players above 40), Captain Wrack
    (Flotsam, steady mill; milled units wash up on your side as Ephemeral copies).
- tools/champions63/build.py now also refuses an id used by two batches (b7 had reused b3's `footnote`, which took a
  support card away from Ignatia).
- The design's Grenna of the World-Root is Rowanne in the game (ids stay `champ_grenna`, `grenna_2`...), because The
  Worldspine already has Grenna Splitstone.
- Sims (tools/champion_matchups.gd games=4, starting deck vs the 40 base champions): Wrack 92%, Fen 87, Pell 83,
  Selka 75, Rowanne 71, Ambrel 64, Marisol 62, Sabeth 58, Mordecai 48, Ilvane 40, Teodric 36. Two were buffed, nothing
  nerfed: Vosk 12% -> 43% (4|4, level-ups at 3/8 Overclocks, Spark Jockey 3|2, Turbine Knight and Piston Titan in the
  deck instead of Emergency Valve and Full Throttle, which stunned the whole board), Morel 26% -> 42% (3|3 and +1|+1 per
  ally death, level-ups at 5/12 Spores, Spores 2|2, stronger Puffball/Crawler/Guard, Shelf Fungus Knight in the deck
  instead of Decompose). Batch 3 art: 425 pictures, $9.71.

## The Drake Clans: a seventh Worlds Beyond set (2026-12-07, thread "Build the Drake Clans champions")
- Ten dragon-rider champions (designs 44-53) in the beyond pack, region "The Drake Clans", kits in
  tools/champions63/drakes.py (same framework as batch 1; eight support cards each, two in the starting deck):
  Vashka (Eggbound: Drake Eggs hatch Ember Whelps; six drakes at Round End win), Kestrel (Mount: a rider grafts into
  the strongest drake), Thorvaxis (Wyrmcall: cheaper big units; renamed from the design's "Colossal"), Rangva
  (Clanbond), Glimmerscale (Glint: Hoard Coins in hand), Ysra (Breath: 1 to all enemies on attack), Tavi (Wingborne:
  a Nexus strike recalls it cheaper), Durga (Scaled: Drakescale Mail on death), Pip and Cinder (Imprint: copy the
  strongest drake's stats) and Vyrrith (Molt: on death call a drake costing up to 2 more). New pack subtypes rider and
  hoard (Batch.pack_subtypes, read by tools/subtype_tagging.py).
- Set extras: `python tools/champions63/drakes_extras.py` writes only its own fragments: 17 relics and 17 powers
  (drakes_set.json), 5 foes (foes/drakes_set.json + powers/drakes_foes.json, decks via tools/foes_packs.py helpers),
  the 6-star adventure "The Burning Aeries" (adventures/drakes_set.json + its boss power, built with
  tools/pack_adventures.py's make()), the region's Codex lore, CC0 map/battle music (content/base/music/drake_clans.json,
  `--music`), the themed looks file and the four regional picture prompts; `--art` places the adventure picture.
  Its SET_ITEMS (4 subtype items) reach tools/make_items_batch2.py through champions63.items(). Order:
  run_chain.sh, drakes_extras.py, run_chain.sh.
- Tests tests/suites/drake_clans.gd (roster, Mount, Molt, eggs hatching, Breath, the six-drake win). Art 387
  pictures, $12.59. Sims (tools/champion_matchups.gd games=4 vs the 40 base champions): Glimmerscale 29% before its
  last lift, Ysra 36%, Vyrrith 41%, Vashka 56%, Durga 56%, Pip and Cinder 59%, Tavi 62%, Rangva 63%, Kestrel 63%,
  Thorvaxis 77% (no nerfs).

## The Hollow Carnival, 10 Worlds Beyond champions (2026-12-07, thread "Build the Hollow Carnival champions")
- A new Worlds Beyond set and region, "The Hollow Carnival" (a 1900s travelling carnival at night, eerie but never
  gory; no clown in a raincoat, no single red balloon, no sewers). Designs 54-63 of
  /mnt/project-files/designs/champions63/designs.md, built on the tools/champions63 framework: kits in
  tools/champions63/bc_carnival.py + carnival_a_extras.py (Moxie, Corvo, Zell, Otto, Vesper) and carnival_b_extras.py
  (Mirthmaker, Tilda, Barnaby, Calliope, Gutterlamp); 8 support cards each, 3 forms, champion spell, 20-card deck.
- Champions and keywords: Moxie Puffwright (Pop), Ringmaster Corvo Lurch (Spotlight; wins once 15 of your Balloons
  have popped), Madame Zell (Tarot: Fortunes planted in the enemy deck come true when drawn), Iron Otto (Strongman),
  Vesper Knell (Knives), The Mirthmaker (Clockwork: weak enemies become 1|1 Wind-up Toys for good), Tilda Tumble
  (Leap), Barnaby Cage (Caged beasts and Tamer), Calliope (Lullaby, enemies fall Asleep), Gutterlamp the Fire-Eater
  (Swallow, stacks that burn at Round End).
- Engine: Balloons (op balloon, trigger balloon_pops, Combat.make_balloon/_pop; see EFFECT_ENGINE.md "Balloons");
  kill/transform/steal_unit accept the with_subtype/without_subtype/max_power filters in the vocabulary (the Godot
  pack loader checks params against vocabulary.gd). Tests tests/suites/champions63_carnival_engine.gd.
- Set content in tools/champions63/carnival_set_extras.py, read by the shared tools through
  `champions63.set_rows(field)` (any tools/champions63/*_set_extras.py): region music (CC0 OpenGameArt, map + battle),
  codex lore, 4 regional pictures, 5 foes (foes_packs.py), the adventure "Midnight at the Hollow Carnival" (6 stars,
  mid-bosses Otto/Vesper/Mirthmaker, final boss Corvo, secret boss Calliope; pack_adventures.py), 17 set relics,
  18 set powers and 4 subtype items (items_batch2/new63.py). After run_chain.sh run
  `python tools/champions63/carnival_set_extras.py --content` and `carnival_looks_extras.py`.
- Art: 400 OpenAI pictures, $9.85 (ledger /mnt/project-files/art/openai_run/carnival_ledger.jsonl); contact sheet
  /mnt/project-files/art/new_champions/hollow_carnival_champions_sheet.jpg.
- Sims (tools/champion_matchups.gd games=4 against the 40 base champions): Calliope 77%, Barnaby 60%, Vesper 59%,
  Otto 47%, Gutterlamp 45%, Tilda 42%, Corvo 32%, Zell 32% (was 14% before buffs), Moxie 30%, Mirthmaker 31%
  (was 8%). Only raises (Thomas: never nerf the player).

## Sound effects everywhere (2026-12-07)
Thomas: "anywhere possible for everything in the game with both code and free sound effects" (no cost).
- Every keyword has a sound of its own (155 across all bundled packs, none shared): src/ui/sound_synth.gd plays small recipes (23 voices: bell, glass, pluck, metal, blade, drum, thunder, synth, zap, growl, bubble, crackle, ice, choir, dark, coin, drip...) from assets/sfx/sound_map.json, written by tools/sfx/sound_map.py (families by the keyword's words, unique voice + pitch + note pattern; engine keywords keep their hand-made clips). Keyword moments and keyword abilities going off play the keyword's own sound ("kw:<id>"), and a keyword gained sounds like that keyword.
- Regions and sets: every base region, Expansion 1 homeland, Worlds Beyond set (also The Drake Clans, The Hollow Carnival, Neon Verge, The Titanfall Steppe / The Worldspine, ready for the new sets) and Astralab pack has a theme (instrument, scale, root) and a short accent layered on top of its cards being played ("theme:<region>").
- Champions: every champion has a four-note signature sting on its region's instrument (unique, 145), played when the champion is played and when its page opens in adventure setup; levelled forms play their champion's sting. Level-ups add the champion's own rising level-up sting (battle and the end-of-run XP bar). Stings are made on a worker thread (SoundMap via Sound.made; a battle's stings are queued ahead with Sound.warm).
- Anything new still gets a sound: a keyword, region or champion missing from the map gets one derived from its id; re-run `python tools/sfx/sound_map.py` after content batches (tests/test_sound_map.py runs `--check`).
- Adventure: arrival sounds per stop (shop bell, trader door, healer glow, event book, treasure chest, relic gem, gold coins, power rise, boss gong, chapter fanfare, defeat drums; table "arrive"), event outcomes (coins, hit, heal, card, power, relic: AdventureScreens.change_sounds), dice for rerolls, a tearing page for card removal, a buzz when a buy or service is refused, cloth for the run drawer.
- Menus: screens open with their own sound (constellation stars, quests/credits pages, codex book, cache chest; table "screens"), stars unlock with a sparkle, relics equip with a latch, quest claims ring coins or a fanfare, the cache opens a chest, refused actions buzz.
- 13 new CC0 file sounds from OpenGameArt (rubberduck's "100 CC0 SFX" and "100 CC0 SFX #2" plus more from packs already used), built by tools/sfx/build_sfx.py: about 340 KB more (assets/sfx 940 KB). 8 new code-made clips (Sound.EXTRA_NAMES). No paid audio, no voice lines.
- Tests: tests/suites/sound_everywhere.gd, tests/test_sound_map.py.

## Worlds Beyond wave 2: Neon Verge and The Worldspine (2026-12-07)
- Two new Worlds Beyond sets of 10 champions each in content/packs/beyond (Thomas, 2026-12-07): Neon Verge (cyberpunk megacity: Juno, Brakka, Nyx-7, Ines, Halden, Ozzie, Kaz, Lumen, Warden-77, Sev) and The Worldspine (titans: Ommu, Hrafa, Grenna, Kethra, Uvvu, Ragna, Brunhar, Gaurok, Tiko, Vellka).
- Source: tools/worlds2/ (build.py WorldSet holds everything per set; neon.py / spine.py champions, *_support*.py 8 support cards per champion, *_extras.py reward cards, powers, relics, subtype items, foes, adventure, region art, music, lore). `python tools/worlds2_build.py [neon|spine]` writes `<kind>/worlds_<key>.json`, `cards/support_<key>.json`, `cards/general_<key>.json`. Shared tools (star_rewrite, kits, champion_marks, subtype_tagging, synergy_buckets, champion_profiles, journey_stories, items_batch2, foes_packs, pack_adventures, art lists, region_art, region_music) read the sets through build.py adapters, so a third set only adds its import to build.all_sets().
- Per champion: 3 forms, 20-card deck, champion spell, 6 new-style stars + signature item, signature relic, 3-star and 6-star Marks, champion item, 8 support cards. Per set: 10 pack keywords with icons, 18 reward cards, 18 powers (2 legendary), 17 relics (1 legendary), 4 subtype items, 5 foes, an adventure (Climb the Arcology, Walk the Worldspine), 4 regional pictures, CC0 map and battle music, codex lore.
- Sims (tools/champion_matchups.gd games=4 vs the 40 base champions): existing Worlds Beyond champions run 28-63%; the four lowest new ones were buffed (stats, faster level-ups, stronger Trample): Brunhar 15% -> 36%, Grenna 28% -> 31%, Sev 28% -> 38%, Juno 32% -> 38%; nothing was nerfed. Lumen (82%), Tiko (71%), Nyx and Halden (71%) sit above the roster.
- Art: 704 OpenAI pictures, $20.73 (ledgers art/openai_run/worlds_{neon,spine}_ledger.jsonl). Tests: tests/suites/worlds_neon.gd, worlds_spine.gd.

## The new Astralab champions: 4 per pack (2026-12-07, thread "Build the new Astralab pack champions")
- Twelve new champions bring each of Thomas's three Astralab packs to 10 (game only, no .astrapack exports). Built
  with the 63-champions framework: one module per pack, tools/champions63/astra_torment.py, astra_elight.py,
  astra_rev.py, plus astra_extras.py (shared helpers and the themed art looks, tools/art/themed_looks/<pack>_new63.json:
  `python tools/champions63/astra_extras.py` after editing a kit's looks). Rebuild with `sh tools/champions63/run_chain.sh`.
- Reign of Torment: Vexis (Shackle: can't block, damage it takes also hits its own Nexus), Hollowmaw (Offering: kill
  your own allies for power, Last Breath echoes), Seratha (Contagion: spreads to neighbours every Round Start), Dreadmaw
  (Terror: weaker enemies can't block it). Order of the Eternal Light: Odile (Bellsong: Hallowed deaths toll the bell),
  Benedikt (Reliquary: equipment passes on when its bearer dies), Ysmeine (Hymn: play rising costs to sing Crescendos),
  Lumen (Lightwatch: Unlit Beacons light after a countdown). The Final Revelation: the Unburdened (Unburden: cards get
  cheaper in hand, payoffs for 0-cost plays), Null (Unmake: obliterate small enemies, Void), Orvanne (Recur), Kethra
  (Equivalence: the bigger board loses its weakest units until both are even).
- Each has the full kit (3 forms, champion spell, 20-card deck, 8 support cards, 2 general cards, stars 1-6, signature
  item, signature relic, both Marks, champion item, Journey story). Engine words: see EFFECT_ENGINE.md. Tests:
  tests/suites/champions63_astra.gd (each word, plus an AI battle with every new starting deck).
- The Godot pack loader is stricter than tools/validate_content.py: unknown champion themes, board_fx looks outside
  keyword_fx.LOOKS, unknown keyword fields and duplicate ids across a pack's files only fail there. Run the suite.
- Sims (tools/champion_matchups.gd games=4, starting deck vs the 40 base champions; ids need the champ_ part, e.g.
  only=champ_vexis): first draft 2% to 60%; after lifting the weakest eight (TUNING tables at the end of each module:
  bigger followers via astra_extras.boost_deck; Hymn keeps its Verses across rounds; Bellsong +1|+1; Hollowmaw's later
  forms no longer eat an ally every Round End and his deck plays Bone Bearer and Hollow Choir) all twelve win 41% to
  60%: Vexis 60, Null 57, Orvanne 57, Dreadmaw 54, Unburdened 52, Seratha 50, Kethra 47, Benedikt 42, Ysmeine 42,
  Hollowmaw 41, Odile 41, Lumen 41 (the older Astralab champions: 34% to 92%). Nothing was lowered.

## 2.1 release sweep (2026-12-07, polish thread)
- Release of the 83 new champions (PRs 175-181), sound effects everywhere (PR 174) and 2.0 polish batches 2-4
  (PRs 171-173). Notes: docs/releases/2.1.md.
- Phone art pack: the new pictures took it from 80.6 to 121 MB (8,301 pictures). Thomas agreed to slightly smaller
  phone pictures: cards 224 px (was 240), items 240 (was 288), WebP quality 0.56 (was 0.65), and the packed .import
  files keep only their [remap] section (they were 0.75 kB a picture of import settings Godot does not read in an
  exported game). Built locally: 93.6 MB, and every one of the 8,301 pictures loads from it in an empty project.
  build_apk.sh now warns (a GitHub warning on the run) when the pack passes ART_PACK_WARN_MB (100).
- tools/touch_check.gd failed now and then ("a long-press shows the enlarged card"): since batch 2 the deck sits on
  the left, so the leftmost hand card right after the opening hand can be the card still flying in from the deck,
  and the finger landed on it before it flew away. The check now waits until the hand's cards have landed. Version
  2.0 passed 4 of 4, main 1 of 4 before and 5 of 5 after.
- Checks on main a9116ebf: adventure start (4 sizes), battle fit, shop (phone and PC), drags, boss HUD, full-screen
  clicks, window shapes: 0 failures; screen sweeps at 1280x800, 1422x800, 1934x1080 touch, 1778x800 touch and the
  `rich` profile at PC and phone: 0 problems; playtest PC and phone: 0 errors; Studio walkthrough 597 steps,
  0 failures; random play 3,000 steps x 8 seeds (4 phone, 4 PC): 0 errors, no page taller than the window; six
  saves made by 2.0 (four rich profiles in a battle, two from random play) resume and play to the end: 0 errors.
## Map and constellation layout (2026-12-07, thread "Redesign adventure map and constellation layout")
Thomas: "changing the layout of adventure node and star powers fit a constellation around the champion art work".
- Constellation: src/ui/star_chart.gd (StarChart) draws the champion's picture in a gold oval in the middle, the six
  main stars on an orbit from lower left over the top to lower right (1 to 6 stars), and each bonus star just outside
  the orbit half a step on from the star it needs. StarChart.layout(nodes, size) is pure data and ignores the
  node x/y (the studio graph editor keeps using them); big custom constellations close the ring, unattached bonus
  stars line up under the name. The page sits on the nebula sky (no painting). Pressing a star shows it in the
  details panel (picture, words, cost, Unlock button "UnlockStar"); pressing the shown star again unlocks it.
  NodeButton gained caption_above and selected.
- Adventure map: src/adventure/map_layout.gd (MapLayout.arrange) keeps every stop's column and re-orders the stops of
  each column by barycentre sweeps so roads cross as little as possible, centred on the road's middle line (the
  trader no longer hangs two rows under the road). Adventures with "map_layout": "manual" and studio (custom:)
  adventures keep their own rows. Roads are S-curves (MapView.curve), battle stops show the enemy's face
  (AdventureFeel.enemy_art), and a map smaller than its panel sits in the middle (MapPan.lead()).
  AdventureScreens.map_direction "up" turns the road to climb from the bottom (preview only so far, scenario map_up).
- Tests tests/suites/map_constellation_layout.gd; screenshot scenarios map_progress, map_up.


## ElevenLabs music and sound effects (2026-12-07)

Thomas bought an ElevenLabs Creator plan (131,000 credits a month) and asked for at least three music tracks per
region, combat music in each region's own style that is never the same twice in a row, and new sound effects
everywhere.
- Tools: tools/audio/elevenlabs_gen.py (ELEVENLABS_API_KEY; skips existing files, refuses prompts that name other
  works, logs every charge to /mnt/project-files/audio/spend_log.csv), tools/audio/music_jobs.py and sfx_jobs.py (the
  briefs), tools/audio/import_elevenlabs.py (Ogg, loudness, music list, sound list). Raw mp3s in
  /mnt/project-files/audio/elevenlabs/raw/.
- Music: 97 tracks (content/base/music/ai_music.json, assets/music/ai/): 22 places (9 regions, 10 Worlds Beyond
  sets, 3 Astralab packs) x map, battle I, battle II, boss, plus core tracks. MusicLibrary: region_slots "boss" (boss
  and final boss battles play the region's boss track), battles take turns, "replaces" retires the 35 CC0 region
  tracks (phones leave them out: stage_project.drop_replaced_music). Smaller Expansion 1 homelands borrow their
  parent region's music; The Titanfall Steppe borrows The Worldspine's.
- Sound effects: 596 files for 594 names (assets/sfx/ai/ai_sfx.json): every Sound name, 234 keywords, 31 region
  accents, 228 champion arrival stings. Sound.files_for plays them first; setting "sound_style" (Settings > Sound)
  switches back to the classic sounds.
- Credits: about 115,800 of 131,000 used (test batch 1,438; music about 104,700; sound effects about 9,700).
- Prices measured: sound effects about 11.4 credits a second, music about 13.6 a second (820 a minute).
- Tests: tests/suites/ai_audio.gd, region_music.gd, run_tests music tests, tests/test_content.py music checks.


## Main menu notices fit the screen (2026-12-07, polish thread)
- Thomas asked to check the update offer on the main menu. Run against the live 2.1 release, 2.0 found it, showed
  "Realmsworn 2.1 is out (you have 2.0).", Update now (1233 MB on Windows, 68 MB on Android), and the download
  and "Restart and update" steps worked; but the panel hung under the menu list and ended about 100 px below an
  800 px page, so Update now could not be pressed on the menu (Settings > Updates could).
- The home notices (tutorial offer, update offer, phone card art offer) now share one column pinned to the bottom
  right corner above Credits (MenuScreens._corner, CORNER_RIGHT/CORNER_BOTTOM) that grows upwards.
- Updater.notes_preview joins the hard-wrapped lines of the release notes into their paragraph or list item.
  Thomas then asked for the panel not to cover the cards: the menu panel shows no notes (Settings > Updates shows
  eight lines), so it is about 100 px high and sits under the card fan; menu_notice_check.gd reports COVERS A CARD
  when the update or card art panel meets a fan card.
- Check: `xvfb-run -a godot --path . --audio-driver Dummy -s tools/menu_notice_check.gd -- <out dir> <w> <h> [phone]`
  (a made-up newer release, no network; must print "NOTICE problems 0"). Run at 1280x800, 1422x800, 1778x800 phone
  and 1934x1080 phone: 0 problems.

## Card weight and 3D card feel (2026-12-07)
Thomas asked for cards that feel weighty and alive, studied from both games by observation (gap list:
docs/designs/card_feel_gap_list.md).
- Card weight (src/ui/card_weight.gd): a played unit lands as heavily as it costs. Four weights by mana cost
  (0-2 light, 3-4 medium, 5-6 heavy, 7+ colossal; champions at least heavy) set the rise, hang, drop, squash,
  screen shake, hit-stop, stone chips, shockwave, neighbour jolt, champion rays and the code-made thud
  (Sound land_0..land_3, played at the impact through Juice.sound_times). BattleFx.snapshot keeps each unit's
  printed cost; the "summon" step carries `weight`. Effects "full" only; shake/flash settings still apply.
- Big spells: 5+ mana spells swell bigger and darken the table, 7+ also boom with a ring of light (CardWeight.heavy_cast).
  Big hitters: attackers with Power 6+ (BattleFx.HEAVY_BLOW) charge harder and jolt the table.
- 3D feel: a lifted hand card leans towards the pointer, its picture slides inside the frame, its foil follows the
  pointer and a soft shadow falls below it (CardWidget._tilt_*; off with Reduce motion). A dragged card swings
  the way it is pulled and carries a high shadow (aim_layer.gd _swing).
- Tests: tests/suites/card_weight.gd. Clips: tools/anim_frames.gd -- <dir> full weight; tools/card_feel_shot.gd.
- Batch 3 (Thomas: "look into the games and begin polishing more"): cast spells swell and brighten away once seen (BattleFx._release, full effects), a chosen reward flies from the reward page to the DECK & POWERS button (RewardFeel.take_away before the page changes, fly_home after), big cards anywhere get the 3D hover (CardWidget._hover, TILT_MIN_W). Demo: tools/anim_frames.gd -- <dir> full reward_take.
- Batch 4: heavy and colossal units (and champions) die as heavily as they land: they shudder, slump over the edge nearest their owner and crash in dust and chips with a thud a tier lighter than their landing (CardWeight.collapse, BattleFx._collapses; death steps carry `weight`); drawn cards carry a shadow through the air; a levelling champion lifts off the table with a shadow and lands back with a gold ring. Clip: tools/anim_frames.gd -- <dir> full heavy_death (demo step 26).


## Champion buffs across the roster (2026-12-07, thread "Buff weaker champions across the roster")
- Thomas asked to look at every champion and buff where possible, never nerfing. All 228 champions were simmed (balance_sweep `forms` flag for level-up rates). 34 weak champions and 13 slow levellers were buffed through `tools/champion_buffs.py` and the star modules:
  - Form stats.
  - Their own deck units.
  - Level-up thresholds and their text.
  - Team-wide star effects.
  - Fixes for stars that decked them out or fed the enemy.
  - Level-18 deck units for champions that deck out.
- Same 47 champions: Nightmare Ashen Road at max stars went from 35% to 45%, and fresh Ashen Road from 38% to 49%. Report: docs/balance/champion_buffs_2026-12-07.md. Tests: tests/test_champion_buffs.py.
- Reworks (same day, Thomas): Dorrit's Reflections are glass (they can't attack or block and shatter at Round End). Garrow's Avalanche deals damage to all enemies at Round Start while he is alone. Ottilie's Seances call Weeping Wisps before anything has died, and her ghosts hit the enemy Nexus. Sigrun's lake refills a low deck, and a spell on top Frostbites the strongest enemy. Tessaly's Knot units get Tough, and her Knots hit the enemy Nexus. Nightmare wins over 16 runs: Dorrit 1 -> 10, Ottilie 5 -> 8, Sigrun 2 -> 6, Garrow 2 -> 5, Tessaly 5 -> 6.

## 2.2 release sweep (2026-12-07, polish thread)
- Release checks on main 0a6372b8 (champion buffs, ElevenLabs music and sounds, card weight, constellation and map
  layout, sandbox lab, item icons, menu notices): adventure start taps at 4 sizes, battle fit, scroll_check at four
  sizes plus the "rich" profile, shop, drags, boss HUD, touch, window shapes, full-screen clicks, menu notices
  (tools/menu_notice_check.gd, PC and phone), music_check, playtest PC and phone, studio_drive (597 steps), eight
  monkey seeds of 3,000 steps, and six 2.1 saves (four rich saves with runs, two monkey saves; one had no run, so
  its "run did not load" is expected): all clean apart from the two finds below.
- Fixed: the DECK & POWERS button of the adventure title bar was sized for its current text, and toggle_drawer only
  swaps the text, so a bar fitted while it said HIDE DECK grew 61 px past a 1280-wide window when the drawer closed
  (since PR 119; monkey seed 928 found it as a page wider than the window). The button now takes the width of its
  longer text (AdventureScreens.button_text_w measures the font directly, so it also works outside the scene tree;
  test in tests/suites/title_bar_fits.gd).
- Seen, not fixed: with Screen edge space Large the 1280x800 PC layout runs out of height too (battle 826, Battles
  822, Tutorial 807 px; the Tutorial page's fixed 1214 px width is also too wide there). Same known issue as on
  phones (KNOWN_ISSUES.md).
- Sizes from CI on 0a6372b8: APK 89 MiB (about 93 MB; phone music 43.9 MB, sound effects 5.5 MB), phone art pack
  90 MiB (8,327 pictures). Both under 100 MB; the next lever for the APK is moving music into a download.

## Item pictures on cards (2026-12-07)
Thomas: show the items on a card as their pictures on the card itself instead of written names, the way Path of
Champions does (small item icons on the card, details on hover). Pattern only: our own round icons and frames.
- src/ui/item_icons.gd: `group` (one entry per item with its count), `column_plan` (shrink to a minimum size, then
  "+n" in the last place; pure, tested), `draw_icon` (the item's picture cut round in a ring of its rarity's colour;
  a rarity gem when an item has no picture yet; "x2" for copies), `draw_column`, and `row()`, a small Control of pips
  for list rows.
- Full cards (hand, rewards, shop, deck grids, previews): a column down the left edge under the cost orb
  (CardWidget._draw_item_column / item_column; spells and landmarks start under their type sign, equipment uses the
  taller gap beside its Power plate). The item names line is gone from the card text, and items left the pill row
  (CardWidget.pill_entries); board tiles keep them in their icon strip, now drawn with the same round pictures.
- Hover and long-press panel: one box per item (main._item_box: picture, name in rarity colour, "Rare item", text);
  "Item: ..." and "Arrives with ..." lines are left out of the text beside them (inspect_text still has them).
- Full card view: ZoomItems boxes from the shown card's items (they ride on every form).
- Deck rows in the run panel drawer and the battle deck view show item pips instead of names.
- Tests tests/suites/item_icons.gd; shots tools/item_icons_shot.gd (gallery, scene=shop|battle|map, hover, zoom,
  drawer, deckview, touch).
- Thomas's follow-up (same day): icons are hexagons (ItemIcons.hexagon), and a column with more items than it holds
  scrolls down and back up by itself, resting at each end, fading icons at its ends with small arrows
  (ItemIcons.roll_offset/draw_rolling_column; CardWidget.item_column_rolls turns processing on only for those
  cards; still "+n" with Reduce motion or effects off). The full card view's big card shows every item at once
  (ITEM_R_MIN_HERO) and lists the item boxes right under the rules text. Shots: item_icons_shot.gd roll, zoom kael.

## Uniqueness pass, step 1 (2026-12-07, Thomas: "make each of these star powers and relic unique as possable")
- Research report (Claude Doc) measured repeats in stars, relics, items and Marks against design patterns only
  (no Riot text). Step 1 removes the repeats outside star powers; stars follow in step 4 after the buff thread.
- tools/uniqueness_pass.py rewrites 70 relics and card items that were near-twins of another entry (REWRITES,
  by id; relics_batch2.py and make_items_batch2.py apply it when they run, so re-running them keeps the fix).
  48 Marks and signature relics were rewritten in their kit sources (tools/kits, tools/champions63, tools/worlds2).
  Nothing got weaker: rewrites trade a twin effect for a different one of at least the same size.
- tools/uniqueness_check.py is the repeat checker (word-bigram Jaccard of normalised text >= 0.8, and stat-only
  items by their numbers). tools/uniqueness_baseline.json holds the repeats still allowed (mostly signature
  items and star twins for step 4). tests/test_uniqueness.py fails on a new repeat, and also when a listed one
  was fixed (then run `python tools/uniqueness_check.py --baseline`). `--near <id>` lists what an entry is close to.

## Champion-fit power offers (2026-12-07, Thomas: powers grouped around each champion, still with some random)
- Every power offer leans its first slot towards a power that fits the champion's own plan (its tokens, counters,
  subtypes, special keywords, triggers: tools/power_fit.py writes assets/power_fit.json from kit_audit's plan, leaving
  out hooks that over 8% of powers share, median 15 plan powers per champion) and its second slot towards the run's
  synergy buckets; the third slot is an open roll, so off-plan powers still show up. Champions with fewer than 3 plan
  powers on offer (and studio champions) use main-bucket powers for the plan slot.
- Settings > Gameplay > Power offers: More random (25%/25%), Balanced (default, 50%/50%), More focused (85%/70%).
- Tests: tests/suites/power_offer_fit.gd, tests/test_power_fit.py.

## General power strength sims (2026-12-07, Thomas: "do we know if any of these general powers are strong")
- tools/power_sim.gd takes packs, universal, shard=i/n, csv= and fit=<json> (each power with its own champions).
  472 offered universal powers x 16 champions x 8 battles (median change: legendary +15, epic +4, rare +1, common +2
  points of win rate), then the ~240 that did nothing for random champions with champions whose decks fit them.
- Raised (never nerfed): Infinite Reflections and Shatterglass (they hurt: the enemy got a full-Power copy; now
  Reflections have 1 Power), Saint's Radiance (Round Start heal 2: +1 -> +26), Rewound Clock (+1|+1: 0 -> +20), Endless
  Horde (+1|+1 to the strongest ally: +2 -> +12), Inverted Sky (then 1 damage: -2 -> +9), Danse Macabre (revived
  allies stay in the graveyard), Crown of Edges (two steps). Strong powers were left alone.


## Phone layout (2026-12-07, thread "Make the UI suit phones")
Thomas: "want both versions, one for PC and other for Android". Settings > Display "Layout" (ui_layout: Automatic,
Phone, PC; Automatic = Phone on Android, TouchInput.is_phone). The phone layout lays pages out on a 600 px canvas
(SettingsModel.PHONE_HEIGHT; main.fit_canvas) instead of 800, letters 12% bigger with small print lifted to 15 px
(UITheme.fs while UITheme.phone_pages), buttons at least 56 px and chips 48 px (TouchInput.fit_tap). Battles and the
making tools (main.PC_CANVAS: combat, studio, sandbox, packs) keep the 800 canvas and PC sizes until a phone battle
layout exists. The PC layout is unchanged.
- Phone home (menu_screens._phone_home): big entries on the left, the other destinations as a pill row along the
  bottom (PhonePills; groups open in the row), update/art offers bottom right above it.
- Pages with their own phone arrangement: champion page (smaller hero, folding filters), constellation (smaller
  star chart, stars kept inside it), library (wrapping results bar), Play local (Start and toggles in the top panel,
  search on the PLAYER line, smaller deck banners), Codex (filters fold behind FILTERS), Tutorial (lessons scroll),
  Simulation and Tournament set-up (scroll), Deckbuilder (short type names, no cost curve), History (facts wrap),
  run results (smaller card), rewards and support champions (smaller titles, cards side by side), page messages in
  the title bar.
- Battle page with Screen edge space Medium/Large no longer runs past the screen (main._extra_edge_height shrinks
  the hand strip; tools/battle_fit_check.gd edge=<space>).
- Tools: tools/phone_audit.gd (taps in dp, letters in sp at a 411 dp phone), "phone" for tools/scroll_check.gd,
  battle_fit_check.gd and phone_layout for menu_notice_check.gd. Gap list docs/designs/phone_ui_gap_list.md.
- Phone board (Thomas: "work on phone board version"): a battle on the phone layout (UITheme.phone_battle, main
  phone_board_wanted: screen "combat", not the sandbox) is laid out on the same 600 px canvas as the pages, so
  letters, buttons, the Nexus orbs and the dial come out a third bigger, with slimmer table bands
  (main.PHONE_TABLE via _table_dims: back rows 94, lanes 116, cards 112x82 and 176x108, no gaps between bands) that
  keep the cards about as big on the screen as the PC table. Hand cards 120x168 in a 62 px strip (_hand_lift),
  opening hand 140x196, a 112 px dial (PHONE_RING), three prompt lines (PHONE_PROMPT_H), AUTO PASS in the top bar,
  top icons 50x36 (BattleMenu.PHONE_ICON), menu items 40 tall. With Screen edge space Medium/Large the side columns
  rise up to 24 px (_side_lift) and the hand strip gives way. Phone audit of the battle screens: median text 7.2 sp
  -> 8.9 sp, smallest icon 20.6 dp -> 27.4 dp. Checks: battle_fit_check ... phone [edge=...] (0 failures; "plain"
  shows the PC table without the sandbox tools), drag_check/touch_check ... phone (real input on the 600 canvas).
- Long card rules text: the text panel climbs higher on the card (CardWidget LONG_TEXT_TOP/_WIN) instead of cutting
  the last line (the library at size 200 showed this on PC too).
- Tests: tests/suites/phone_layout.gd.

## Region crests on cards, filters and big screens (2026-12-07, thread "Add region icons to filters and cards")
Thomas asked whether regions had icons (cards only had a hexagon with the region's first letter) and to add them to
filters and cards. Every region, Worlds Beyond set and Astralab pack (30) now has an original crest:
- Code crests: tools/art/region_icons.py draws each glyph in SVG from the region's lore (a shield in the region's
  colour; nothing taken from another game's region symbols) and writes assets/region_icons/<slug>.png (64 px, normal
  imports, so the phone APK has them) plus assets/region_icons/regions.json (icon + colour). src/ui/region_icon.gd
  loads them: texture(), colour(), draw_crest() (old lettered hexagon for a region without one), make() as a Control.
- Painted crests ($1.33, Thomas approved): one OpenAI picture per crest, prompted from the code glyph
  (tools/art/art_list/region_crests.csv, `--paint-csv`), cut from their backdrop by `--cut` into
  art/region_crests/<slug>.png (ArtFolder kind "region_crests", phone width 256). Big places only.
- Where: card badge top right (CardWidget.region_badge, a little bigger), deck banners and the versus splash (through
  region_badge), champion portraits (ChampionPortrait.with_region: crest + frame colour), roster/adventure champion
  region picker (menus "RegionFilter", icons on items), library region chips and painted crests on region group
  headers, deckbuilder REGION crest chips (filters "regions", pool_regions), Codex region picker, list rows and the
  painted crest on region pages, adventure and Journey picker tiles (ArtTile.crest, painted, top right).
- A new region or set needs a REGIONS + PAINT row in tools/art/region_icons.py, then the script, `godot --import`,
  openai_batch.py for the painting and `--cut` (tests/test_region_icons.py, tests/suites/region_icons.gd).
- Screenshots: tools/screenshot.gd scenarios library_regions, codex_region (and roster2, deckbuilder_edit,
  setup_adventures, journey_pick); sheets in /mnt/project-files/screenshots/region-icons/.

## Performance pass (2026-12-07, thread "Test and improve game performance")
Measured the whole game, found the hot spots with Godot's own script profiler, fixed the worst ones without changing
how anything looks or plays. Numbers are on the cloud machine's CPU (no GPU), medians of 3 runs; "one core" pins the
run to one CPU core (`taskset -c 0`) as a rough weak phone with the phone layout (1778x800, touch).
- Content cache (src/content/content_cache.gd, used by main.reload_content; CardDB.PACK_KINDS, PackManager.load_into
  `skip`): the base content and the bundled packs at the head of the load order load from one zstd file in
  user://content_cache instead of parsing 11 MB of JSON, converting numbers and validating every pack entry. The file
  is named after an MD5 of every content file (paths and bytes, pack.json too), the game version and the loader
  scripts (when readable), so any change makes a new one; a damaged file is ignored; base content with errors is
  never cached; player packs load and validate as before; the newest 3 files are kept. Tests:
  tests/suites/content_cache.gd (cached load is byte-identical to the plain load, changes and damage miss it).
  reload_content 1,053 -> 225 ms (one core 1,194 -> 278 ms); exported build start-up 3.28 -> 2.45 s.
- Pictures off the main thread: CardWidget.texture_for(node, path, width) decodes on a worker thread and redraws the
  node when the picture arrives (the node keeps its own reference to it). Used by ArtTile (Adventures page, home
  tiles, picker), StarChart, ArtBanner, MarkMedallion and the item hexagons (ItemIcons.picture(id, canvas)).
  Adventures page 489 -> 63 ms; battle start (first frames) 482 -> 153 ms.
- LazyList: the watcher's slot list is a dictionary. Freeing a list of 4,459 slots erased each from an array
  (quadratic): 350 -> 67 ms when leaving the Cards library, Codex cards or Studio lists. Studio items 423 -> 173 ms,
  Codex cards (second visit) 576 -> 296 ms, Studio cards 1,298 -> 1,008 ms.
- Home: home_fan_cards no longer builds the whole home tile plan again (it scanned every quest a second time):
  home 89 -> 58 ms, home again 132 -> 97 ms.
- Unchanged within run-to-run noise (about +-20%): battle moves (median 18 ms with the redraw), idle battle and hover
  tilt frames, champions list, quests, scrolling, saves (2-3 ms), music and sound loading, memory (373 MB static
  after visiting every screen; three walks through the same screens grow it by about 1.5 MB, no leak found).
- Tools: tools/perf_report.gd (every area in one run; `phone`, `only=`, `out=<json>`; under xvfb it adds GL draw
  calls and texture memory), tools/perf_compare.py (two reports side by side, `--md`), tools/perf_profiler.gd (the
  editor's script profiler without the editor, through --remote-debug). Exported start-up: `godot --export-pack
  "Windows Desktop" x.pck` then `godot --headless --main-pack x.pck --quit-after 3` (no export templates needed).
- Found, not changed (KNOWN_ISSUES.md): script compiling is now most of start-up; every battle move rebuilds the
  battle screen; the Codex reference index; one node per entry in 4,459-card lists; card backs draw in about 36 GL
  draw calls each.

## 2.3 release sweep (2026-12-07, polish thread)
- Release checks on main 68872d2 (phone layout, item pictures on cards, region crests, five champion reworks,
  uniqueness pass and champion-fit power offers, heavy deaths, Studio CONTENT tab, performance pass): the usual PC
  and touch round (40 runs: adventure start taps at 4 sizes, battle fit, scroll_check at four sizes plus rich,
  shop, drags, boss HUD, touch, window shapes, full-screen clicks, menu notices, music_check, playtest PC and
  phone, studio_drive 597 steps, eight monkey seeds of 3,000 steps, four rich 2.2 saves plus one monkey save):
  all clean.
- New for this release, a round in the phone layout (what Android players now get by default): scratch copies of
  tools/monkey.gd and tools/playtest.gd with TouchInput.force_phone, base_height PHONE_HEIGHT and a 2400x1080
  window (content scale = TouchInput.layout_size): four monkey seeds of 3,000 steps, the playtest route and a 2.2
  save, all 0 errors; scroll_check 2400x1080 and 1600x720 `touch phone heavy` (1 problem: heavy_upgrade OVER, the
  known three-choice upgrade page that scrolls as a whole), battle_fit_check phone (plain and edge=large),
  drag_check and touch_check phone, menu_notice_check phone_layout: 0 failures; phone_audit median text 10.3 sp.
  Worth turning into a `phone_layout` option of monkey.gd and playtest.gd.
- Sizes from CI on 68872d2: APK 89 MiB (about 93 MB), phone art pack 94.0 MB (8,357 pictures).
## Abandon a run, animations that finish, readable 1x battles (2026-12-07, thread "Fix run abandon and battle readability")
Thomas's 2.2 playtest: no way to abandon a run in the game, a full board's attack animation stopped half way, and
card effects and plays went by too fast to follow at 1x.
- Abandon run asks first everywhere (main.ask_abandon_run -> src/ui/confirm_panel.gd "AbandonConfirm", KEEP PLAYING
  is the back button): a footer button under the adventure map (MapAbandonRun), "Abandon run" in the battle gear menu
  of a run (BattleAbandonRun; not in replays or guided runs), and the old home link now asks too. abandon_run() is
  unchanged (the run still goes in Battles > Runs).
- Animations cut short: every move rebuilds the battle screen, and the enemy's next move came after its pace alone
  (0.6 s at 1x normal), while a full board's fight lasts several seconds, so the rebuild freed the widgets and the fx
  layer mid-animation. main.fx_end_ms records when the planned animations end (_plan_fx); enemy moves, replay steps
  and the block pause wait for main.enemy_wait() = max(pace, animations left + READ_BEAT / battle speed), at most
  FX_WAIT_MAX. _advance starts those timers after _refresh, once the move's animations are planned.
- Readable 1x (BattleFx.readable, set from battle speed in main.apply_settings; 2x/3x keep the old timings): blows
  READ_STRIKE_GAP apart, spells READ_CAST_GAP apart, a cast card held READ_CAST_HOLD, its effects land at
  READ_AFTER_CAST (the bolt arrives with them), enemy reveals held READ_REVEAL longer.
- Focus marks (full effects, every speed): BattleFx.focus_steps adds a "focus" step for each unit hit, healed,
  buffed, cursed or given a keyword/status/tag by something other than a combat blow: a pulsing frame in the effect's
  colour with an arrow above it (Juice.FocusMark, follows the card), FOCUS_LEAD before the effect and FOCUS_HOLD
  after; a unit whose ability sends a bolt glows as its source. The card shown big in the middle carries a plate
  saying who played it ("YOU CAST", "ENEMY CASTS", "ENEMY PLAYS"; BattleFx._caption).
- Tests: tests/suites/run_abandon_readability.gd. Frames: tools/anim_frames.gd -- <dir> full juice.

## Phone music as a separate download (2026-12-07, thread "Move music into a phone download")
Thomas's APK was 92.7 MB at 2.2, mostly the ElevenLabs music (about 43 MB on a phone). The music now ships like the
card art: assets/music/core stays in the APK (one track for every moment, about 4 MB), every other music folder goes in
realmsworn-<version>-phone-music.pck beside it (tools/android/build_apk.sh MUSIC=split, stage_project.py
--split-music and music_id, make_art_pack.gd with the music root), and the APK carries res://music_pack.json.
- In game: src/content/music_pack.gd (status, SHA-256 checked install, mount at start-up before the music library),
  with the code it shares with the art pack moved to src/content/phone_pack.gd (ArtPack's API is unchanged).
  MusicLibrary.available() leaves out base tracks whose files are not in the build, so every pool, region and stop
  falls back to the core tracks until the pack is in; installing it makes main ask for music again.
- Main menu: a MUSIC panel (MusicOffer: Download / Install from file / Later, progress and Cancel) after the card art
  panel, one notice at a time; src/ui/art_download.gd downloads either pack (`pack` = ArtPack or MusicPack).
- Releases: release.yml and the CI "android-apk" artifact carry the music .pck; SHA256SUMS covers it.
- Tests: tests/suites/music_pack.gd (fallback, install, outdated pack, menu order, core covers every slot),
  tests/test_android.py (preset exclude, music_id, release files).
## Enemy AI reads the 2.1 champions' mechanics (2026-12-07, thread "Teach the AI new champions' tricks")
- Goal (Thomas): enemies running the 83 champions added in 2.1 (Expansion 1 regional, Drake Clans, Hollow Carnival,
  Neon Verge, The Worldspine, new Astralab) play their cards well. src/ai only; the AI still reads public state only.
- Blind spots fixed: 26 Neon Verge/Worldspine keywords had no ai_value, so curses (Hacked, Virus, Rime, Asleep) counted
  as +0.5 and the AI thought giving enemies Rime hurt itself (CMath.derived_worth: harmful -1.0, ability keywords
  0.5-1.2); position picks (centre, leftmost/rightmost, neighbours, attacking allies, other-ally picks, status picks)
  were not read and scored -1; keyword When summoned effects (Engulf, Kiln, Clanbond, Imprint, Lullaby, Clockwork...)
  were not scored at all; a unit's own "grant me" summon effects scored -1 (now a stand-in unit, uid STAND_IN, sits on
  the board while its card is scored); effects were scored without what earlier effects of the card did (Caldera's
  Eruption hit its own Fireproof allies, Call the Debts dealt the old Treasury); ops balloon, iterate, mirror_strongest,
  swell, echo, saga, pass_equipment had no score; capture/steal on picked targets scored -5 (Engulf).
- New reads: Last Breath, pops and Recur lower what a death costs in attacks, blocks and Offerings (_loss); the trade
  predictor adds an attacker's own When I attack buff (Overclock, Trample, Strongman, Bloodrush) and its attack
  effects (Footfall, Breath, Hurl, Backdoor); Dormant units wait while they grow unless waking levels a champion;
  Slumber allies welcome Frostbite/Stun; Isveig counts Frostbites; Fortunes planted near the top count part of their
  effect and the enemy draw after them pays; wash_up mill, Swell overheal, Rally makes this-round buffs pay now.
- Measure: tools/ai/new_champions_ai.gd (new decks vs base decks, or field=new for new vs new; ai=/vs= AI scripts,
  shard=i/n), tools/ai/card_scores.gd (new deck cards the AI scores 0 or less on a mid-game board). Frozen copy of
  the old src/ai with rewritten preloads as the control. Results (normal, auto style, vs the frozen old AI):
  new decks head to head 51.7% / 51.6% vs control 48.4% / 48.2% (two seeds, 1,992 games each); against base decks
  54.6% vs 53.4% (3,984 games; Hollow Carnival +5, Gearhaven +6, Astralab Revelation +2); base decks on their own
  unchanged (ai_versus 99-100 vs control 96-102); speed the same (about 1.1 ms a decision). Cards scored 0 or less
  46 -> 34 of 789; the rest are combat tricks (used as reactions) or need a board (drakes, Dormant allies).
- Tests: tests/suites/ai_new_champions.gd.
## Champion prestige tiers, part 1: engine and saves (2026-12-07, Thomas: "prestige ... bronze silver gold and diamond")
- Design: docs/designs/champion_prestige.md (approved). src/progression/prestige.gd builds tier versions ("<id>^<tier>")
  of star powers, bonus star powers, Marks and items on demand (CardDB.ability_source, item materialize, AdventureRun
  load). Progression: prestige_tier/prestige_record/node_tier/prestige_stars/why_cannot_prestige/prestige/node_cost;
  constellation_effects plays each star at its tier, start_bonuses tiers the bound Marks.
- Profile key `prestige` (save transfer PROFILE_DICTS). Economy `prestige` block optional (both validators).
- Part 2 in the same PR: prestige adventures (setup dial, AdventureRun.PRESTIGE_ENEMY, prestige_enemy_powers, rewards
  x reward_mult, Nightmare nova), sim args prestige=/champ_tier=/adv_tier=. First sims in the design doc.
- Tests: tests/suites/prestige.gd (13), tests/test_prestige_rules.py. Next: full tier sims after the star rewrite, then the look.
- Part 3, the look: star/bonus star rings by tier, portrait ring, tier pips, PRESTIGE button + PrestigeConfirm on the
  constellation page, region-crest badges recoloured per tier (src/ui/prestige_look.gd, prestige_badge.gd), tier
  frames on champion choice portraits; tools/prestige_shot.gd. Tests in tests/suites/prestige.gd (16 now).
- Badges (follow-up PR): the adventure title bar shows the run's prestige difficulty (else the champion's tier) beside
  Back and names it first in the adventure line; battle name plates show YOU (champion tier) and ENEMY (difficulty,
  no crest). PrestigeBadge.for_run, AdventureScreens._title_prestige, main._plate_prestige; prestige_shot map/battle.
## Treasures you carry and levels to 10 (2026-12-07, thread "Redesign treasure rewards like relics")
Thomas: treasures (boss loot cards) should be collected like relics, more of them in region/set and playstyle
categories, one carried per adventure, and both treasures and relics level up to 10, "silly powerful". Nothing nerfed.
- Relic levels 1-10 (src/progression/relic_ranks.gd, economy relic_upgrades): numbers x1 .. x6 (scale list), level 10
  is Ascended (each ability's effects run twice, except abilities that draw, make cards or other one-off ops, the
  same list as the prestige tiers' NO_REPEAT; name "Ascended ...", gold rim from level 5 on the relic picture).
  Duplicates give a free level up to level 5 (free_levels_to), after that they convert as before. Prices per level
  (common): 40/60 .. 250/375 gems/stardust plus star crystals at 4 and 7 and a Nova Crystal at 9 and 10; rare x1.5,
  epic x2.25, legendary x3. Validator, studio form and economy fast profile follow (1-10).
- Treasure Vault: profile["treasury"] holds owned treasures for good, profile["treasure_levels"] their levels,
  profile["treasure_pick"] the one treasure each champion carries (Progression treasury/win_treasure/upgrade_treasure/
  choose_treasure/levelled_treasure; economy treasure_upgrades at epic relic prices). A boss's loot choice puts the
  pick in the Vault (or a free level up to 5, then currencies); it no longer joins the run deck, and Treasury cards no
  longer appear in card offers (TREASURY_CHANCE 0).
- Carried treasure: Progression.start_bonuses adds "treasure" (not in fixed-star trials); AdventureRun.start puts one
  copy in the deck (state "treasure"); removal stops, purges and traders refuse it. In battle Combat draws it by
  Round 3 if it is not in hand yet (players[p].treasure, _call_treasure; old battles have no such config field).
- Treasure levels: derived ids "<card>^<level>" built by src/progression/treasure_levels.gd (CardDB.materialize):
  +1|+1 per level on units and equipment, effect numbers x the relic scale, cost -1 at level 5 and -2 at 10, and at
  level 10 Echo: playing it puts a copy ("^10c", no Echo) in hand.
- 140 treasures (tools/treasures_batch2.py): 6 per base region (18 old + 36 new), 6 per Worlds Beyond set, 6 per
  Astralab pack, 8 regionless, each with a `treasure_style` (aggro, swarm, giants, spells, control, defence, gear,
  schemes, mapped onto the synergy buckets in TreasureLevels.STYLES). Boss loot offers: the boss's own treasure, then
  ones fitting the champion's style, unowned first. Pictures: 122 medium OpenAI pictures, looks in
  tools/art/themed_looks/treasures_*.json.
- Screens: champion Relics tab treasure slot + picture picker with region/style filters (src/ui/treasure_ui.gd),
  Collection > TREASURES (the Vault, level-up buttons), relic level badges.
- Tests: tests/suites/relic_levels.gd, tests/suites/treasures.gd (every treasure plays at level 1 and 10, Echo).


## More adventures and bosses for the four newest sets (2026-12-07, thread "Add adventures and bosses for new sets")
Thomas asked for more adventures, bosses and elite encounters for The Drake Clans, The Hollow Carnival, Neon Verge
and The Worldspine (each had one 6-star adventure). tools/set_adventures2.py (pack_adventures' builder, own files only)
adds per set a 3-star adventure (17 stops on a walk, two mid-bosses) and a Nightmare (difficulty 8, 26 stops, four
mid-bosses), all original names and text:
- The Hatching Season / Nightmare: The Wyrm Moot; The Afternoon Matinee / Nightmare: The Show That Never Ends;
  Night Market Run / Nightmare: System Crash; The Foothill Trek / Nightmare: When the Mountains Walk.
- Bosses: every mid-boss champion has its own power (24 `beyond:miniboss_*`), each final boss its own boss power with a
  half-health phase; the Nightmare finals add a third phase at a quarter health (trigger nexus_damaged with a compare
  of the Nexus against nexus_max / 4, once per battle; tests/suites/set_adventures2.gd checks it fires once).
- Elites: set elite powers (3 per set on the Nightmares, 2 milder ones on the 3-stars), a Nightmare omen per Nightmare
  (adventure mutator), and 8 new set foes of other archetypes (raiders, legion, pyre, clockwork, hunters, arcane,
  bastion) that also roll into the sets' 6-star adventures.
- The 3-star roads play their own gentler lists (enemy deck line 0.9, stops `fixed`): the sets' rolled foes are built
  at the enemy deck line and beat new players far more often than older sets' foes.
- Art: 8 adventure pictures (tile + map background) and 64 enemy power icons, $1.91 (ledger
  art/openai_run/set_adventures2_ledger.jsonl).
- Sims (tools/balance_sweep.py, 228 champions, one run each, Story, weaker enemies). 3-stars at level 1, no stars:
  Hatching 62%, Matinee 69%, Foothills 72%, Night Market 74% (Moonward Pilgrimage, an old 3-star, 80%). Nightmares at
  level 30 with every star: Wyrm Moot 39%, Last Show 46%, System Crash 51%, Mountains Walk 58% (Burning Aeries 6-star
  98%, Thorned Throne 17%). First passes were much harder at 3 stars (15-60%): the mid-boss powers of Juno, Tiko, Pip
  and the Broodmother were toned down, not the player.
## Unique 3-stars and signature item rules, base game (2026-12-07, thread "Make star powers and relics unique", step 4)
Thomas: "each of the star powers unique to the champion and very powerful", without the 3-star being tied to the 1-star.
- tools/star_unique_base.py: all 40 base champions get a new 3-star that stands beside the 1-star (the constellation
  node lost `replaces: s1`). The 1-star keeps its name but takes the old "III" numbers, so no champion is weaker at any
  star count. Examples: Veyra's Red Reprisal (an ally surviving damage hits the weakest enemy), Varek's Ashen Duel
  (Round Start duel), Gorm's Second Helping (eats every Morsel at Round End), Mordaunt's Night Terrors (2 to Stunned
  enemies), Kettu's Mountain Quake (6+ cost units hit all enemies).
- Every base signature item (5-star) has a rule of its own after its stats and keyword ("When I block: Heal all allies
  2."), so they no longer read alike (about 540 repeat pairs left the uniqueness baseline).
- Star twins fixed with `fix`: Caius 2 (Round Start spell mana, was Tamsin's text) and 4 (created spells cost 2 less, was
  Liesl's), Corvin 2 (enemy deaths grow your weakest ally, was Gorm's text).
- Tests: tests/suites/star_unique.gd (standalone nodes, item rules, Night Terrors, Mountain Quake, item rule on the
  card); old tests that expected the 3-star to replace the 1-star now accept both shapes.

## Unique 3-stars and signature item rules, Expansion 1, Worlds Beyond, Astralab and the 2.1 champions (2026-12-07, same thread, step 4 part 2)
- tools/star_unique_exp1.py (27 champions, e.g. Nim's Lesson Learned: an enemy's keywords pass to your strongest ally;
  Gilda's Shop Window outfits an epic item each round) and tools/star_unique_beyond.py (60 champions, e.g. Vel-Orrun's
  Tidal Pull, Ayame's Hall Monitor, Tomoe's Open Challenge duels, Silas's Quick Reload, Oxx's Gorged).
- Where the old "III" text (now on the 1-star) was one template shared by several champions, `reword1` / `fix={1: ...}`
  gives it words of its own with the same abilities (Abaket, Aisling, Chiyo, Mereku, Morwen, Ottilie, Ada).
- tools/star_rewrite.py now writes tests/star_unique_done.json (every champion with a standalone 3-star); the Godot suite
  tests/suites/star_unique.gd reads it instead of a pack list, because the 2.1 champions share the expansion1/beyond
  packs.
- tools/star_unique_astra.py: the 18 Astralab champions (game only, no .astrapack export), e.g. Malachar's Iron Grip
  (their second card each round Stuns their strongest unit), Grizelda's Hex Harvest, Thessilune's Mirror Strike.
- tools/star_unique_new63.py: the 63 champions added in 2.1 (Expansion 1 regional, Drake Clans, Hollow Carnival, new
  Astralab court), e.g. Hulda's Melt Down, Ragna's Rockslide, Benedikt's Mace Rack (equip: refill 1 mana, draw 1).
- tools/star_unique_worlds2.py: Neon Verge and The Worldspine (20), e.g. Hrafa's Thunderhead (Footfall attacks hit all
  enemies for 1), Lumen's Crowd Surge (third card a round: 2 Hype to all allies); `reword1` cleared the templated 1-stars shared with older champions.
- Uniqueness baseline 1,140 -> 52 pairs; star_audit, kit_audit and card_wording clean for all 228 champions.
- tools/star_unique_hellbreak.py: the 10 Hellbreak champions, e.g. Vaultmaw's Compound Interest (Debt grows at Round
  End), Rhea's Thunder Front (Round End Pin on the strongest enemy), Velvetine's Stage Presence, Gorrow's Coupling Crew.
- Next: the Frostmere pair Thyra and Odran once their PRs are in main.

## No round-only powers, items keep no once-a-round caps (2026-12-07, uniqueness thread)
- Thomas: no player power, relic, star, Mark or item works only on some rounds, and once-a-round limits stay only on
  card draw. tools/uncap_pass.py now also removes round-number gates written as a compare on the round ("in round 4",
  "rounds 3 and 5", "on even rounds", `any` of those; `is_round_gate`) and covers card items. 16 base adventure powers
  (Late Bloom, Legion Muster, Fog Cloak, Royal Summons...), Rival's Mark, Apocalypse Scroll and Vaeth's Mark now work
  every Round Start from round 1; texts in TEXT_FIXES. Vaeth's stars lost their odd/even and "from round 5" gates in
  star_rewrite_astra.py / star_unique_astra.py. Four items lost their caps (Star Atlas, Hangar Key, Fire-Eater's
  Torch, Slag Gauntlet; also in their sources). Kept: 126 draw caps and 23 caps on effects that would fire
  themselves again (uncap_pass.LOOP). Round-number scaling ("+1|+0 for every 3 rounds") is not a gate and stays.
  Vaeth's support cards Sand Seer, Dusk Bell and The Long Night lost theirs too (astralab_court.py + GATED_CARDS). Left on
  purpose: Vaeth's own level-up clock (counts rounds from 6) and three imported Revelation cards (Revelation Scribe,
  Hourless Monk, the Doom keyword), which are built around the round number. Tests tests/suites/no_round_gates.gd.

- Next: Expansion 1, Worlds Beyond, Astralab, the 63 new champions and Neon Verge/Worldspine, one PR each.


## Missing art filled (2026-12-07, art audit)
- Audit of every picture make_art_list.py lists (8,717): 514 were missing, all of them power icons except one card.
  Painted at low quality ($0.0255 each, ledger /mnt/project-files/art/openai_run/missing_art_ledger.jsonl):
  392 Champion Mark icons (a wax seal pressed with the champion's star emblem motif, in its set's style; silver rim
  for the 3-star Mark, gold for the 6-star; make_art_list.mark_prompt), 28 enemy map effects (node_effects,
  node_effects2), 21 base boss/elite powers (encounters_batch3), 10 pack adventure final-boss powers, 8 curses,
  26 duo bonuses, 28 relic set bonuses (looks from tools/art/missing_icon_looks.py -> extra_power_looks.json) and
  the Champion's Echo card.
- tests/test_every_picture.py now fails when any listed picture is missing, so new content brings its pictures.
- Not pictures by design: Gilda's Outfit/Hone ladder items share one picture per ladder; cosmetics are drawn in code.
## Thyra Glasswinter, the ice witch (2026-12-07, thread "Build an original ice-witch champion")
Thomas asked for a champion in the playstyle of Frostbite control, cheap frozen giants, a colossus and a deck attack that
wins (inspired by a LoR champion; every card, number, name and picture is our own, no flat copy of any card effect).
- Expansion 1, Frostmere, tools/champions63/b8_thyra.py (the usual champions63 kit: 3 forms, champion spell Glacier
  Hymn, 20-card deck, 8 support cards, 2 general cards, stars, signature item, relic Meltwater Phial, both Marks,
  Sleeper's Cradle item, Journey story). Build with tools/champions63/run_chain.sh.
- Sleepers: units with Immobile and the stacking pack keyword Thaw (1 melts each Round Start); at the last one they
  transform into a giant (Glacier Sleeper 2 mana -> 8|8). Melt removes Thaw (Thyra: on every Frostbite). Melted Thaw is
  Meltwater. Thyra levels when 2 Sleepers wake and raises Hrimgard (Thaw 6) on the board; Hrimgard wakes as a 12|12
  Overwhelm that buries 1 card from the bottom of the enemy deck per Meltwater, never below 3, and 1 more each Round
  Start. That levels Thyra to her final form; with both on the board, Round End with 3 or fewer enemy deck cards wins.
- Thomas's additions (20:57): Rimehide (pack keyword: When I survive damage, +2|+2) on Thyra's forms, her units and the
  awake giants; Hailfall and Shardstorm deal 1 to all units with op damage `spare_allies` (your own units take none of
  it but still count as surviving damage, Combat.spared_hit), so they feed Rimehide. Star powers unchanged.
- Rework 2026-12-08 (Thomas: self-damage was only meant as a bonus; her plan is 9-mana countdown landmarks that open
  into 8|8 giants, then the colossus that leaves the enemy 3 cards): Glacier Tomb (9, countdown 3, Frostbites all
  enemies, opens into an 8|8 Tomb Giant with Overwhelm that buries 2) and Crypt of the Frost King (9, countdown 4, two
  giants; reward card). Melt now also counts your landmarks down. Tombs come from Thyra (when summoned, 4 less),
  Thyra's level-up, Tomb-Wright (new, 2 less), Tomb-Ice Matron, the 1-star, the 4-star (3 less in hand and deck), the
  relic (4 less) and the 3-star Mark (a new tomb each time a countdown ends). Level up: 2 giants rise (counter
  giants_risen: tombs and Sleepers). Hrimgard buries 2 per Meltwater, never below 3. Rimehide only on Thyra and the
  giants; Hailfall left the starting deck (reward card). Sim (champion_matchups games=4): 91% (was 78%). Art: 4 low
  pictures, $0.08.
- Engine: trigger on_stacks_gone, keyword loss_counter, mill bottom/leave (EFFECT_ENGINE.md "Thyra"); card_curve values
  Melt at 1.3 per Thaw and printed Thaw at 0. Art: 44 OpenAI pictures ($1.05, logged), sheet
  /mnt/project-files/art/new_champions/thyra_glasswinter.jpg.




## Smaller PC download (2026-12-07, thread "Shrink the PC download")
Thomas asked whether the PC download could be smaller: the 2.3 Windows zip was 1.30 GB (card pictures 822 MB, game
data .pck 169 MB zipped, power pictures 142 MB, items 48, relics 40, exe 38).
- Pictures: tools/windows/build_windows.sh now copies art/ through tools/windows/pc_art.py, which saves every JPEG
  as a WebP of the same pixel size at quality 80 (1,086 MB -> 758 MB; SSIM about 0.97-0.98 against the git JPEG as
  the full card view draws it; side by side no visible change). Sizes stay: the full card view draws a card picture
  about 680 px wide at 1080p and wider at 1440p, so the 704 px files are what it needs. `PC_ART_WIDTHS=cards:576,
  powers:400,relics:400,items:400` would take the pictures to about 531 MB (zip about 0.7 GB) at the cost of a
  slightly softer full card view; `PC_ART=copy` ships the git files as before. git art is never changed.
- Updater: the in-game update leaves files the new zip doesn't ship, so Updater.drop_replaced_art (called from
  apply_files) sets aside every art/.../<name>.jpg|.jpeg whose <name>.webp came with the update (else ArtFolder
  would keep finding the old .jpg first). HOW TO RUN.txt says to unzip a manual update into a new folder.
- Game data: the 55 Astralab pack images were imported lossless (48 MB of the .pck; on PC every one is covered by
  an art/ picture, phones already made them lossy): their .import files are now lossy (quality 0.7). docs/ is left
  out of both presets (3 screenshots, 4.4 MB). The .pck went from 189 MB to 141 MB.
- Estimated zip: about 0.92 GB (from 1.30 GB). Music was checked and left alone: the tracks are already about 60 kbps
  (the 35 retired CC0 region tracks, 23 MB, still ship on PC; phones leave them out).
- Tests: tests/test_pc_art.py, tests/suites/updater.gd test_apply_drops_old_jpg_art_replaced_by_webp.

## Girlfriend mode (2026-12-07, thread "Add a joke Girlfriend mode setting")
Thomas asked for a playful "Girlfriend mode" as one box to tick (Settings > Gameplay, setting `girlfriend_mode`, off by default). Rules in src/progression/girlfriend_mode.gd; with it off nothing changes.
- Comfy rules: AdventureRun.run_rule adds RUN_BONUS while `state["girlfriend"]` is set (shops -50%, battle gold +100%, healers +50%); Progression.apply_run doubles champion XP. main keeps the run's flag in step with the setting (wherever it sets offer_style), so switching mid-run takes effect at once.
- Heart Shield: each adventure battle freezes `state.combat["girlfriend"]` at start (like enemy_strength); encounter_config gives the player side `heart_shield: 1`, and Combat.damage_nexus leaves the Nexus at 1 the first time it would fall to 0 (fx `heart_shield`, player key `heart_shield_used`). Old saves and sims have no shield.
- Posy (src/ui/cheerleader.gd): an original cheerleader drawn in code under your name plate in battles against the AI. She lives on main, not the page, and poll() reads the battle: cheers kills, Nexus hits, level-ups and the Heart Shield, pops beaten enemies into hearts, and after 14 s on your move (or a tap) suggests what the normal AI would play on your side.
- Look: UITheme.sweetheart turns the "playable" glow pink (standard palette only); board_look and the Nexus orb use the cosmetics board_sweetheart / nexus_heart (HudWidgets "heart" shape, draw_heart); TableSurface rims show the theme colour; battle and elite music become the map's tune (bosses keep theirs).
- Rewards: "Pick for me ♥" on reward screens picks the rarest choice (GirlfriendMode.auto_pick).
- Achievements (content/base/quests/girlfriend_mode.json): Saved by Love, You Pick Babe, Good Listener, Date Night (unlocks the Sweetheart table for good), Hopeless Romantic (unlocks the Heartlight Nexus). Stats recorded through Goals.record_event in main._record_battle_goals and AdventureScreens.pick_for_me; gf_adventures_won comes from Goals.run_stats.
- Tests: tests/suites/girlfriend_mode.gd. Screens: tools/girlfriend_shot.gd -- battle|hint|reward|settings_gameplay.
- Posy's animations (Thomas: "give her couple of animations"): idle sway, breathing and blinks; cheer (hop, pom-poms thrown up, wink, floating hearts); think for hints (head tilt, one pom-pom waving, a gold "!"); sad when you are hurt or lose (droop, closed eyes, a tear); Heart Shield rings; a twirl when you win; her mouth moves while she talks. All off with Reduce motion. Record a clip with tools/posy_frames.gd -- <dir>.


## The Hellbreak pack (2026-12-07, thread "Build an original demon-hunter weapon pack")
Thomas asked for a demon-hunter region in its own pack with its own weapon card type. Everything is original: no names,
looks, weapons, familiars, lines or systems from any existing game (agreed boundary; only broad playstyles).
- Pack `content/packs/hellbreak` (region "The Hellbreak"), built on the champions63 framework: hunters in
  tools/champions63/hellbreak.py, demon villains in hellbreak_villains.py, set rows (adventure, foes, relics, powers,
  Arm items, lore, region pictures) in hellbreak_set_extras.py (`--content`, `--lore`), looks in hellbreak_looks_extras.py.
- Card type: Hellforged Arms = equipment with pack subtype `arm` (Hellforged: Forge 1 when the wielder kills).
- Hunters: Sol Gallagher (kills conjure Arms), Ambrose Holt (Hour counter -> Severance), Teo Brannick (Rigs, Hot Swap,
  Flair execute), Bridget Kane (guns, launcher), Rhea Brandt (throws Arms: Stun + Pinned).
- Villains (playable and the pack adventure's bosses): Vaultmaw (Debt -> Souls, wins at 20 Souls at 6 stars),
  Cressida Lune (Infused), Harrow Crane (Quarry -> trophies), Velvetine (Bewitched: borrows enemies until Round End),
  Gorrow, the Last Train (Carriage: grafts into the strongest ally).
- Engine: Combat.note_throw (trigger ally_throws), value {"stat": "equipped", "of": target}. Tests
  tests/suites/hellbreak_engine.gd, hellbreak_pack.gd.
- Adventure hellbreak:adv_midnight_on_the_break (difficulty 7): mid-bosses Gorrow, Velvetine, Harrow; final boss Vaultmaw;
  secret boss Cressida.
- Own ElevenLabs music (map, two battles, boss) and sound effects; art $11.03 (ledger art/openai_run/hellbreak_ledger.jsonl).
- New-pack hooks touched: card_curve ID_RE/STACKS/KEYWORDS, foe_power_looks pack list, pack_adventures place_art,
  journey_stories packs(), make_art_list (themed "card_theme"/"object_cards"), sound_map THEMES, region_icons, music_jobs.
- Equipment items may not carry `subtypes` (the Godot loader takes them on unit/champion items only): the Arm items use
  a deck rule ({"deck": "arm", "at_least": 3}) instead.
## Related cards and keywords beside powers, relics, items, Marks and stars (2026-12-07, thread "Show previews of cards that powers create")
Thomas: "with powers is there a way to see the card if it says create a x card in hand", then "same for any of the
powers that have keywords on them". Like the associated cards a card game shows beside a card.
- src/ui/card_refs.gd (pure, tested): CardRefs.cards(db, what) lists the cards a power, star power (prestige tiers
  too), relic (ranked too), item, Mark, constellation node, treasure or card creates, summons, transforms into or
  otherwise names in its effect data (never the text); conditions/requires/synergy fields are skipped, a Mark or star
  node is followed into its power, a card's items count. CardRefs.keywords lists the keywords its effects grant or
  name (keyword params, an item's own keywords), then keywords and rules words its text names (CardText.glossary,
  no timing words), at most 4.
- src/ui/ref_peek.gd (main.ref_peek): a panel beside whatever the pointer is on with those cards (full card faces,
  190x266 for one or two) and keyword boxes with icons. Sources: meta "ref_source" (an id or entry), "power_id"
  (enemy power rows), "zoom_card" (deck rows, treasure tiles), else a CardWidget (a power drawn as a card shows cards
  and keywords; a real card shows the cards it makes, not on battle screens). With a mouse the panel lets the pointer
  through and goes when it leaves; on touch a long-press opens it (TouchInput.ref_peek) and it stays until the next
  touch outside it, so its cards can be tapped open in the full card view.
- Tagged: reward medallions and power/relic reward cards, shop wares, trader power trades, the run panel's powers,
  relics and set bonuses, run viewer tiles, stop preview enemy powers, the battle's enemy effect chip, relic picker,
  inventory and slots, constellation stars (bonus stars too), Marks, Codex rules, deck rows, treasure tiles. New
  screens that list a power/relic/item: set meta "ref_source" on the row (mouse_filter not IGNORE).
- Battle hover panel: the hovered card's related cards (main.related_cards: own effects + its items, two at most).
  Full card view: its RELATED CARDS now include cards its items make.
- Check with tools/ref_peek_shot.gd (scene=, options=, pick=, touch phone; scene=battle_inspect). Tests
  tests/suites/ref_peek.gd.
## Hinako Sorano, the Girl Who Became the Sky (2026-12-07, thread "Build an ascending goddess transformation champion")
Thomas asked for a transforming champion "like Goku but not Goku": an original schoolgirl who rises into an eternal
goddess, her hair turning weightless and ethereal (a silver-grey braid at Thomas's pick, never spiky or gold), a broken goddess form that stacks
keywords every round, a deck built around her and her as the only win condition. She is a Hikari Academy champion in
Worlds Beyond (tools/champions63/hinako.py, pack beyond, tag "hinako"; art looks tools/champions63/hinako_looks_extras.py).
- Five forms, each reached by either of two Trials (level_paths that share the next form): survive damage twice or block
  once; kill a unit or strike the enemy Nexus; receive 3 Devotions or cast 2 spells; be on the board at a Round End or
  strike with 12+ Power. Godspark (her keyword) heals her fully on every rise; she keeps every buff and keyword.
- Goddess of the Open Sky (12|12): Round Start 3 Divine Gifts (a random keyword, +2|+2 when she has it, stacking
  keywords get 2 stacks); Round End 1 Worship; 3 Worship wins. 6-star Eternal Sky: 2 more Gifts and 1 more Worship.
- Devotions (pack subtype "devotion"): every card that buffs her adds 1 Devotion while she is on the board. Her 8
  support cards each buff her a different way (heal, Power on attack, SpellShield + Tough, Trial steps, revive in her
  highest form, draw her, shared keywords, Round End growth).
- New champion field `unit_items` (AdventureRun.roll_unit_item): units picked up in her runs arrive with a Devotee's
  Charm (When summoned: Grant Hinako +1|+1, counts as a Devotion).
- Tests: tests/suites/hinako_ascent.gd. Sim (tools/champion_matchups.gd games=4, no stars): 74% vs the 40 base
  champions (41% before the Trials were made quicker and she got Tough). Art: 37 OpenAI pictures plus 8 repaints of her forms, $1.17.



## Everywhere buffs (2026-12-07, thread "Add Everywhere buffs across the game")
Thomas asked for an Everywhere buff keyword and for the places that fit it to use it.
- Engine: `buff`, `grant_keyword` and `add_stacks` take `"everywhere": true` (and `"scope": "adventure"` to keep it for
  the whole adventure). The buff lands on the matching units on the board at once and on every matching unit card of
  yours wherever it is: hand, deck, created or summoned later, recalled and replayed. Who it reaches: your units, your
  champions, a subtype or keyword group, or one card and its copies. Equal buffs merge, counter `everywhere_buffs`.
  EFFECT_ENGINE.md "Everywhere", CONTENT_SCHEMA.md "Everywhere buffs".
- Look: keyword Everywhere (tooltip, icon art/keywords/base--everywhere.png, $0.02 low), shown in card text and as a
  mark on hand cards and board units that carry one; hand cards show the bigger stats and the keywords given (the AI
  reads the same numbers through Combat.shown_stats). Studio: the rule builder offers the two new fields.
- Content: tools/everywhere_pass.py turned 297 player effects into Everywhere effects: 169 cards, 7 treasures, 35 star
  powers, 23 Champion Marks, 28 relics, 27 card items, 8 adventure powers, across base, Expansion 1, Worlds Beyond and
  the three Astralab packs. Change list: docs/balance/everywhere_2026-12-07.md. Rule: permanent buffs/keywords/stacks
  for your champions or a subtype/keyword group, fired once or once a round (spells, When played/summoned, Game Start,
  Round Start/End, level-ups, Countdowns, Last Breath); treasures also for plain "your allies". Enemy powers and
  enemy-only cards are untouched (buffs only, enemies not stronger).
- Sims: the 64 most-affected champions on Nightmare Ashen Road (level 30, every star, 8 runs) went from 56.2% to 60.5%
  wins; none lost more than noise. Enemies unchanged.
- Tests: tests/suites/everywhere.gd (engine, filters, merge, adventure scope, clone, hand display), tests/test_everywhere_pass.py.


## Adventure powers made unique (2026-12-07, uniqueness thread, Thomas tapped "All 7 power directions")
- Powers join the uniqueness check (tools/uniqueness_check.py reads every offered power).
- Repeat clean-up: tools/power_rewrites.py (POWER_REWRITES, 175 entries; uniqueness_pass.py applies them, each guarded
  by its old text) rewrites near-twin powers into their own ideas and trims Round Start openers down to engines
  (16 powers moved to other triggers).
- Rule-breaking legendaries: plain-number legendaries now bend a rule: new keyword rules `buffs.stay` (round buffs to
  your allies last; Thousand Banners), `spells.double` (spell damage doubled; Mana Wellspring), `nexus.shield` (Heart
  Shield points; Undying Ember), `nexus.tough` (your Nexus takes n less from each hit; Eternal Light); others echo a
  trigger (Sun God Ascendant: Round Start twice, Final Form Festival, Clockmaker's Heart, Wheel of Ages, Showstopper,
  Thieves' Guildmark, Eternal Dynasty), copy the first card each round (Infinite Library), revive the first ally that
  dies (Gravekeeper's Lantern; uncap_pass LOOP ally_dies -> revive), or change the run (Vein of Plenty +50% gold).
  Round Start now goes through `_broadcast`, so echo works on it.
- II versions: a universal power you already hold can be offered again as "<name> II" (the prestige tier-1 build,
  AdventureRun.POWER_II_*), instead of plain duplicate copies.
- Batch 4 (tools/powers_batch4.py -> content/base/powers/adventure_powers4.json, icons art/powers, looks
  tools/art/power_looks4.json): 29 standing-rule powers (Everywhere rules for a keyword, subtype or cost band) and 20
  random powers (choose_random / chance). 49 low-quality icons.
- Shatterglass and Infinite Reflections lost the dead "Reflections have 1 Power" line (Reflections are Immobile since
  PR 199); Shatterglass grants your allies +1|+1 when one shatters so it no longer reads like Dorrit's relic.
- Thyra Glasswinter got a standalone 3-star (Tomb of Glass) and a rule on her signature item (star_unique_new63.py).
- Tests: tests/suites/power_rewrites.gd, power_rule_breakers.gd, power_ii_versions.gd, powers_batch4.gd.

## Odran Rimeborn, the Spirit-Walker (2026-12-07, thread "Build an original spirit-stance champion")
Thomas asked for a spirit-stance champion of our own (playstyle only: own name, spirits, cards and numbers; no tiger,
turtle, bear or phoenix), in Frostmere, Expansion 1. Built on the champions63 framework: tools/champions63/odran.py.
- Spirit Calls: "Call a Spirit" (conjure subtype spirit_call, `tokens: true`) offers 3 of 4 free Burst Fleeting Calls:
  Boar (+2|+0, Overwhelm), Wolf (+1|+1, Quick Attack), Elk (+0|+2, Regeneration), Owl (+0|+1, draw 1, Stun the
  strongest enemy). Odran (keyword Spirit-Walker) takes that Spirit keyword and drops the other three (his last form
  keeps them all). Spirit keywords: Boar (on attack +2|+0 and Overwhelm), Wolf (on attack: attackers +1|+0), Elk
  (Round Start Barrier), Owl (Round End Foresee 1); other cards hand them to any ally.
- Bond (counters odran_bond_<spirit>): a Call with 3 Bond Unleashes that Spirit's beast once (Old Tusk, Greyfang,
  Whitehorn, Hushwing). Level ups: 3 different Spirits taken (odran_kinship), then 1 Unleashed (odran_unleashed).
  Form 2 gets a random keyword per Call (choose_random); the last form deals 1 to all enemies and grows per Call.
- Engine: conjure `tokens: true` (only with a subtype), remove_keyword takes with_keyword/without_keyword. New pack
  subtype expansion1:spirit_call (Batch.pack_subtypes). Tests tests/suites/odran_spirits.gd.
- Sim (champion_matchups games=4 vs the 40 base champions): 86%.
## Celandine Galefair, the Chime-Keeper (2026-12-07, Thomas: a chime deck)
- Expansion 1, Starweald (mountain monastery: a patient build-up deck; wind chimes, not bells, because Saint Odile in
  Eternal Light is the bell champion). Kit in tools/champions63/celandine.py (tag celandine; run
  tools/champions63/run_chain.sh). Original character; only the "collect chimes to scale" playstyle is borrowed.
- Engine: card field `chime` (Combat.ring_chime: a Chime rings when drawn, its effects run for the drawer, counters
  chimes_rung / chimes_rung_round, trigger chime_rung, then a replacement draw only while a non-Chime card is left,
  so a deck of Chimes never decks you; opening hands send Chimes to the bottom), `chime_pull` (a drawn Chime pulls
  that many more Chimes from random places in the deck and rings them), op `ring` {count, all} (from the deck, no
  replacement draw), shuffle_into_deck `together` (one stack; not used by Celandine: Thomas wanted Chimes scattered).
- Her engine is a level-1 reward power (expansion1:power_wind_through_the_chimes): every summoned ally shuffles
  1 + (Power + Health) / 6 Chimes, doubled after 8 have rung. Level rewards may now start at level 1 (validator.gd,
  validate_content.py): use level 1 only for a champion's own always-on engine. core.py Champion.innate holds such
  powers. Play local and champion_matchups have no level rewards, so she plays there without it: sim her with
  balance_sweep.py (adventures).
- Forms: 8 rung -> Wind-Singer (rings 1 on summon and Round Start), 20 rung -> Voice of the High Wind (rings 2,
  every Chime deals 1 to the enemy Nexus). Keyword Resonant (+1|+0 per Chime). Stars push generation (1/3-star extra
  Chime per summon, 3-star doubles at 5, 6-star triples) and blessings (4-star two blessings, 5-star team +1|+0).
- AI: shuffle of own Chimes scores 0.7 each, op ring 1.2 per Chime in deck. card_curve values a Chime shuffle 1.0 and
  a ring 2.0 each. Tests tests/suites/chimes.gd. Art 37 pictures $0.85 (ledger
  /mnt/project-files/art/openai_run/celandine_ledger.jsonl), sheet /mnt/project-files/art/new_champions/celandine_galefair.jpg;
  ElevenLabs champion + Resonant sounds (33 credits).


## Prestige re-tune on the unique stars (2026-12-07, thread "Add champion prestige tiers")
- Gold tier numbers grow x5 (was x4) so Gold is a real step over Silver; Silver and Gold prestige enemies are a
  little stronger (AdventureRun.PRESTIGE_ENEMY). Sims and numbers: docs/designs/champion_prestige.md
  "Re-tune on the unique stars".


## Ottoline Tickwell, the Clocksapper (Expansion 1, Gearhaven, 2026-12-07)
Thomas asked for a champion whose charges count down on the board, go off for damage, force a draw, and plant the next
charge when one is drawn, so a deck full of them chains explosions; then "make her an explosives expert" with many
kinds of charge. Original character and words (no time mage, no "Time Bomb" card name).
- Kit: tools/champions63/ottoline.py (Batch tag "ottoline"; run tools/champions63/run_chain.sh). Forms: Ottoline
  (shuffles 2 Clockwork Charges near the top; level at 4 countdowns), Chain-Wright (a countdown ending advances your
  landmarks 1: real chain reactions; level at 10), the Grand Detonator (also adds 1 Blast per countdown).
- Charges (subtype `charge`, keyword expansion1:armed): Clockwork, Shrapnel, Flash, Twin-Cog, Thunder Keg, Frost,
  Smoke, Firework Rocket, Sticky, Mining, Confetti, Mortar Shell, plus support Echo Charge/Rigged Crate and the
  general Pocket Charge. Most "draw a charge" (draw subtype charge) when they go off: a plain draw on every charge
  decked her out (26% win rate in the matchup sim); drawing only charges keeps the chain and never empties the deck.
  Blast (counter) adds +1 to charge damage. Grab Bag and the 1-star shuffle random charges from the arsenal.
- Engine (EFFECT_ENGINE.md "Armed bombs"): keyword field plant_when_drawn, counter bombs_go_off_when_jammed (4-star
  No Duds), counters countdowns_round/bombs_planted, op copy_landmark, ally_countdown_completes carries event_card.
  core.py: a Champion with alone3 = True keeps a standalone 3-star (no "replaces").
- Stars: Packed Satchel, Spare Springs, Morning Delivery (standalone 3-star: plants a Shrapnel Charge each Round
  Start), No Duds, Demolition Crew (+ Sapper's Goggles), The Last Tick (3 countdowns in a round set off the rest).
- Sims: tools/champion_matchups.gd games=4: 89% vs the 40 base champions (74% before Detonate became untargeted; Pell 89, Wrack 92). Tests tests/suites/ottoline_bombs.gd.
- Art 48 pictures $1.58 (ledger /mnt/project-files/art/openai_run/ottoline_ledger.jsonl). OpenAI's filter refused
  four bomb prompts; at Thomas's request they got new scenes without bombs. New charge looks should show what the
  charge does, not the charge itself.
## Pets (2026-12-07, thread "Add animated pets to the game")
Thomas asked for about ten animated pets like Posy, a penguin and an otter among them, then Harry the hamster; cute, in the game's look, and each with a small bonus (he picked "Small bonus each" over cosmetic only). All drawn in code, no art spend.
- Eleven original pets in src/ui/pet_art.gd (pure drawing, 100 x 100 space, three-tone shading, rim light, big glinting eyes, blushes, a glow on the ground): Pebble the penguin, Ripple the otter, Fen the fox kit, Mochi the bunny, Bramble the hedgehog, Hoot the owl, Clank the clockwork pup, Bloop the jelly slime, Wisp the star sprite, Cinder the dragon hatchling, Harry the hamster. Moods: idle (breathing, blinks and each pet's own trick: belly slide, pebble toss, smoke puff, head turn, curl and roll, ear flick, twirl, steam, tail swish, big bounce, hamster wheel), happy, sad, sleep, pet (hearts). Reduce motion freezes them.
- A cosmetic slot "pet" (assets/cosmetics/cosmetics.json, look {kind, perk}) plus "No pet". Pebble and Ripple are owned from the start; the others unlock by achievements (Mochi by the new "Best Friends": pet your pet 30 times, stat `pet_pats`). Quests > Cosmetics shows each pet moving with its perk.
- Perks are powers with `"pet": true` in content/base/powers/pets.json (never offered). main.pet_bonus adds the worn pet to a new run (AdventureRun state `pet` + `pet_power`, frozen for the run); AdventureRun.pet_powers() feeds run_rule, after-win pay and every battle's player powers. Sims and old saves have no pet. Perk icons art/powers/base--pet_*.jpg are rendered from the code drawings by tools/art/pet_icons.gd.
- In battle the pet (src/ui/battle_pet.gd, on main like Posy) sits under the Auto pass switch and reacts to the fx stream; on the map it walks beside the champion token (MapPet). Tap a pet anywhere to pet it.
- Tools: tools/pet_sheet.gd (contact sheet of every pet in every mood), screenshot scenarios cosmetics_pets and cosmetics_battle. Tests tests/suites/pets.gd.

## Pets batch 2: 100 pets in four tiers, Pet Treats, pet sounds (2026-12-08)
Thomas: "work on more pets, have them at different tiers of effect, and look for sound effects for the pets as well, should be 100". All drawn and voiced in code, no spend.
- 100 pets: 40 Common, 30 Rare, 20 Epic, 10 Legendary. The eleven hand-drawn pets keep their drawings in src/ui/pet_art.gd and move into tiers (Hoot, Fen, Mochi Rare; Clank, Wisp Epic; Cinder Legendary); their perks were only ever made stronger (Fen 20% off shops, Mochi +50% healing, Hoot draws 2, Clank +2|+2 and a draw, Wisp also grows the weakest ally, Cinder also pings the strongest enemy). The 89 new ones are recipes in assets/pets/pets.json drawn by src/ui/pet_maker.gd (body plans sit/bird/blob/float/fish/bug/coil/bot/frog/shell, ears, horns, faces, marks, wings, tails, hats and props, flair motes, its own idle trick); PetArt.draw falls back to the maker for any kind it does not draw itself.
- tools/pets_batch2.py is the source of truth: the PETS table writes assets/pets/pets.json (look, tier, call), content/base/powers/pets.json (perks, rarity = tier), the pet block of assets/cosmetics/cosmetics.json and content/base/quests/pets.json (Best Friends plus four adoption achievements). `--check` is in tests/test_pets_batch2.py (also: every look word is one pet_maker draws, every call voice exists, every pet has a perk icon). Perks follow the house rules: per-battle "first time" triggers (per_game), no once-a-round caps, nothing aimed at the enemy Nexus by stars; Common = small, Legendary = rule benders (spells double, Everywhere +1|+1 ...). Start-of-run perks use the power field `on_gain` (AdventureRun.start applies the pet perk's on_gain).
- Pet Treats (currency `pet_treats`): every finished adventure pays Pets.treats_for (win 10 + 3 per difficulty + 1 per battle won; a loss 2 + half the wins; the guided tutorial none), paid in Progression.apply_run. Pebble and Ripple stay free, achievement pets keep their achievements, the 89 new pets are adopted (cosmetic unlock {"treats": n}: 15/35/75/150 by tier; Cosmetics.adopt, profile cosmetics.adopted; the sandbox adopts free). Goal stat `pets_adopted`.
- Pets page (src/ui/pets_screen.gd, Collection > Pets and Quests > Pets; Cosmetics shows the pet you wear and an Open Pets button): the worn pet big, Pet Treats, tier filters with counts, tiles in LazyList slots whose pets redraw at 20 a second (Pet.frame_gap), Wear / Adopt buttons. Screenshot scenario cosmetics_pets (also in tools/scroll_check.gd).
- Sounds: ten little animal voices in src/ui/sound_synth.gd (chirp, squeak, mew, yip, purr, croak, coo, trill, honk, beep). Each pet has its own call (pets.json "call"); src/ui/sound_map.gd builds "pet:<kind>" (pat), "pet_happy:", "pet_sad:", "pet_sleep:" and "pet_trick:" from it. Pets play them through on_sound -> main.pet_sound (Settings > Sound > Pet sounds, on by default; moods other than pats at most one per 0.6 s per pet). Every fifth pat the pet does its trick.
- Tools: tools/pet_sheet.gd (grid, tier=, kinds=), tools/art/pet_icons.gd (all 100 perk icons with a tier ring, only= for some). Tests tests/suites/pets.gd.

## Fix: no pet until you pick one (2026-12-08)
Thomas: with no pet selected the penguin still showed on the map. Pebble was the slot's default, so every player who never picked a pet walked with it (and got its perk). The "No pet" entry now has `starts_worn: true` (Cosmetics.default_of prefers it; written by tools/pets_batch2.py), so nothing follows you until you pick a pet. A run that already started keeps its pet's perk, but picking No pet hides the pet at once (main.pet_kind). Test pets.test_no_pet_picked_means_no_pet_on_the_map.

## Annis Blackmere, the Drowned Mirror (Expansion 1, Hollowfen, 2026-12-08)
Thomas asked for a champion that copies enemy units and makes them fight each other, plus deck units that make
twisted copies of enemy units that are stronger, with extra keywords and stats. Then he asked that the fight play out
as a free attack, and that each copy fight its original ("Both"). The character and words are original. It doesn't
overlap Ul-Shen, who makes exact copies, or Casimir, who steals units.
- Kit: tools/champions63/annis.py (Batch tag "annis"; run tools/champions63/run_chain.sh). Forms:
  - Annis Blackmere: when summoned, a Distorted copy of the strongest enemy in hand, then Sow Discord. Levels up
    after 3 Distorted cards, counted by counter annis_distorted.
  - Annis, the Crooked Reflection: also Sows Discord at Round Start, and every Distorted card Sows Discord. Levels up
    after 4 Discord kills.
  - Annis, Queen of the Black Mere: Sows Discord twice at Round Start, and Distorted cards get +2|+2 more.
- Cards:
  - Changeling: becomes a Distorted copy of the strongest enemy and fights it.
  - Bog Mimic, Drowned Double, Reed Mimic, Drowned Sister and Murky Reflection make copies in hand.
  - Twisted Shade and Crooked Reflection summon copies straight onto the board.
  - Black Water, Whispering Hag, Fen Rumour, Mere Cauldron and Whisper Campaign Sow Discord.
  - Blood Feud makes every enemy strike another enemy.
  - Champion spell Mirror Hex; 8 support cards; 2 general reward cards (Envious Wisp, Murky Reflection).
- Stars:
  1. Black Water Gaze.
  2. Fen Hearth.
  3. Spoils of Spite (standalone 3-star): a Discord kill gives you a Distorted copy of the dead unit.
  4. Mirror Law (rule change): the fighter strikes twice.
  5. Crooked Court: Distorted summons give all other allies +1|+1 Everywhere. Signature item Bog-Glass Locket.
  6. The Drowned Court: every enemy strikes another enemy at each Round Start.
- Other kit pieces: relic Scrying Bowl, two Marks, champion item Mere-Water Vial. Champions63 Batch can now carry
  extra items (`B.items`, written to items/champions63_<tag>.json).
- Art: 37 pictures for $0.86 (ledger /mnt/project-files/art/openai_run/annis_ledger.jsonl).

## 2.4 release sweep (2026-12-08, polish thread)
- Phone art pack: main's Android build warned at 106.9 MB (Hellbreak, five new champions, 514 painted icons, 49 new
  powers). PR 229: phone cards 208 px and lossy quality 0.50 (estimate 91.9 MB, built 92.6 MB; 89 MiB with pets
  and Annis). The next lever is in stage_project.py's comment. From 2.4 a release has five files: APK, phone art
  pack, phone music pack, Windows zip and SHA256SUMS.txt.
- Release checks on main 59430acc (Hellbreak, Thyra, Odran, Hinako, Celandine, Ottoline, Annis, unique 3-stars,
  power uniqueness, Everywhere, prestige, treasures and relic levels, related-card peeks, Girlfriend mode, pets,
  readable 1x battles, AI for the 2.1 champions, phone music pack, smaller PC download, missing pictures): the PC
  and touch round (adventure start taps at 4 sizes, battle fit, scroll_check at four sizes plus rich, shop, drags,
  boss HUD, touch, window shapes, full-screen clicks, menu notices, music_check, playtest PC and phone,
  studio_drive 597 steps, eight monkey seeds of 3,000 steps): all clean. Phone-layout round as in 2.3: 0 script
  errors; scroll_check phone 2 problems (heavy_upgrade as before, and heavy_item now 6 px over: a longer item text);
  monkey seed 954 reported the Tutorial page (688 px) and a battle (786 px) taller than the 600 px page once each
  with Menu text size Large; tutorials and every screen re-checked with scroll_check at Large and Largest (scratch
  copy that sets ui_text_size) and battle_fit_check at every menu text size, all fit, and a re-run of the seed did
  not take the same path, so not reproduced.
- 2.3 saves (four rich fixtures from a 2.3 worktree plus a monkey save): runs open and play to the end, but a
  battle left half way restarts ("Saved battle could not be replayed") because star powers, powers and cards
  changed under its saved moves. Said in the notes.

## Clearer ability bolts and Nexus hit numbers (2026-12-08, thread "Improve volley and ability animations")
Checked Volley blades and ability damage on 2.4 (PC 1x/3x, phone; `tools/anim_frames.gd -- <dir> full volley|ability [speed=2x|3x] [phone]`, new `ability` demo = a unit's ability hitting the enemy Nexus and a unit). Blades and spell bolts worked; ability bolts were dotted specks flying 0.2 s all at once, and Nexus damage numbers were small and rose into the ENEMY name plate. Now:
- Bolts (zap and spell bolts) are comets: a tapering streak behind a bright head; damaging ability bolts burst into sparks where they hit.
- Zap steps carry their own `flight` (BattleFx.zap_flight(): READ_ZAP_FLIGHT 0.3 s at 1x, ZAP_FLIGHT 0.2 s at 2x/3x); bolts in one move leave ZAP_STAGGER apart (0.08 s at 1x), all within ZAP_STAGGER_MAX 0.32 s. Each hit still lands when its own bolt arrives.
- Nexus damage numbers are at least "big" and rise from the middle of the planet; numbers still rising push the next one aside, so a Volley's "-4 -4 -4" stay readable.
- The volley demo no longer shows its Nexus top-up as healing. Tests: tests/suites/ability_bolts.gd.

## Ottoline: planted bombs tick the soonest one (2026-12-08)
- Thomas: every bomb that gets planted, drawn or played from hand, counts down the bomb closest to going off. New
  target `soonest_ally_landmark` (effects.gd, vocabulary, schema, validator, AI landmark scoring, card curve); every
  Ottoline charge has `on_summon` advance_countdown on it, explained in the Armed keyword text. Test
  tests/suites/ottoline_bombs.gd (test_planted_bomb_ticks_the_soonest_one). Sim (champion_matchups games=4 vs 40 base):
  89% -> 99%, average 3.9 rounds.

## Adventure on one screen, looks per champion, slow pages (2026-12-08, thread "Put adventure setup on one screen")
- Thomas: "we click adventure we can choose the champion and adventure, change all the details we want". Adventure on
  the home menu (and "Start a new adventure" after a run) now opens the setup page straight away
  (AdventureSetup.open_home) on the champion played last (profile "last_champion", saved on EMBARK), Champion tab open.
- Setup tabs: Champion (every champion with search/filters, tap = pick_champion; the chosen adventure stays when the
  new champion may take it, else its next Journey leg), Adventure (Journey legs, adventures, Nightmares as picture
  tiles in place; "Full-screen pictures" opens the paged picker, "Game modes" the modes list), Relics (with the
  treasure), Stars, Mark, Looks, Deck, Plan, Options (curses, duo partner). Modes keep their own champion list and
  have no Champion/Adventure tab. Phones: one tab row that scrolls sideways (SetupTabStrip).
- Looks per champion (Thomas: "cosmetics ... applied to champion instead, to choose different card backs, board colours
  and pets"): Cosmetics.champion_choice/equip_for/clear_for and profile cosmetics.champions {champ: {slot: id}};
  Cosmetics.champion (set by main.cosmetics() from run.state.champion_id via main.look_champion) makes equipped()/look()
  use the champion's own look in its runs; main._clear_screen re-applies the card back; main.pet_bonus(bonuses, who)
  brings the champion's own pet. Usual looks still come from Quests > Cosmetics. Thomas chose to keep achievement
  unlocks; locked looks show how to unlock on the tile.
- Slow pages (tools/perf_report.gd only=flow is new): Treasure Vault (fixed on main in PR 237 at the same time), Journey legs no longer sort every champion per adventure (champion list 0.36 -> 0.16 s),
  Mark tab 0.09 -> 0.03 s (Marks.own_mark), star pictures as thumbnails (constellation 0.57 -> 0.11 s), the Codex
  index is built on a worker thread 4 s after the home menu opens (CodexScreen.prewarm).
- Tests tests/suites/one_screen_setup.gd; real taps tools/adventure_start_check.gd (now walks the one screen;
  0 failures at 1422x800 mouse, 1778x800 touch, 2400x1080 touch phone).

## Unique keyword and card-effect animations (2026-12-08, Thomas: "unique animations for all the keywords" and when card effects go off)
Audit before: all 179 keywords with abilities fired the same icon pop and ring; gained keywords showed only a tag; a card's own When summoned / When I attack abilities had no flare of their own; keywords taken away (Promote, Detention, remove_keyword), tax and stolen cards showed nothing.
- Every keyword (268, base and every bundled pack) has its own look: motion x shape x colour, no two alike. `python tools/keyword_anims.py` writes assets/keyword_anims.json (theme words and abilities pick the look, hand-picked rows for base keywords, clashes settled; `--check` in tests/test_keyword_anims.py). Harmful keywords rain or drip and carry `bad`. A keyword the file does not know (studio) gets a stable look from its id.
- src/ui/keyword_sigils.gd draws them (18 motions, 30 shapes, one self-drawing Control per moment, follows a landing card; speed follows the battle speed, Flashes off drops the glow). 22 card-effect looks (damage, draw, summon, heal, tax, steal...) by the ability's first op (`effect_of`).
- Where they show (keyword_moments.gd, battle_fx.gd): a keyword's ability going off (its sigil, then its icon); keywords gained (sigil per keyword under the tag); keywords taken away (sigil runs backwards, "-NAME" tag; over a new round only harmful ones); units landing with keywords (first two, full effects, three units a move); a card's own ability going off (engine fx `ability` from Combat._resolve_events for unit, equipment and landmark abilities; after the landing keywords). Tax: fx cards how "tax" (hidden in the enemy's hand), "TAXED +N" with coins over the hand; steal_card: fx cards how "steal", the card is shown and flies to the thief.
- Tools: `tools/keyword_sigil_sheet.gd` (contact sheets of every look; `effects` for the card-effect looks), `tools/anim_frames.gd -- <dir> full keywords [speed=3x] [phone]` (demo steps 28-30). Tests: tests/suites/keyword_sigils.gd, tests/test_keyword_anims.py.

## Light 3D battle board prototypes (2026-12-08, thread "Try a light 3D battle board", NOT merged until Thomas picks)
Thomas: concepts for a "light 3D" board, closer to LoR's feel in our own style, reusing the 2D card art (no 3D models).
Three prototypes, all built on the real battle screen; flat 2D stays the default (Settings > Display "Battle board", board_style flat/lit/tilted/tilted_lit).
- B "Lit table" (src/ui/board_depth.gd Lamp, LampShadow): a hanging lamp over the flat board. Two cheap shader passes
  (blend_mul shade, blend_add warm pool, no screen copy), a soft shadow behind every board and hand card thrown away
  from the lamp (show_behind_parent child, redrawn only when the card moves), the table floats over the sky with a
  little parallax (pointer on PC, the phone's tilt via the accelerometer; BattleFx.shift_page key "parallax").
- A "Tilted table" (board_depth.gd Tilt): the battle table is laid out and animated flat as always, then one shader
  pass over a copy of the screen shows it through a perspective camera (homography: far edge in TILT_INSET, near edge
  out TILT_SPREAD, far fog, lit rim). The hand, side columns and panels stay flat (z FRONT_Z). Input: main._input
  calls BoardDepth.remap_input, which re-sends a pointer on the tilted table at the flat spot under it (taps on the
  dark beyond the table do nothing). Every 2D animation and the coming painted effects work unchanged.
- C "3D cards" (src/ui/board3d.gd + tools/board3d_demo.gd, a scripted look prototype, not wired into battles): a
  transparent 3D view over the screen, camera straight down, 1 unit = 1 layout pixel, so a card resting on the table
  sits exactly where the 2D layout put it and a raised card grows in true perspective. Card faces are the game's own
  CardWidgets drawn once into textures (baked after 0.6 s). One DirectionalLight3D gives the faces sheen as they tilt;
  shadows are each card's outline cast along the lamp onto the table, drawn by a 2D layer under the 3D view (shadow
  maps cost more on phones, and shadow_to_opacity / blended 3D shadows draw nothing over a transparent view in the
  Compatibility renderer). Board3D.effect() puts a painted effect in the scene as a lit or glowing quad.
- Tools: tools/lane_shot.gd board=<style> [phone] frames=N (stills), tools/board_depth_clip.gd board=<style> [frames=<dir>] [perf]
  (a fight in motion, frame times and draw calls), tools/board3d_demo.gd [frames=<dir>] [still=<s>] [perf] [no3d].
  Clips and the comparison sheet: /mnt/project-files/screenshots/board-3d/. Tests tests/suites/board_depth.gd.
- Cost (cloud machine, which draws on its processor, phone layout 2400x1080; only the differences mean anything):
  see docs/designs/light_3d_board.md.
- A + C "Tilted 3D table" (Thomas picked it: "i like the tilited and like way c is"; board_style table_3d): the tilted
  table with a 3D mirror of the 2D battle (Board3D.mirror). The 2D board stays the truth (layout, tweens, input); the
  3D view draws every hand card and any board unit a 2D animation lifts (scale up, a move up or down the table: a
  landing, a lunge, a level-up flip; a row sliding aside stays flat). Each 3D card covers its 2D card's place exactly
  (perspective compensated) and the hidden 2D card (visibility layer HIDE_LAYER, culled) still takes input. The 3D
  view is drawn at z 13, under the animation layer (15) and the tilt pass (50), so the tilt bends cards and effects
  together and every 2D effect lands on the 3D card it belongs to.
  What keeps animations right on it: hide_2d hides only the card's face parts; layers an animation adds to the card
  (damage numbers, chevrons, ice, stars, glows) stay and are lifted over the 3D view (OVERLAY_Z); a 2D flash on a card
  (self_modulate over 1) lights the 3D face; faces with moving keyword looks or a living-card light redraw every
  other frame; a new face shows only once its picture has arrived (the 2D card stays meanwhile); the tilt eases out
  to the plain screen along the table's sides, far edge and a band below it, so cards, bolts and callouts crossing
  the edge do not jump or get cut; a BackBufferCopy gives the tilt a fresh screen copy (the painted effects' ring of
  bent air reads the screen too); layers over the battle from z 40 up (VS intro, gear menu, result veil, pet,
  cheerleader) are moved in front of the tilt (_lift_front), the aim layer stays under it. Phones draw the 3D view
  at 70% resolution with 1.5x faces. Checks: tools/anim_frames.gd <dir> full <demo> wide|phone board=table_3d (every
  demo looked at), tools/board3d_play_clip.gd (real hover, drag-play, attack; perf), tools/drag_check.gd board=table_3d.
- Upright hand (Thomas: hand cards "not tilted", but a played unit becomes tilted with the table): a second view of the
  same 3D world, the hand view (Board3D.HAND_VIEW_Z 57, over the tilt pass, under the layers in front at 60), draws
  your hand, so the tilt never bends or cuts it; the lean towards the pointer is gone. A card dragged over the table
  stays upright under your finger (BoardDepth.screen_point of its flat spot, a little smaller further up). A unit
  played from your hand flies in the hand view and leans back as CardWeight.land reports (meta "hand_flight" =
  [turn, frame], Board3D.flight_turn): Board3D._table_pose fits the lean and scale to the card's footprint where the
  tilt shows it (BoardDepth.shown_point, which eases out like the pass), so by the drop it lies at the table's angle,
  and the board view (under the tilt) takes it at the impact. Units on the board are as before. Animations in the
  fx layer (meta battle_fx_layer) over your hand are lifted over the hand view while they are there
  (Board3D._lift_hand_fx, HAND_FX_Z 58). The board view only renders while it has a card, and uses 2x MSAA on PC.
  Clips: /mnt/project-files/screenshots/board-3d/upright_hand_play_pc.mp4, upright_hand_play_phone.mp4,
  upright_hand_before_after.jpg.

## Annis rework: copies on the board (2026-12-08)
Thomas: Annis did not play as intended. Her copies must go on the board (or turn one of your followers into the
copy) and attack the enemy they copy, and enemies should not fight each other. He chose both copy fights.
- Every Distorted copy now comes into play: on the board (Drowned Double, Twisted Shade, Blood Feud, Whisper Campaign
  and others), as the unit itself (Mere Changeling, Bog Mimic, Reed Mimic, Envious Wisp) or by turning your chosen
  follower into it (Black Water, Bitter Feud; 3-star Changeling Tide turns your weakest follower each Round Start).
  Each copy attacks its original at once (target copied_enemy now follows the copy's `copied_from` uid).
- Annis copies every enemy that attacks you (new trigger enemy_attacks). Sow Discord and the Discord keyword are gone
  (icon removed); her synergy buckets are Swarm and Empower. Mirror Law makes each copy attack twice; The Drowned Court
  (6-star) summons a copy of every enemy each Round Start.
- Engine: distort onto `unit` with `into`, Combat.queue_summon_effects, trigger enemy_attacks (vocabulary, schema,
  rule_fit). Tests tests/suites/annis_discord.gd (board copy, follower and self turns, champions never turn, attacker
  copies, Changeling Tide). card_curve scores distort by count and placement.
- 09:33 Thomas: summoned copies are Ephemeral and fade right after they strike (no board slot); followers that turn
  into copies stay. distort param `ephemeral`, the Distorted item ends with a kill on an Ephemeral copy.
  A fading copy grants your strongest other ally +2|+2 (Nightmare Ashen Road max stars fell 8/8 -> 4/8 without it;
  with it 10/12, Ashen Road lv5 7/8, battles 86% vs 40 base).

## Buffs you can follow, cards going into decks, seeded-card and play-style counters (2026-12-08, Thomas testing Celandine: "could not see which units got buffed", an animation when a card is added to a deck, "show the number of that said item in the deck", counters for other champions' play styles)
- Buffs: Effects reports engine fx `lift` for every unit a buff, grant_keyword, heal, add_stacks or set_stats reaches (source unit, op, event card). src/ui/buff_fx.gd (called by BattleFx.plan after the keyword moments) lights the units up one after another (LIFT_GAP, at most MAX_LIFTS), a small bolt flies from the unit, deck pile (Chimes, Talismans) or Nexus that did it, the effect's sigil follows the unit, and that unit's +X|+Y / keyword tag moves to its own moment. Units already hit by a spell bolt keep the bolt's timing. A chime's buffs wait until its "CHIME RINGS" card has been shown (CHIME_WAIT).
- Hand and Everywhere: Combat.change_hand_card reports fx `hand` (cost/stat change of a hand card) -> "hand_buff" steps (sigil, tag, glow on that hand card, your side only); Combat.add_everywhere reports fx `everywhere` -> a sigil on your deck pile, an "+1|+0 EVERYWHERE" callout and a glow on the unit cards in your hand.
- Cards going into decks: shuffle_into_deck now shows on your own side too ("SHUFFLED IN xN", the cards fly from the middle into the deck); recur ("BACK ON TOP") and champions shuffled in show the same way. The pile words sit over the middle (they were cut off at the screen edge beside the left deck).
- Seeded cards: src/content/seeded_cards.gd finds every card that matters while it waits in a deck (chime/hex/talisman flags, Armed `plant_when_drawn` keywords, whatever any card, power, relic, item or keyword shuffles into a deck; champions and self-shuffles left out) and groups them (Chimes, Talismans, Fortunes, Hexes, Charges, else the card's short name). Under each deck pile (label Seeded<side>): "2 Chimes  1 Charge"; the enemy deck shows only what you planted there.
- Play-style counters: src/content/playstyle_counters.gd lists the counters your champions' cards keep (Worship, Held, Wyrm feasts, Blast...; the level-up counter the champion tracker's portrait ring already shows is left out, so are a later form's level-up counters) with their values, numbers already moving first, at most three. Under your deck pile only (label Tracker0; the enemy's would give away hidden cards). Both lines keep to the left column (main.fit_parts, PILE_TEXT_W); the tooltip lists everything.
- Tools: `tools/anim_frames.gd -- <dir> full buffs` (demo steps 31-32; clip /mnt/project-files/animations/buffs_and_deck_shuffle_1x.gif), `tools/battle_fit_check.gd -- <w> <h> [touch] [phone] seeded` (deck pile with both lines; 0 failures PC and phone, edge=large too). Tests tests/suites/buffs_and_seeded.gd, effect_fx.gd.

## Champion test bench and Testing (x50) rewards (2026-12-08, thread "Add a champion testing sandbox")
Thomas: "a section where I can unlock everything for champions but I can control the level of prestige or star powers each one has, for testing" (then: "or just make XP gain and resources 50x").
- Built on the existing sandbox profile (a separate save, everything unlocked, nothing touches the real save). On that profile the one-screen Adventure page gets a **Test** tab first: level (-10/-1/+1/+10, Lv 1/10/20/30/50), prestige tier (Normal to Diamond, per champion), stars (0-6 stars, bonus stars on/off, every star and bonus star on or off by tapping it), relic and treasure levels (1 to 10 for the equipped relics and the carried treasure), and test items on any starting card (search, only items that fit). Relics, the treasure and Marks are picked on their own tabs (the sandbox owns them all, now every treasure too). EMBARK plays the adventure with that setup; the prestige dial offers prestige adventures up to the bench tier.
- Options > Testing switches to the testing profile and back from the same page; the profile switch keeps the device's display, sound, accessibility and control settings.
- Rules: src/progression/test_bench.gd + Progression "champion test bench" (bench_* setters, set_relic_rank, set_treasure_level; all refuse a normal profile, and a bench entry in a normal save is ignored). Switched-off stars stay off at a prestige tier.
- Settings > Gameplay rewards: new "Testing (x50)" economy (base:economy_test) pays currencies and champion XP x50 (economy field xp_multiplier, validated 1-100). It works on any profile, so it does change the profile it is chosen on.
- Tests: tests/suites/test_bench.gd (6 tests). Screens: tools/test_bench_shot.gd (PC and phone).
## Tutorial redo (2026-12-08, thread "Redo the in-game tutorial", Thomas: "you can redo the tutorial")
The tutorial (content/base/tutorials.json + src/tutorial/tutorial.gd) still described the 0.x table (blue diamonds, a
sword token beside YOU, hover-only words) and taught nothing past the shop. Rebuilt on the current screens:
- Every coach step and guided tip rewritten for today's table (Nexus orbs, the mana row under the round ring, the sword
  and YOU ATTACK plate, PASS/ATTACK/BLOCK/KEEP on the ring, drag or click). Steps and tips take an optional `touch`
  wording (Tutorial.text_of; tap, PLAY in the card view, hold a finger), used whenever UITheme.touch is on.
- Lessons: seven (Mana and summoning, Attacking, Blocking, Spells, Keywords (new: Elusive, Challenger, Tough, Quick
  Attack), Champions, Your first battle). Point `enemy_board` added; mulligan steps ring the KEEP ring and the coach
  box sits below the opening hand.
- The Proving Path: a relic stop (Old Armoury, pool relics_tutorial: Hero's Ration, Ironbrow Band, Gate Lantern).
  `keep_relics`: the first win keeps the chosen relic for good (main._apply_run_result; still no XP, quests or
  counts). Tips may be {text, touch, point}: the guide rings what it talks about (src/ui/coach_ring.gd, moved out of
  main.gd, finds controls by name each frame): map stops (NodeButtons are named Stop_<id>), RewardRow, LeaveShop,
  HealButton. The last screen's SHOW ME THE ADVENTURE PAGE (GuideTour, main.guided_to_tour) closes the run and starts
  the Adventure page tour.
- Page tours (tutorials.json "tours", src/ui/page_tour.gd, main.page_tours()): a non-modal coach box + ring that
  walks a menu page; steps may open a tab. "adventure_setup" walks Champion, Adventure (Journey), Relics, Stars, Mark
  and EMBARK. New players (no adventure started) get it once by themselves (AdventureSetup.show -> on_page, only in the
  running game); done/skipped tours are remembered as profile tutorials "tour:<id>".
- Replay: Settings > Gameplay starts with a TUTORIAL section (Guided adventure, Lessons, Adventure page tour, Start
  over = main.reset_tutorial, which brings the main menu offer back). The Tutorial page lists the page tours and its
  lessons scroll. Girlfriend mode and Posy are untouched.
- Tests tests/suites/tutorial_redo.gd (+ guided_tutorial_codex.gd, tutorial_coach.gd updated). Real taps:
  `xvfb-run -a godot --path . --audio-driver Dummy -s tools/tutorial_check.gd -- <w> <h> [touch] [phone] [verbose] [shots=<dir>]`
  plays the offer, the whole guided adventure (battles by taps; a stuck state makes one engine move, counted as a
  fallback), the tour, Settings replay and the Keywords lesson.
## Enemy intent: boss and elite warnings (2026-12-08, Thomas picked it from the "what similar card games do well" research)
Before, enemy powers went off with no warning: a Round Start power from round 3, a Round End power or a boss's half-health phase was only seen once it had happened.
- src/ui/enemy_intent.gd (pure data, no state change): `round_end`, `next_round`, `phase`, `summary`, `chip_text`, `describe`. Reads the enemy side's powers (Combat players[p].powers) by trigger; round conditions (`round_at_least`, a compare on {"round": true}) are checked on a clone one round on; used-up per_game / per_adventure limits drop a power; other conditions are read as they stand now and say "if its condition still holds".
- Battle bar: an amber INTENT chip ("NEXT ROUND: <power> +n", or ROUND END / AT N HEALTH) after the enemy effect chip (main._intent_chip, name IntentChip); hover or tap lists everything. Not shown in replays or hotseat.
- Enemy Nexus: a boss phase still to come is drawn under the number as an amber diamond and "PHASE N" (HudWidgets.phase_at), with the phase powers in the orb's tooltip.
- Screenshot scenario `enemy_intent`; tests tests/suites/enemy_intent.gd. battle_fit_check 0 failures at 1280x800 and 2400x1080 touch phone.
## Battle trials (2026-12-08, Thomas picked them from the "what similar card games do well" research)
Some battle stops now offer an optional trial: one more enemy effect you can take on before the fight for extra gold.
- Rules in AdventureRun ("battle trials" block): `trial_for(n)` (encounter and elite stops only, about 40% of them, a seeded roll from the stop's effect pool minus its own effect; a stop may name `enemy.trial` or "none"; never in guided runs, event fights or adventures with `"trials": false`), `trial_gold` (TRIAL_GOLD: 30 encounter, 50 elite), `take_trial`, `drop_trial`, `trial_taken`. A taken trial is state["trial"] = {node, power, gold}: the enemy gets the power in `encounter_config` (cfg "trial"), a win pays the gold and counts stats.trials_won, a revive retries with it, entering another stop drops it.
- Map: an amber "!" diamond on the stop (NodeButton.trial) with a TrialBadge_<id> button that opens the stop preview; a plain tap still goes straight into the battle (Thomas's 0.40 wish). Stop preview: OPTIONAL TRIAL section with TAKE THE TRIAL / TRIAL TAKEN: UNDO (TrialToggle). Battle bar: a TrialChip.
- Screenshot scenarios `trial_map`, `trial_preview`; tests tests/suites/battle_trials.gd.

## Quick runs (2026-12-08, Thomas picked them from the "what similar card games do well" research)
- New mode `base:mode_quick` "Quick Road" (modes.json, first in the Modes list, open from the start): a generated map of six stops on every walk (MapGenerator opts `quick` -> `_quick_layout`: starting power, a battle, a support champion, an elite / champion item / shop choice, a healer or a power, the boss; no mid-boss, no hidden trail).
- Modes can pay their own rewards: a mode's `rewards` {win, loss} is copied into the generated map and Progression.apply_run reads it from run.state.generated (Quick Road: win 8 fragments, 10 gemstones, 20 stardust; loss 2 fragments; per-battle fragments as usual).
- Screenshot scenario `quick_map`; tests tests/suites/quick_runs.gd.

## Slow pages sweep (2026-12-08, thread "Speed up slow-loading pages")
Thomas asked for a sweep of why pages take long to load. `tools/screen_sweep.gd` opens all 84 screens and tabs (home, adventures, champions and every champion tab, constellation, adventure setup tabs and picker, quests, cosmetics, pets, cache, battles tabs, cards, codex tabs, settings tabs, credits, packs, sandbox, every studio kind, a run and the run viewer) and times each opening plus two frames, PC or `phone` layout. Treasures was left to the thread "Redesign treasure rewards like relics". Desktop numbers, before -> after (headless, cloud CPU; a phone is several times slower):
- Codex first visit 1170 -> ~450 ms: the "where is it used" index (every card, power, relic, item, deck, stop and the economy, 0.65 s) is saved under user://codex_cache named after `db.content_key` (the content cache's hash plus `ContentCache.pack_signature` of every player pack; main.reload_content sets it) and read back in ~65 ms; its scan turns each value into JSON text in the engine and cuts it at the quotes instead of walking it in script.
- Studio entry lists 350-470 -> 50-90 ms and Cards library revisits 460 -> ~200 ms: `LazyList.grid(parent, cell, builds, gap, wide)` is a virtual grid (one Control as tall as all rows, cells made only near the screen and freed far away), used for the card library groups and the studio's entry rows. `LazyList.slot` made one placeholder node per entry (5,000 cards: ~0.4 s before the page showed). The eager first cells are shared by every grid in one scroll list. Use grid() for lists of hundreds of same-size entries; slot() stays for entries that grow to fit.
- Adventures BY CHAMPION 530 -> ~210 ms (Journeys no longer asks `adventure_champions`, which sorted every champion id per adventure per leg; CardDB keeps the sorted list); Packs 390 -> ~120-165 ms (bundled packs' entry counts remembered in user://pack_counts.json, keyed by the files' sizes/times and the version); Sandbox picker sorts [cost, name, id] keys in the engine; champion page tabs and roster picks rebuild only the details column (`menus._redraw_detail`), not the roster (120-180 -> 25-100 ms); constellation 220 -> 85 ms.
- Remembered once instead of per entry: `CardText.glossary` (per keyword table and text), `Marks.ids/own_mark` (sorted once per content), `Goals.achievements` (every group in one pass), `Goals.claimable` (until the profile's bytes or the content change: home visits), `Goals.bought_stars` within a batch, `CardDB.content_card_ids` (while the card table keeps its size), `CardLibrary.filtered` per filter set, UITheme chevron/switch/check icons (drawn pixel by pixel in script).
- Guard: tests/suites/screen_speed.gd, and the CI job "Screen open times" (tests.yml, not a required check) runs the sweep on PC and phone after a warm-up pass and fails when any screen takes over SCREEN_FAIL_MS (1800 ms, about three times today's slowest).
- Still slow-ish on first use only: Studio (~0.55 s) and Cards (~0.5 s) first visits are mostly compiling their scripts; Codex first visit after a content change rebuilds and saves its index (~0.95 s once).
## Painted battle effects (2026-12-08)
- Thomas approved painted VFX (budget up to $35, $3.36 used): 79 AI-painted effect elements (impacts, slashes, shatters, auras, a 16-frame explosion plus shadow, lightning and healing sheets, boss sigils and smoke, phase cracks, novas, region signatures for all 31 regions/sets, keyword pieces), 1.9 MB as WebP.
- src/ui/vfx/painted_fx.gd + shaders (painted add/mix in 2D and 3D, shockwave, dissolve); effects are data in assets/vfx/vfx.json.
- Wired into battles (hits, deaths that burn away, Nexus hits and heals, level-ups, clashes, buffs, Frostbite, ability bolts, casts and champions with their region's signature, boss phases, the finishing blow), boss/elite VS entrances, reward reveals and every keyword sigil.
- Settings > Display > Painted battle effects (Automatic/Full/Light/Off; Automatic is Light on phones).
- Tests: tests/suites/painted_fx.gd, tests/test_vfx_art.py.

## Painted battle effects batch 3 (2026-12-08, Thomas chose "all of it", about $28)
- 575 more paintings ($25.43 at medium quality, none redone; painted-effects total $28.79): a level-up emblem for every one of the 244 champions (lvl_<card>, its star emblem motif in its region's colour), a sigil for every one of the 267 keywords (kwp_<id>, its icon symbol in its colours) and the 22 card-effect kinds (fxp_<kind>), and 42 moving 4x4 sheets (slashes, crushes, crits, three deaths, Nexus crack and heal, two level-ups, boss rise and phase, elite flare, 16 spell families, buff/debuff, shield, stun, summon portal, mana refill, victory, defeat, flawless, legendary reveal, chest).
- Wired in: the champion's own emblem rises as its level-up light settles (BattleFx snapshot "root" = CardDB.champion_root), keyword and effect sigils use their own painting (KeywordSigils recipes carry "id"/"fx"), dear spells play their region's spell sheet (vfx.json regions[].spell), heavy units (weight 3+) open a summon portal, Barrier/SpellShield flash a shield, enemies die in shadow, the round's mana refill glows, and the big effects gained the new sheets.
- Free particles: a vfx.json layer with "particles": N throws N small pieces (CPUParticles2D, or CPUParticles3D on a 3D board; speed, gravity, angle; light quality halves them).
- Sharper big moments: 17 big elements (vfx_art.SHARP) ship at 1024 px.
- Phone size: every element is now imported as lossy WebP (was lossless, several times bigger in the APK); all 654 pictures are about 12 MB.
- Clip: /mnt/project-files/animations/painted_fx_batch3_1x.mp4. Tests: tests/suites/painted_fx.gd (12 tests), tests/test_vfx_art.py (5).
## Win marks (2026-12-08, Thomas picked them from the "what similar card games do well" research)
- Rules in src/progression/win_marks.gd (no UI): a won run writes "mark" (seal tier: 1 plain win, 2-5 a win at prestige Bronze..Diamond) and "heat" into the champion's adventure history (Progression.apply_run -> WinMarks.note_win). Old saves' wins read as tier 1. `seal(profile, champ, adv)`, `champion_best` (hardest adventure won; Nightmares above every normal adventure; generated maps left out), `champions_won`, `best_text`.
- Look: src/ui/win_seal.gd draws a rosette in the tier's colour (crimson with the number for a Nightmare). Champion portraits (menus.prestige_portrait sets ChampionPortrait.win_best/win_text) carry the hardest win's difficulty bottom right and a "Hardest win" line in the tooltip; adventure tiles in the picker (ArtTile.seal) show the chosen champion's seal with WON / WON AT SILVER and "won with N champions".
- Screenshot scenarios `win_marks`, `win_marks_picker`; tests tests/suites/win_marks.gd.

## Bosses that talk (2026-12-08, Thomas picked it from the "what similar card games do well" report: written lines, no audio)
- Every boss stop says a line in a speech bubble beside the enemy Nexus: when the battle opens (after the mulligan and the VS intro), when its Nexus first falls to half, and when the battle ends (defeat or win). A resumed battle does not repeat what was already said; history playback stays quiet.
- Lines: tools/boss_lines_data.py (hand-written lines for the 60 base bosses by stop name; pools for every region, Worlds Beyond set, Hellbreak and Astralab pack with {name}; DEFAULT), built by `python tools/boss_lines.py` into assets/dialogue/boss_lines.json (169 boss stops; `--check` in tests/test_boss_lines.py also fails when a BOSSES entry names no boss stop). All text is original.
- Runtime: src/content/boss_lines.gd (lookup by full name, then the name before a comma, then the region pool, then default; a stable hash picks the line) and src/ui/speech_bubble.gd (follows the enemy Nexus, fades after 4.5 s). main: battle_boss/boss_region (_boss_setup in start_run_battle), boss_moment(), _speech_bubble in _build_overlays.
- Setting: Settings > Gameplay "Bosses speak" (speech_bubbles, on).
- Screenshot scenario `boss_lines`; tests tests/suites/boss_lines.gd.

## Champions that talk (2026-12-08, Thomas: "the same for all champions... their personality and when they level up")
- Your champion says a line in a speech bubble beside your Nexus when you play its card and when it levels up (the enemy playing a champion does not count). Written lines only, no audio.
- Lines: tools/champion_lines_data.py holds a play line and a level-up line for all 244 bundled champions, written from each one's Journey story and description (FINAL can give a final form its own line). `python tools/champion_lines.py` writes assets/dialogue/champion_lines.json keyed by the champion's base card (`--check` in tests/test_champion_lines.py: every champion has lines, none over 90 characters).
- Runtime: src/content/champion_lines.gd (any form finds its champion through CardDB.champion_root); main._hero_speech reads new Combat.fx "play"/"level_up" entries of your side (a resumed or rebuilt battle stays quiet), main._show_bubble draws either speaker's bubble. The setting is now "Speech bubbles" (speech_bubbles) and covers both.
- Screenshot scenario `speech_bubbles`; tests tests/suites/champion_lines.gd.

## Painted pets and Posy (2026-12-08, thread "Add pets and painted pet animations")
Thomas: painted animated sprites for every Epic and Legendary pet plus Posy (an original silver-haired anime girl in a dark fantasy cheer outfit), Harry and Pebble in a high tier.
- Harry the hamster and Pebble the penguin moved to Legendary (tiers now 38/30/20/12); their perks only grew (Pebble: +1|+1 to every ally summoned, the first one each battle also gets Barrier; Harry: Game Start draw 1, after each win heal 6 and +2 max Nexus).
- tools/art/pet_sprites.py paints one 4 x 2 sheet per pet (gpt-image, transparent background, high quality, about $0.04 each; 33 sheets $1.44 incl. one repaint, ledger /mnt/project-files/art/openai_run/pets_ledger.jsonl), and `--cut` splits it by connected parts (a part belongs to the cell that holds its centre), scales every pose alike and stands it on one floor line, into art/pets/<id>.webp (1024 x 512, ~130 KB; phones get 768 wide, stage_project MOBILE_WIDTH "pets").
- src/ui/pet_sprites.gd: sheet cache, pose per mood (happy hops between happy and happy_jump, petted = happy, trick then trick_end, idle blinks and shows off now and then), draw_frame on the pet's floor line. PetArt.draw keeps the code's bob, squash, glow and mood overlays on top of the painted pose; Posy stands in her portrait disc and pops out over its top (Cheerleader.painted_frame: cheer = happy, win/Heart Shield = cheer jump, hint = pleased). Without a sheet (Common/Rare pets, phones without the art pack) or with Settings > Display > Painted pets off, the code drawings stay (Posy's code hair is silver now too).
- Tests: tests/suites/pet_sprites.gd, tests/test_pet_sprites.py. Clips: `xvfb-run -a godot --path . --audio-driver Dummy -s tools/pet_anim.gd -- <dir> kinds=posy,pebble,harry` then ffmpeg.

## Animation audit: missing and plain moments (2026-12-08, Thomas: "audit every animation moment and add what's missing or plain")
- Battle (src/ui/flow_fx.gd, planned in BattleFx.plan after BuffFx): landmark countdown ticks (engine fx `countdown` from Combat.advance_countdown) and the run-out burst, equipment snapping on and Forge strikes (snapshot units carry equip/forge), a swirl and card turn for transforms, your swapped opening cards flying back into the deck before the new ones come in, enemy draws as card backs into its hand, the attack token crossing as a spinning coin on a new round, each new mana gem lighting up. Also: painted Nexus heal, round banner sweep, spell resolve flash, burned cards catch fire and crumble (dissolve), discarded cards tip and drop into smoke.
- Outside battle (src/ui/menu_fx.gd, an overlay owned by main so page redraws keep it): star unlocks, relic set into a slot, treasure picked and levelled, prestige (the page lights in the tier colour), shop buys (coin burst, BOUGHT, a mote flies to DECK & POWERS), dust behind the champion token on the map and a ring where it lands, and a soft light band as a page slides in.
- Reuses the existing paintings; 6 new pieces (forge strike, card ash, dust step, transform swirl, star ignite, equip lock; $0.27, vfx_ledger.jsonl tag vfx_audit).
- Fixes found on the way: the card dissolve shader's glow covered everything already burned (a yellow box when a card burned away); the champion page jumped back to the top after choosing or levelling a treasure (_restore_scroll set the place before the page was laid out).
- Checked on the flat board and on the tilted 3D board branch (PR 246) with tools/anim_frames.gd `flow` / `mulligan` (board=table_3d there); menus with the new tools/menu_fx_frames.gd. Tests: tests/suites/flow_fx.gd.
- Stat changes over the light (Thomas after the clip: "can not see stats that been increased... overshadowed by effect"): a buff's "+2|+2" is now a big dark-backed plate over the middle of the unit, drawn above every painted layer and sigil (battle_juice STAT_Z 9, Juice.stat_burst), shown just after the light lands and held about 1.3 s; the badges that changed swell and glow green with a ring (CardWidget.buff_pop, stat_spots). Hand-card buff chips sit above their sigils too. The painted buff light is a little smaller (scale 0.75). Checked on the flat and 3D boards (anim_frames buffs).
- Themed stat plates (Thomas: "make the stat buff tied to the theme"): the plate is now drawn in the game's own look (Juice.StatPlate): the region crest of the card that gave the buff, then the board's Power diamond and Health hexagon with what each gained (only the stats that changed), framed in that region's colour with an inner gold line and a passing shine; the badge glow (CardWidget.buff_tint), its rings and the painted buff light take the same colour. The region comes from the giving unit, else the card that did it (lift fx card, main.more region_of), else the unit's own; no region means gold. Debuffs stay violet. The buffs demo now buffs from a Starweald and a Crimson Reach card.

## 2.5 release sweep (2026-12-08, polish thread)
- Release checks on main ec72f34e (PRs 233-258: 100 pets and painted pets, painted battle effects and a sigil for
  every keyword, every in-between moment animated, buffs you can follow, enemy intent, Light 3D board, Adventure on
  one screen, Quick Road, battle trials, win marks, talking bosses and champions, the tutorial redo, Thyra, Ottoline
  and Annis reworks, the test bench, x10/x50 economies). PC and touch round (adventure start taps at 4 sizes, battle
  fit, scroll_check at four sizes plus rich, shop, drags, boss HUD, touch, window shapes, full-screen clicks, menu
  notices, music_check, playtest PC and phone, studio_drive 597 steps, eight monkey seeds of 3,000 steps) and the
  phone-layout round: 0 script errors except the two below; old saves from 2.4 (four rich runs mid-battle, one
  monkey save) resume their battles and play to the end.
- Crash on close (new since 2.4, found because shop_check/scroll_check/studio_drive and the real game with
  --quit-after ended in SIGSEGV after finishing; bisected to PR 240): the Codex index build that the home menu
  starts on a WorkerThreadPool task after 4 s was never waited on, and Godot crashed freeing the task's callable at
  exit. codex_screen now collects the finished task (_collect_warm_later) and main._exit_tree waits for one still
  running (finish_warm). Check: `xvfb-run -a godot --path . --audio-driver Dummy --quit-after 900` must exit 0.
  Every WorkerThreadPool.add_task needs a wait_for_task_completion.
- Monkey seed 927 (phone): Battles > Play local broke (db.decks[id] on a deck id that was no longer loaded); a stale
  pick now falls back to Random. Tests tests/suites/release_250_sweep.gd.
- Sizes on main (CI): APK 61 MiB (the painted effects add about 12 MB), phone art pack 92 MiB (about 96.5 MB, close
  to the 100 MB line: next lever in stage_project.py's comment), music pack 42 MiB.

## Unique star openers and twin rewrites (2026-12-08, uniqueness steps 2 and 3, thread "Make star openers and relics unique")
Thomas: every star, relic, item and Mark as unique as possible, never weaker, no new once-a-round limits except on draws.
- Step 2, openers: tools/star_openers.py (run last by star_rewrite.py). Every 1-star head start names what it counts ("Add 2 Spare Parts toward my level-up" instead of "Count 2 toward my level-up"), and 90 1-/3-stars that read like another champion's got an engine through that champion's own keyword, token, subtype or counter (Ragna's stones grow with Giants, Grady relights the next Fuse, Odile's bell tolls again, Vyrrith's drakes shed into Molt...). No 1-/3-star engine now reaches 0.6 likeness with another champion's star (was 28 1-stars and 54 3-stars).
- Step 3, twins: 64 relics, items and adventure powers (tools/twin_rewrites.py, a second uniqueness_pass stage), 13 Marks and 2 signature relics (tools/kits/twins.py), 7 signature card item rules and 2 later stars (star_openers SIG_RULES/FIXES). Each keeps what it did and gains a twist of its own. 0 pairs left at 0.75 outside the 2-stars (was 97).
- Check: tools/uniqueness_check.py THRESHOLD 0.8 -> 0.75, self-pairs of constellations that list one power twice dropped, opener check (`opener_repeats`, 0.6). Baseline: 45 2-star pairs only (every 2-star opens with "Gain 1 mana gem" by design); tests/test_uniqueness.py refuses anything else there.

## Feel pass: AI with the newest champions, top Nightmares (2026-12-08, thread "Polish how the whole game feels")
Thomas approved a feel pass before more content (never nerf the player; raise enemies). Report: docs/balance/feel_pass_2026-12-08.md.
- AI blind spots fixed in src/ai/ai_player.gd: Everywhere buffs count matching cards in hand and deck (_everywhere_reach), Melt on a sleeper counts its wake-up and a sleeper card in hand part of what it wakes into (_wake_gain, _sleeper_bonus), Hellbreak equipment throws read their thrower and second pick, Homing gear is not counted as lost and a throw that kills skips its Stun rider (CMath.dies_to), riders that reach nothing score 0 (_nothing_to_hit). Win rates against a frozen old AI unchanged (55.3 vs 55.1, 54.3 vs 54.3); decisions changed (Lightning Toss plays 10 -> 17).
- New AI tools: tools/ai/play_rates.gd (cards held instead of played), tools/ai/probe_card.gd (one card's score effect by effect on a board you describe), tools/ai/wasted_mana.gd (passes with a playable card).
- Enemy rules version 4 (AdventureRun.ENEMY_TUNING 4): new adventure key `enemy_scaling_from` {"<version>": {...enemy_scaling keys, "prestige": false}} (both validators). Nightmare Crown of Ash and Nightmare Ashen Road raise Nexus and threat from version 4 on: max-star 79% -> 62% and 76% -> 68% (Gauntlet 50%, Hollowfen 62% unchanged). Prestige runs keep the old numbers (own-tier prestige Crown stays about 60-70%).
- Monkey sweep PC + phone, 3,000 steps: 0 errors. Tests tests/suites/feel_pass_ai.gd, feel_pass_enemies.gd.
- Buffs for Sol, Ambrose, Bridget, Rhea, Harrow, Teo, Vaultmaw, Cressida, Celandine (and Gorrow's second level-up), Thomas's yes: tools/champion_buffs_list.py "feel pass" blocks. Levelled forms, sooner level-ups, early items, Echo Rune at 16, two extra followers, and every follower carrying a Hallowed Censer from level 1 (level rewards, so the Hellbreak adventure's enemy lists keep their cards). Nightmare max stars 59 -> 70 of 108, fresh 40 -> 66 of 90. tools/simulate_adventure.gd `level=1` now gives the level-1 rewards (without `level=` it gives none, as before). tests/test_champion_buffs.py also checks lowered reward levels and targets.

## PC music and sounds as a separate download (2026-12-08, Thomas: "add the music and sound file spared download from pc")
- The Windows zip now carries only assets/music/core (one track for every moment) and the everyday sounds. The rest of the music (ElevenLabs region music, CC0 alternates and regional tracks) and the ElevenLabs keyword, region and champion sounds go in realmsworn-<version>-pc-audio.pck beside the zip on the release page (639 files, 89 MB, full quality). The 35 retired CC0 region tracks (23 MB) are in neither.
- Measured on 2.4 content with --export-pack: Realmsworn.pck 158.5 MB -> 45.4 MB, so the zip shrinks by about 113 MB (1.03 GB -> about 0.92 GB). Audio does not compress further in a zip.
- Plan: tools/windows/pc_audio.py (plan/exclude/manifest); tools/windows/build_windows.sh AUDIO=split (default) or inside; tools/android/make_art_pack.gd takes `list=<file>`.
- Game: src/content/music_pack.gd reads the PC manifest ("sounds", "auto_update"), installs a pack beside the .exe at start-up (Store package, offline players); the main menu offers MUSIC & SOUNDS; after an in-game update a newer pack (or the first one, for players coming from a version with all the audio inside) downloads by itself; src/ui/sound.gd plays the made-in-code keyword/region/champion sounds until the pack is in and looks again after it is mounted.
- Release: release.yml uploads and publishes the pack (in SHA256SUMS.txt) and puts it in the Store package; build-windows.yml smoke-tests the real Windows build without the pack (keyword sounds must be missing) and with it beside the exe (everything loads).
- Tests: tests/suites/pc_audio_pack.gd, tests/test_pc_audio.py.


## PC card art as a separate download with small updates (2026-12-08, Thomas: "can this done the same for images", chose "Art download + small art updates")
- The Windows zip now holds only the keyword icons (5 MB). Every other picture (9,867 on 2.4 content, 869 MB as same-size WebP) is in realmsworn-<version>-pc-art.zip beside the zip on the release page (tools/windows/pc_art_pack.py: STORED entries, fixed dates, so the same pictures always make the same zip). The build carries res://pc_art.json and res://pc_art_index.json (each picture's offset, size and SHA-256 in the zip, about 1.2 MB).
- Game: src/content/pc_art.gd (rules and file work) + src/ui/pc_art_download.gd. A fresh install is offered CARD ART on the main menu (whole zip, about 0.87 GB). After an in-game update the game compares its pictures with the new index and fetches only the new or changed ones as HTTP byte ranges of the release's zip (neighbouring pictures in one request), so an art batch costs a few MB instead of the whole set. Players coming from a version with the pictures inside are checked once (hashing about 4 s) and normally download nothing. Pictures are written beside the .exe (user://art_pack when that folder can't be written), each checked against the index first; an old .jpg of the same name is removed. "Install from file" takes the art zip; unzipping it beside the game by hand also works.
- Tested end to end against a local HTTP server with the real 2.4 art zip: unchecked folder with 31 missing/damaged pictures (fetched in 3 requests, 4 s), empty folder (whole zip, 2 min including checks), outdated record (6 MB in 2 requests), and a server that ignores Range (falls back to the whole zip). Godot's HTTPRequest keeps the Range header across GitHub's redirect (206 with the right bytes from a real release asset).
- Release: release.yml publishes the zip (seven files now) and unpacks it into the Store package; Pillow is pinned (pillow==13.0.0) in release.yml and build-windows.yml so pictures stay byte-identical between builds. build-windows.yml checks the real Windows build without the art (keyword icons only) and with the zip unpacked beside it (every picture matches the index, art loads).
- Tests: tests/suites/pc_art_download.gd, tests/test_pc_art_pack.py.
## Twenty design-space champions (2026-12-08, thread "Find new champion design space")
Thomas asked for the most fun mechanics from the design-space check plus every Hearthstone/Yu-Gi-Oh-style concept and
an Annihilator-style keyword, each champion with a full card set. All are original Expansion 1 champions built on the
champions63 framework (tools/champions63/<name>.py; shared helpers x20_extras.py): Aurenne (Regalia, Fealty), Mabyn
(Chronicles, Ripen), Hettle (Coalesce), Kragmaw (Ruin N), Sorrel (Bane), Halja (five Key Shards win), Pascal (Reprise),
Hilde (Crew, Shoulder), Orsolya and Imre (Partners), Merrit (Kindred), Dace (Edgeplay), Raskol (Terrain), Aurick
(Harmonize), Ondine (Amalgam), Wilmot (Prelude, Bide), Ivo (Surge, Spill over), Ilyo (Signature Move), Brea (Snares),
Cyrene (Unweave) and Maelis (Veiled). Each has 3 forms, a champion spell, own cards, 8 support cards, 2 general cards,
six stars, signature relic and item, two Marks, a champion item, level items, Journey story and lines. Engine words in
EFFECT_ENGINE.md "Design-space mechanics". Art: OpenAI, ledger /mnt/project-files/art/openai_run/design20_ledger.jsonl
(Thomas's cap $35).
Art total $19.05. Sims (tools/champion_matchups.gd games=4 vs the 40 base champions): Orsolya 75%, Hilde 69, Wilmot 69,
Ivo 64, Hettle 62, Merrit 62, Aurick 61, Aurenne 56, Pascal 54, Ondine 51, Raskol 50, Dace 50, Maelis 48, Mabyn 47,
Sorrel 46, Kragmaw 45, Cyrene 43, Halja 42, Brea 41, Ilyo 40. The twelve under 40% were buffed only (more stats on
their cards, cheaper level-ups, Kragmaw costs 5, Sorrel has Quick Attack, the Veiled Figure is 3|3).

## 3D board removed (2026-12-08)
- Thomas played the Tilted 3D table in 2.5: "very poor performance" on his phone and close to 1000 MB on his PC; he asked to focus on the 2D board and remove everything 3D ("performance is king").
- Removed: src/ui/board3d.gd, src/ui/board_depth.gd (lit, tilted, tilted_lit and table_3d looks, the tilt pass and input remap), tools/board3d_demo.gd, board3d_play_clip.gd, board_depth_clip.gd, tests/suites/board_depth.gd, PaintedFx.play_3d and its spatial shaders, CardWeight's hand_flight report, the fx layer's battle_fx_layer mark and the board= arguments of the tools.
- Settings: "board_style" is gone from DEFAULTS, CHOICES and the Display tab; SettingsModel.migrate drops it from old saves (tests/suites/flat_board_only.gd), so a save that chose any 3D look opens on the flat board.
- What the profiling found before the removal (cloud processor renderer, phone layout 2400x1080, play clip): flat 117-128 ms a frame, tilted + lit 142-145, 3D table 158-166; with nothing moving 103 / 127 / 155 ms. Both 3D views redrew the whole screen every frame and the tilt pass copied the screen every frame, whatever was moving.

## Pet and Posy out of the way in battle (2026-12-08, thread "Add pets and painted pet animations")
Thomas on his phone (2.5): the pet sat on the enemy deck pile (under Auto pass in the right column), and Posy under the name plate covered your deck pile. He asked for a spot that covers nothing, then "I think right is better for pet".
- src/ui/free_spot.gd: solids(root) lists what the page draws (non-container controls that are not full-screen layers), find() the lowest square in a region that keeps 6 px from all of them (jumps past blockers; about 0.5 ms on a phone battle).
- The pet (BattlePet.pick_spot) takes the lowest, rightmost free square of the bottom-right corner (phone 64/56/48 px, PC 84/72/60), falling back to the old spot only when the corner is full; Posy (Cheerleader.pick_spot) the lowest, leftmost one of the bottom-left, with room for her painted head, avoiding the pet. Both look again when the battle page or the hand changes.
- The map pet stands a little further left of the champion token (clear of the stop).
- Check: `xvfb-run -a godot --path . --audio-driver Dummy -s tools/pet_place_shot.gd -- combat <out.png> 2400x1080 phone gf` (and 1920x1080, map); tests tests/suites/pet_place.gd.


## Sharper PC pictures (2026-12-08, Thomas: "on pc the quality of the images are not good, can we raise them back to higher quality")
- Cause 1, every shrunk card picture (hand, lists, grids, portraits): CardWidget._shrink used Godot's cubic resize, which reads only 4x4 source pixels, so a 704 px picture shrunk to 224 came out grainy and jagged (26 dB against a proper shrink). It now uses Lanczos (56 dB; about 16-20 ms a picture on a worker thread, once, then the saved thumbnail). THUMB_VERSION 2 remakes the saved thumbnails once.
- Cause 2, big screens: the size tier was picked from the card's layout width, so 1440p/4K screens stretched small copies up, and cards between 170 and ~350 layout px drew the 704 px picture shrunk 2-3x with plain bilinear sampling (sparkly). Tiers now follow screen pixels (width x CardWidget.art_scale, set in main.fit_window_shape; phones keep 1) and a fourth tier "large" (528 px) sits between small and full, so no picture is shrunk more than ~1.35x on the GPU.
- Cause 3, the PC download: 2.4-2.6 shipped the git JPEGs (q~85) re-saved as WebP q80, a second lossy pass (~2 dB lower). build_windows.sh now ships the git pictures as they are (PC_ART=copy default; PC_ART=webp keeps the old way). Pictures 931 MB -> 1,338 MB (card art download ~0.93 GB -> ~1.34 GB, once; updates still fetch only changed pictures). PcArt.write_picture removes the old .webp twin of each new .jpg.
- Full-quality originals (896x1152 cards) are still in /mnt/project-files/art/generated/ (all but 25 cards), not in git; the git copies are 704 px. Building the PC set from them (WebP q90 at 704: 39 dB vs 35 dB at the same size) would need them in git or another place CI can read: not done.
- Before/after crops at 1080p and 1440p: /mnt/project-files/pc-art-quality/ (scratch tool: real-game scaling with root content_scale 1280x800 expand, card shine off).

## Battle board like Path of Champions (2026-12-08, thread "Rebuild battle screens like Path of Champions")
Thomas sent PoC screenshots ("this is the design i am after", "everthing need to adbateve from path of champions") for PC and phone; then "focus on 2D Board ... performance is king". Layout, placement and flow only: our own art, frames, icons, fonts and words.
- Framed table: src/ui/battle_table.gd (node "BattleTable", first child of the page) draws both shelves, the slate field with flagstones in a bronze frame with corner pieces, and the gold centre bar across the whole screen (CentreLine draws the rod and ROUND n). It reads the table rows from main.table_parts and redraws when they move. TableSurface no longer draws.
- Name plates: the enemy's plate (SidePlate1: region crest, name, prestige, Passed) opens the top bar (top left), yours (SidePlate0) ends the left column (bottom left); the gear/undo/history buttons sit under the enemy plate (BattleMenuRow). Names come from main.side_name (encounter, run champion, profile), crests from main.side_region. The plate no longer prints "ATTACK"; the attack token shows on the gold name and the dial.
- Nexus: cut gems (HudWidgets.shape "gem": red for the enemy, blue for you) on the left, enemy above you, your deck under them. Cosmetic "Sapphire Gem" replaces the default planet; other Nexus cosmetics keep their shapes.
- The dial (PassRing): bronze rim, coloured disc, notches; mana stays above and below it on the right.
- Opening hand: OPENING HAND title, "n CARDS WILL BE SWAPPED", a SWAP/KEEP button under each card (Swap<i>) and "YOU ATTACK FIRST" / "THE ENEMY ATTACKS FIRST" (MulliganFirst); the dial reads READY or SWAP n.
- XP results: src/ui/xp_results.gd opens before the adventure end page when a run ends with XP (portrait, EXPERIENCE EARNED total and its parts, VICTORY/DEFEAT, champion level, filling XP bar, CONTINUE); run.state xp_seen keeps it from showing twice. Screenshot scenario xp_results.
- Battles stand in the region's painting (backgrounds.json) loaded at half size (main.BATTLE_PAINTING_W); the full-screen starfield shader stops drawing under it once it has faded in.
- Speed (tools/battle_board_perf.gd, xvfb software renderer, 1920x1080): idle frame 90 -> 59 ms (combat), 83 -> 55 ms (adventure battle), phone 96 -> 63 ms; redraw 20 -> 15 ms; video memory 74.0 -> 74.3 MB in an adventure battle. Not measured on a real phone.
- Tools: tools/screenshot.gd takes `pc` / `phone` after WxH (the real window path), tools/board_video.gd records a battle from the opening hand to the XP page as frames. Before/after shots and videos: /mnt/project-files/screenshots/poc-board/.

## Menus and adventure flow like PoC (2026-12-08, thread "Simplify phone menus like Path of Champions")
Thomas (on his phone, 2.5): "tabs in tabs in tabs"; then sent PoC screenshots, "this is the design i am after for both pc and phone". Layout and flow follow those shots; every picture, frame, icon and word is our own. One layout for PC and phone (phone sizes through UITheme.phone_pages).
- Home (menu_screens.show_menu + src/ui/home_parts.gd): left icon rail (Home, Play, Champions, Quests, Collection, Battles, Create, Settings, Exit; quest badge), sub-menu pills along the top (a group's screens when Collection/Create is open, else Home/Tutorial/Credits), one big picture panel (the saved run's adventure or the painted world map) with the featured champion's card fan and a gold PLAY/CONTINUE (HomeTilePlay). The old word list and phone pill row are gone; menu_plan() still lists the groups.
- Champion page: left section list (Overview, Constellation, Champion level, Starting deck, Relics with the signature slot and the carried treasure, Marks, Looks), the champion card with item hexes, prestige tier in the list and an Overview box, PLAY ADVENTURE and SWAP CHAMPION.
- Adventures = painted world maps (art/maps/*.jpg, ArtFolder kind "maps", $0.12; places in assets/maps/world_maps.json read by src/content/world_maps.gd): src/ui/world_map.gd draws pins per place (crest, progress, lock), tabs Regions/Worlds Beyond/Astralab, the champion chip bottom left with Swap, Journey/Game modes tiles, and a side panel per place (adventures, picture, Journey leg, stars, prestige, curses, More options = the old setup page's Options tab, START = AdventureSetup.plan + embark). A new region or set needs a place in world_maps.json (tests/suites/poc_menus.gd checks every adventure has one).
- In-run map: the road fills the page; champion portrait and run numbers (Nexus, gold, deck, powers, rerolls, revives) bottom left, zoom buttons right. Battle stops open the enemy side panel with Fight (setting stop_preview now on by default, migrated once with marker stop_panel_default_on); other stops open a small TRAVEL card.
- Rewards: tap a choice, then SELECT (a second tap also takes it); REROLLS n and a flat Skip; reward units show their item under the card. Guided runs still take on the first tap.
- Battle board work went to the thread "Rework the battle board like Path of Champions".
## Phone speed pass (2026-12-08, thread "Speed up the game on phones")
- Measuring the real phone renderer in the cloud: Android draws with the Mobile renderer (Vulkan). The cloud image has Mesa's lavapipe, a Vulkan driver that draws on the CPU, so `export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` then `xvfb-run -a -s "-screen 0 2400x1080x24" godot --path . --audio-driver Dummy --rendering-method mobile --rendering-driver vulkan -s tools/frame_check.gd -- phone` runs the Mobile renderer at a phone's real 2400x1080 pixels (without the variable Godot falls back to Compatibility). Times are a CPU rasteriser's: they rank screens and nodes, they are not a phone's frame rate.
- tools/frame_check.gd: per screen (scroll_check scenario names; default a phone walk of home, menus, map, shop, reward, mulligan, battle, Codex, settings) the median/p95 frame time, renderer CPU and "GPU" time, draw calls, nodes running _process, canvas items redrawn every frame (it listens to every `draw` signal), visible shaders that read TIME or the screen, and pictures loaded far bigger than shown. `off=<script>,...` hides one kind of node to see what it costs, `shots=<dir>` saves pictures, `csv=` for comparisons.
- Found: the starfield shader (layered noise worked out for every pixel of every frame) was about 70% of the home screen's drawing cost and was also drawn under opaque painted backdrops. Card shine on champion grids costs about 7% (left as it is). No screen-copy shaders or SubViewports are left on idle screens since the 3D board went (PaintedFx's shockwave/dissolve only run during their effect).
- Fixes: src/ui/starfield.gd draws the nebula (SKY_SHADER) into a SubViewport at half the screen's pixels, a few times a second (SKY_STEP 0.15 s; it turns far too slowly to see steps), and only the twinkling stars per pixel each frame (they stay sharp); src/ui/backdrop.gd hides the starfield (`behind`) while an opaque painting covers the screen. Frame rate limit has a new default "Automatic": 60 on phones (90/120 Hz phones drew twice the frames), no limit of its own on PC (SettingsModel.fps_limit). Phones keep fewer decoded pictures (CardWidget.PHONE_ART_CACHE; the old limits could hold ~550 MB). Shop/reward item icons load a copy at their shown size (was 512 px at 72). Map/constellation stops run _process only while open (NodeButton).
- Result (phone walk, Mobile renderer on lavapipe, median frame ms before -> after): home 129 -> 53, champions 108 -> 66, cards 109 -> 78, shop 124 -> 91, map 91 -> 49, adventure setup 96 -> 49, battle 95 -> 71, settings 46 -> 32; median of 15 screens 95 -> 54. Again after the PoC menus and battle board (#267, #268): home 161 -> 88, champions 92 -> 50, map 100 -> 48, battle 78 -> 76 (#268 had already hidden the sky under the battle painting; that now happens on every screen in Backdrop.refresh_cover). Before/after pictures matched (stars as sharp; only the galaxy's turn differs by time).
- Not measured: a real phone's GPU, heat and battery; the Compatibility renderer on a real phone (it may suit a 2D game better than Vulkan on weak phones; a project-setting change worth testing on Thomas's phone, not made here). Tests tests/suites/phone_speed.gd.

## The PoC look through the rest of the game (2026-12-08, same thread; Thomas: "contine the same approch every where else")
- Hubs: Collection (Cards with Library/Deckbuilder, Cosmetics, Pets, Treasures, Codex with its kinds, Weekly Cache), Quests (Quests, Achievements with Account/Champions), Battles (Play local ... Set battles) and Settings (its sections, Tutorial, Credits) have a section list down the left (src/ui/side_nav.gd via MenuScreens.hub_page) instead of tab strips; the open section's parts are indented rows under it. Pages inside a hub size themselves with MenuScreens.page_w() (the screen less the list), never ui._content_w().
- Run pages: the champion chip (round portrait with level, Nexus, gold, deck, powers, rerolls, revives; AdventureScreens.champion_chip) sits at the left of every run page's footer instead of the title-bar number pills; the map keeps its floating one. Reward buttons (SELECT, REROLLS, Skip) moved to that footer.
- Events, healers and traders: the scene fills the page and the story sits in a tall panel down the right (picture on PC, name, words, choices), like the enemy panel (AdventureScreens._scene_side_panel).
- Support champion pick: one column per champion (round portrait, name, synergy, a card row each for the champion card and its support cards with cost gem, copies, item hexes and rarity mark); tap the column, then SELECT. One design for PC and phone (the old two builders are gone).
- Battle rewards say "You also receive +N gold" (AdventureRun.finish_combat keeps everything the win paid on the first offer as gold_won).
- Adventure options page (world map > More options, modes, the testing bench): a side list (Champion, Adventure, Relics, Options, Test on the testing profile) instead of nine tabs; Stars, Mark, Looks, Deck and Plan are only on the champion page now (row "Champion page" opens it, its Back comes back; AdventureSetup.open_champion_page). AdventureSetup._stars_tab/_star_row/set_variant/unlock_star/open_constellation are gone (variants switch on the constellation screen); _looks_tab stays (the champion page draws it). The page tour points at the Champion page row.
- Removed: the old adventure picture list and its By champion / Adventures / Modes tabs (menus.show_adventures now opens the world map, menus._adventure_tabs gone; Game modes has its own page with Back to the map) and the BY CHAMPION grid (AdventureSetup.show_champion_first, screen "journey_champions"). show_adventure_champions stays for modes. tools/adventure_start_check.gd walks world map > More options > sections > champion page Looks > Back > EMBARK.
- Left as it is: the Studio keeps its single row of kind tabs (a PC tool with three columns that need the width; it has no tabs inside tabs).

## Release 2.6 (2026-12-09)
- Version 2.6: main.VERSION, project.godot config/version, notes in docs/releases/2.6.md. Holds PRs 259-271 (PC music/sounds/art downloads, 20 design-space champions, unique star openers, feel pass, 3D board removed, sharper PC pictures, battle board and menus in the new layout, phone speed pass, pet spots).
- Phone art pack: 102 MB on the first CI build; stage_project.py cards 200, powers 160, relics 240, items 224 (estimate about 95 MB).
- First release with seven files: APK, phone-art.pck, phone-music.pck, Windows zip, pc-art.zip, pc-audio.pck, SHA256SUMS.txt.
- Checks: monkey PC and phone, a 2.5 save with a battle left half way resumed and played on (tools/playtest.gd only=oldsave), main menu notices at 1280x800, 1920x1080 and a 2400x1080 phone.

## 2.6 playtest fixes (2026-12-09, thread "Fix 2.6 adventure flow bugs")
- Map stop card: the small TRAVEL card went under a stop that sat in the top half of a phone's 600 px page (a fixed 300 px rule and a guessed 290 px card), so TRAVEL was below the screen and Thomas had to drag the map up. AdventureScreens.popup_spot now puts it above the stop, else below, else beside it, always wholly on the screen, using the card's real size (placed again when the card resizes; the stop's name has its wrap width from the start). tools/stop_popup_check.gd taps every open stop of the first four places of The Ashen Road with the map moved so the stop is at the top, middle and bottom, at two zooms (main failed it, now 0 failures on 1920x1080, 1280x720, 1733x800 touch and the 2400x1080 phone layout).
- Pets and Posy: they looked for a free square again after every move (the key held the page and hand size), so they hopped about all battle, and during the opening hand as cards were marked. Now each takes its spot once per battle when the page is laid out after the opening hand is kept, and keeps it (window size changes excepted); they are hidden during the opening hand; Posy waits for the pet; the hand's whole strip (FreeSpot.reserved) counts as taken because the hand fans wider as it grows. It also stops a walk over the whole page after every move. tools/rider_track.gd (marks swaps, keeps, plays rounds) prints every spot each took: before, 1-6 for the pet and 3-13 for Posy; now 1 each on PC and phone.
- One end page: a finished run showed the new experience page (VICTORY) and then the old summary page (VICTORY again). The experience page (src/ui/xp_results.gd) is now the only one: it lists level rewards, relics found and everything the run paid (XpResults.reward_lines, a scrolling list) and has Main menu, Play again and Start a new adventure. The old summary (AdventureScreens.show_end) stays only for runs that pay no XP (the guided tutorial) and saves that had passed the experience page in 2.6 ("xp_seen"); the run's numbers and best plays are still in Battles > Runs. _xp_results_done is gone.
- Map text: the two secret-stop hint lines ("A secret stop is hidden on this road. To find it: ...") are one sentence (AdventureScreens.secret_hint_line).
- Setting out (Thomas: choosing an adventure took him to the champion's relic page and a second EMBARK): the world map's START already went straight in (tools/world_map_start_check.gd: every place on the three world maps, PC and phone, 26 places). The other ways in did not: picking a champion for a game mode (or a duo partner) and Play again on the end page opened the setup page first. They now set out at once through AdventureSetup.set_out, which opens the setup page only when the run can't start (with the reason). The setup page is still there from the map's More options.
- Tests tests/suites/playtest_26_fixes.gd.

## 2.6 playtest fixes, part 2 (2026-12-09, thread "Fix 2.6 adventure flow bugs")
- One champion in play (rules 5, Combat.ONE_RULES; Thomas: "only one copy champion should be in play at once"): tools/champion_dupes.gd (bot games with every champion's starting deck, checking both boards after every move) found two of one champion on the board in 10 champions' games: revives (Sefa, Ottilie's seances), freed captives (Ezra, Quorra), recruits from the deck (Vyrrith), Tokiko's rewinds, steals, and Oren's masks / Rosalind's stances (separate champion cards that could be played beside each other, then levelled into the same form). Now CardDB.champion_kind joins every form, mask and stance of a champion; Combat.summon refuses a champion whose kind is in play; an extra one that gets on the board another way is recalled (the levelled one stays); every other copy in hand AND deck stands in as the champion spell (players[p].stand_ins), and they turn back into the champion, in the form it last had in play (levelled), once it leaves play. tools/champion_dupes.gd now finds none (12 games per champion). Battles before rules 5 keep the old rule. Tests tests/suites/one_champion_in_play.gd.
- Phone taps (Thomas: picking a card on rewards, shops or powers only showed the big card; a tap off a full card should close it): a finger landing on a card "hovered" it and the hover card stayed over the page (a finger never leaves). Off the battle board a plain tap now only picks (main._show_inspect waits for TouchInput.holding, a long-press), and lifting the finger clears any hover card (TouchInput.tap_up). The full card view closes on a tap anywhere that is not a button or a card, the details beside the card included (they fill most of a phone screen); a drag still scrolls them. tools/reward_tap_check.gd (real taps on the reward, power, relic, item, support and shop pages, then taps off the full card at six spots): 0 failures on the 2400x1080 phone layout (main had the details tap fail). Tests tests/suites/phone_taps_26.gd.


## Release 2.6.1 (2026-12-09)
- Hotfix: main.VERSION and project.godot config/version 2.6.1, notes in docs/releases/2.6.1.md. Holds PRs 273 and 274 (Thomas's 2.6 playtest fixes: map stop card on screen, pets/Posy stay put, one end page, straight into adventures, phone taps on rewards and the full card view, one champion in play = rules 5).
- The updater compares 2.6.1 > 2.6 (Updater.compare_versions); the Store package is 3.6.1.0.

## Power dials, phase 1 (2026-12-09, thread "Rebalance the game with power level settings")
- Thomas: a Balanced way to play (fair fights, proactive play, no early blowouts) beside today's power fantasy, with a separate power level per part of the game, presets plus his own choice, any time. Plan: Claude Doc "Realmsworn power level settings: Balanced to Power Fantasy (plan)" (6 phases); this is phase 1, the dial engine.
- Six dials in content/base/power_dials.json (kind `power_dials`, src/engine/power_dials.gd): Champions, Star powers, Adventure powers and relics, Card items, Cards (7 named steps each, Balanced .. Power Fantasy (step 5) .. Heroic .. Mythic) and Enemies (8 named steps by enemy strength: Feeble, Gentle = today, Steady, Balanced, Titan, Hard, Mythic, Brutal). Presets Balanced, Power Fantasy (default), Heroic, Mythic; moving one dial makes the choice Custom. Old saves migrate to the preset that plays the same (Story + Weaker = Power Fantasy, Heroic, Mythic); other old choices (Normal, another enemy strength) stay "Classic" (the old two settings, no dials).
- Engine: a battle config `power_dials` (the resolved block, frozen per battle in run.state.combat by main.start_run_battle and given to encounters by main.start_game) wins over `power_fantasy`/`enemy_strength`. Effect numbers are scaled per source (Combat.effect_amount/effect_source: card, star, power, relic, item; CardDB.power_kind/item_kind from the constellations), item stats on their own (Combat.base_stat; CardDB._apply_item keeps `item_stats` and tags item abilities/effects with `item`). Battles saved before the dials keep their Power Fantasy level.
- The Power Fantasy preset resolves to exactly Story + Weaker: tests/suites/power_dials.gd plays whole AI battles (stars, relic, items, enemy growth) under both and compares every move.
- Quick switch Balanced <-> Power Fantasy (applies from the next battle): battle gear menu (PowerSwitch), map footer (MapPowerSwitch), adventure options page (SetupPower); every dial in Settings > Gameplay > Power (presets PowerPresets, rows Dial_<id>, Step_<id>).
- Sims: tools/simulate_adventure.gd (and balance_sweep.py) take `dials=balanced` (any preset) and `dial_<name>=<step>` on top.
- Balanced numbers are first guesses (printed cards and champions, stars/powers/relics x0.6, items x0.6 effects and half stats, enemies as printed). Still to come: rule levers (2-star gem timing, star draws, items per card, reward copies; phase 2), the Balanced card sheet and card text with dialled numbers (3), Advanced number panels per difficulty tier (4), the balance loop and tuning to the targets (5: hardest content 50-60% at Balanced), +25% XP/gold for Balanced runs (preset reward_bonus, not paid yet).
## Power dials, phase 2: rule levers (2026-12-09)
- Phase 1 merged as PR 276. First sims (Ashen Road, every champion, level 30, max stars, enemy_ai=easy): Power Fantasy 99% of runs won, average win round 4.3-4.8, about 42% of fights won by round 3; Balanced with phase 1 numbers 87%, round 5.4-6.5, about 22% by round 3, and 85 of its 157 lost battles were deck-outs (so card rewards keep 2 copies on every step).
- Dial steps below Power Fantasy now carry `rules` (CONTENT_SCHEMA.md "Power dials"): star and power mana gems arrive on Round 3 (Combat.hold_gems, players[p].pending_gems, given in _start_round), star level-up head starts halved (Effects add_counter), at most one star-made card a round (Combat.star_cards_left), Ascended relics fire once (Combat._dial_relics), run bonuses from powers halved (AdventureRun.run_rule), legendary powers half as often (power_weight), at most 2 items per card and items on the picked copy only (item_targets, items_on_all_copies), only rare+ reward units with items (roll_unit_item), and the Hard/Brutal enemy steps play at least Normal/Hard AI (main.ai_level; simulate_adventure.gd does the same; not Balanced, see below).
- Sims after the levers (Ashen Road, every champion, level 30, max stars): Balanced 75.8% of runs won (target 75-90%), fights won around round 6, 13% by round 3 (Power Fantasy 99%, 4.5, 42%). With a Normal AI floor on Balanced it fell to 42%, so Balanced leaves the AI setting alone for now; tuning toward round 7-9 is phase 5.
- The run keeps the current settings' dials in run.state["power_dials"] (AdventureRun.set_power_dials, called by main beside set_girlfriend and by the quick switch), so run levers follow a switch from the next reward or shop; battles still freeze their own block. A battle saved part-way before the dials never takes the run's dials (encounter_config).
- Balanced pays 25% more: finish_combat adds reward_bonus x the gold the win paid, and Progression.apply_run raises the run's XP by the average bonus of its wins (stats dial_bonus).
- Tests tests/suites/power_dial_rules.gd.
## Power dials, phase 3: Balanced card sheet and dialled card text (2026-12-09)
- tools/card_sheet.py writes content/base/power_dials/balanced_cards.json (entry base:sheet_balanced_cards, 2,197 player cards): every player card scored above 1.05 x its curve (tools/card_curve.py) comes down toward it. Units lose Power/Health first (at most 30%, Health >= 1), then the rest scales their abilities' effects (>= 0.7); spells, landmarks and equipment get an effect multiplier (>= 0.6). Champions, forms, tokens, treasures and card_curve.ALLOW are left alone. Re-run it after card batches (the JSON is generated; tune TARGET in the script).
- The Cards dial names the sheet (`card_sheet`) and how far to apply it (`sheet_weight`: Fair 1, Honed 0.75, Keen 0.5, Tempered 0.25, Power Fantasy none). Combat.base_stat adds Combat.sheet_stat, Combat.effect_amount multiplies card effects by Combat.sheet_effects (spells carry `sheet_card` in their context, unit abilities use their source unit's card).
- Cards in your hand show the dialled numbers below Power Fantasy: src/ui/dial_text.gd rewrites "Deal/Heal/Drain N" and "+P|+H" as "Deal 2 (3)" (main._with_power_fantasy via Combat.effect_amount_mult). Power Fantasy card text is unchanged.
- Sims (Ashen Road, all champions, level 30, max stars): Balanced with the sheet 71.2% of runs won (75.8% before), fights still end around round 6; the sheet mostly trims, the round length is phase 5's job.

## Power dials, phase 4: advanced numbers and difficulty tiers (2026-12-09)
- Settings > Gameplay > Power: ADVANCED NUMBERS (PowerAdvanced) opens a stepper per number of each dial (rows Num_<dial>_<key>, Reset_<dial>); changing one switches the choice to Custom and stores it in settings `power_overrides` (PowerDials.set_number / reset_numbers; keys and ranges in NUMBER_INFO). Presets ignore them.
- DIFFICULTY TIERS (PowerTiers) shows one panel per tier of base:dial_tiers (1-2 stars, 3-4, 5-6, 7+, Nightmare 1-8, Nightmare 9-10; chips Tier_<id>) with enemy and player Nexus, stats, effects, starting mana gems, keyword boosts and battle gold (rows TierNum_<key>, settings `power_tiers`, PowerDials.TIER_INFO). main.power_dials(tier) picks the adventure's tier (PowerDials.tier_for) when a battle starts and freezes it with the rest; every tier is 1.0 until phase 5 tunes them, so nothing changes until Thomas moves a number.
- Engine: PowerDials.resolve(db, choice, tier_id) applies overrides to the step blocks, then the tier (_apply_tier: nexus/stats/effects multipliers, start_gems, keyword boosts on impact/lifesteal/overwhelm), then folds the per-source multipliers; PowerFantasy.side_from copies `start_gems` (0-3), Combat setup adds them to the side's gems. Tests tests/suites/power_dial_panels.gd.

## The Forgotten One pack (2026-12-09, Thomas)
- New own switchable pack `content/packs/forgotten` ("The Forgotten One", a cosy modern town): eight original champions built on the champions63 framework (tools/champions63/forgotten.py, forgotten_home.py; helpers forgotten_extras.py; set rows forgotten_set_extras.py; looks forgotten_looks_extras.py): Emberlyn Hushwood (Shy, two dachshunds Shadow and Phoenix, Devoted), Tamlin Hearthwell (snaps into Grimlin after two enemy plays), Tad Hearthwell (Gizmos and Designs, fuses with his brother Evander into the Megabuild), Jalena Goldcrest (Insisted, Luxuries, Holiday), Jarek Hearthwell (Rugs under allies), Juleth Hearthwell (Spots on the enemy side), Professor Edric Hearthwell (Notebook, Antidote, Lab Bench move), Drystan Fairweather (Lessons that grow Evelune).
- Kits are full strength like the standard roster; balance only through the power dials (Balanced sheet re-run: tools/card_sheet.py).
- Extras: crest, four region pictures, world-map place, adventure "Family Games Night" (difficulty 6) with five foes, 8 relics, 10 powers, boss/champion lines, ElevenLabs music (map, battle A/B, boss) and 23 sounds, painted effects. Art $8.94 (ledger openai_run/forgotten_ledger.jsonl).
- Engine words: EFFECT_ENGINE.md "The Forgotten One". Tests tests/suites/forgotten_engine.gd.

## Release 2.6.2 (2026-12-09)
- Hotfix: main.VERSION and project.godot config/version 2.6.2, notes in docs/releases/2.6.2.md. Holds PR 279 (The Forgotten One pack, Thomas asked to ship it before the balance changes) and the power dials PRs 276-278 (Power Fantasy stays the default and plays as before).
- The new pack's music lives in assets/music/ai, so the phone-music and pc-audio packs change (they re-download once); the art packs change too (new pictures).

## Relic picking: one tap equips (2026-12-09, Thomas)
- Thomas found relics hard to pick: on PC hovering a tile showed that relic in the panel above, so moving the mouse up to Equip passed over other tiles and changed the relic, and the panel's height changed with each text and moved the tiles.
- The picker (menus._relic_picker, also on the adventure options page) is now a grid of relic cards (picture, name, rarity, full text, "EQUIPPED" / "in slot N"); one tap or click equips the relic and closes the picker, a relic from another slot moves here and the two slots swap. Nothing changes on hover; the order is fixed (rarity, then name). It is a LazyList grid, so the sandbox's hundreds of relics stay light. After a pick far down the list the page scrolls back to the slot.
- Check: tools/relic_pick_check.gd -- <w> <h> [touch] [phone] (real clicks/taps with 60 relics; 0 failures at 1920x1080, 1280x720, 2400x1080 touch and phone). Test tests/suites/champion_clarity.gd test_relic_picker_equips_on_tap.

## Champion item stops favour your champion (2026-12-09)
- Thomas: champion item stops "always seem to be your support champion". Cause: each offer picked a random champion card, and a card holds 3 items; a level-15+ champion with its 5-star signature item and Star of Legends item started every run full, so it was never offered anything. Measured with the new tools/champion_item_odds.gd (all champions of base + packs, every 4th, 4 seeds, 3 offers): before, level 1 gave the main champion 50% of offers with 1 support and 33% with 2; level 30 + all stars gave it 0% (its card could take no item in 100% of runs). After: the first offer always goes on your own champion (100% of runs at both levels), the other offers go on the supports, so it gets 49-50% of offers with 1 support and 33% with 2.
- CardDB.FREE_ITEM_ARCHETYPES (star_signature, bonus_star) no longer take one of the 3 item places (CardDB.counted_items, at most 6 items in all); AdventureRun._roll_item_offers leans the first champion offer to the main champion (_main_target). The power dial items_per_card counts the same places. Tests tests/suites/champion_item_offers.gd.

## Region music check (2026-12-09, Thomas: "see if the music is playing in correct places in each region")
- New audit tools/region_music_audit.gd (base + every bundled pack): which track plays on every adventure's map, battles, bosses, shop and healer, in Play local battles against every champion, at every stop of generated maps, and with only the core tracks (no phone/PC music download). It found 19 problems; now 0.
- Fixed: (1) the old CC0 region tracks still took turns with the ElevenLabs music on the Frostmere, Hollowfen (two), Saltspire, Iron Dominion and Gilded Necropolis maps and in Iron Dominion battles, and the Nightmare Ashen Road (Crimson Reach) played the CC0 "War" map track: their mood tags (Frost, Haunted, Coast, Depths, Desert, War) kept tools/audio/import_elevenlabs.py from retiring them (MOOD_TAGS now ignored; a place's aliases count too). (2) Ashfall Keep (Crown of Ash, its Nightmare) and The Rift had no boss music and only CC0 tracks: they borrow the Iron Dominion and Hollowfen music, like their paintings (ALIASES). (3) The Ashen Road had no region: adventure music region Iron Dominion (its painting's). (4) Battles outside adventures (Play local, tournaments, sandbox) read the region from champion cards, which mostly carry none, so base, Worlds Beyond and Astralab champions played the general battle music and painting: main._battle_region uses MusicLibrary.card_region (the champion entry's region, any form). (5) Generated maps ("Uncharted": Quick Road, Endless, Daily, Boss Rush...) only played the general pools in battle: each battle stop now keeps the land of the adventure it came from (node "music_region", MapGenerator) and plays its battle/boss music.
- Retired tracks drop out of the phone music and PC audio packs (they re-download once, a little smaller). Without the download every moment still has a core track (checked).
- Tests tests/suites/region_music_places.gd.


## Null, the Unmaker rework: Void Shards that unmake (2026-12-09, Thomas)
- Thomas: Null's "Void Shards" (counter `void`) did nothing and worked against his plan; he asked that every 3 Void Shards give all enemies -1 Power. Null's level-1 power The Unmaking (`astra_rev:power_the_unmaking`) now does that as an Everywhere debuff (enemy board, hand, deck and later summons), so more enemies fall under Unmake's Power limits.
- Every Void payoff counts in steps of 3 now (forms, Voidspawn, Null Knight, Silence Acolyte, 5-star, Mark). Null and Hollow Star Unmake one step bigger (3 and 4 or less Power), Erasure 3 or less. New 3-star Into the Hollow (Round End: Unmake the weakest enemy follower with 1 or less Power); new 6-star The Last Silence (the Unmaking also gives enemies Everywhere -0|-1); Shard of Nothing gives your champions Everywhere +1|+1 per 3 Void Shards. The Void Shard card item also adds a Void Shard. On screen the counter reads "Void Shards" (CardView.COUNTER_TEXT).
- Engine: trigger `counter_added`, value `counter_steps`, Everywhere on `all_enemies` (EFFECT_ENGINE.md "Counter steps"). AI: an add_counter scores higher when its side has a counter_added listener. Tests tests/suites/null_unmaking.gd. Kit source tools/champions63/astra_rev.py (+ star_unique_new63.py, uniqueness_pass.py); run tools/champions63/run_chain.sh after changes.
- Sims (balance_sweep, power=story enemy=weaker; before -> after): Ashen Road level 1, 40 runs: Null 27/40 -> 31/40 (Unburdened 28, Orvanne 30). Nightmare Ashen Road level 30 all stars, 20 runs: Null 6/20 -> 17/20 (Unburdened 10, Orvanne 11-12; roster about 67%).

## Lower memory use, and PC art back inside the zip (2026-12-09, Thomas)
- Thomas: "is there a way to lowers the amout of ram useage it too high for my likeing" and "i want the art to be allready in the game instand of be spared it should not be a 1 gig to download images" (he chose "Sharp").
- Measure: `tools/memory_walk.gd` walks start-up, the champion list and Cards library (scrolled to the end), Codex, quests, a bot battle and the adventure map, and prints the process RSS, Godot's static memory, texture/video memory, objects, nodes and the picture caches per step, then a census (card art cache, painted effects, font letter sheets, sounds, one content database). Run it under xvfb with `VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json` so textures count in the process like integrated graphics or a phone (the tool's header).
- Found (PC 1920x1080, end of the walk): static 322 MB (content database 106, the display font's letter sheets 80: one sheet per weight x letter spacing x size, 411 of them), textures 270 MB (card picture cache 112 + keyword icons 14, painted effect paintings 66 and never let go), RSS 1.38 GB with the CPU Vulkan driver.
- Fixed: CardWidget's picture cache keeps a memory budget on top of its counts (PC_ART_CACHE_MB 64, phones 32; least recently used first, pictures on screen hold their own reference); PaintedFx's painting cache likewise (PC_CACHE_MB 48, phones 24); UITheme.trim_font_cache() on every new screen (main._clear_screen) lets the letter sheets go once past 120 sizes (the new screen's letters are drawn again on its first frame). After: static 269 MB, textures 166 MB, font sheets 8 MB, RSS 1.27 GB; looks unchanged. A signed-distance (MSDF) display font would keep one sheet per weight but drew small text heavier and lost word spaces, so it was not used.
- PC download: tools/windows/build_windows.sh defaults to ART=inside and AUDIO=inside again: every picture beside the .exe as WebP q80 (tools/windows/pc_art.py) at PC_ART_WIDTHS cards 528, powers/relics/items 384 (the big screen pictures keep their size), every track and sound in the .pck except the retired CC0 tracks (pc_audio.py `retired`). Estimated zip ~0.75 GB, one file. Releases publish the zip, APK, phone packs and SHA256SUMS (no pc-art.zip / pc-audio.pck). ART=split / AUDIO=split still build the old downloads.
- Old downloads: at start-up PcArt.drop_download() removes an art download an older version put in user://art_pack (~1.35 GB) or a downloaded .jpg beside the .exe whose name the build now ships as .webp; MusicPack.mount_installed() removes an old music pack instead of mounting it over the build's own files (PhonePack.forget). Phones are unchanged: the APK (65.7 MB) plus the art pack (97.9 MB) is far over 100 MB, so phone art stays a download.
- Tests tests/suites/memory_caps.gd; the Windows smoke test now checks the pictures and the keyword/region sounds are inside ("SMOKE inside sounds").

## Spots and Rugs shown on the board (2026-12-10, Thomas)
Thomas: Juleth's and Jarek's marked board positions showed nothing on the table, only a keyword icon once a unit had stepped on one. src/ui/spot_marks.gd (code-drawn, no art):
- A mark waiting on an empty position is a glowing floor tile in that side's back row where the next unit lands (after the units, in position order, "NEXT" on the first; unmarked positions between marks are faint outlines). Violet with a puddle = a harmful Spot (Juleth), amber with a little rug = a Rug (Jarek). The mark's keyword icon and name sit on it; it pulses gently with full effects.
- A unit standing on a mark (Spot/Rug keyword, or a kept mark under it) stands on the same tinted glow round its card.
- Hover (PC) or tap/long-press (phone) on a mark shows its keyword box and where it is, who laid it and which unit it will catch, and draws a dashed thread to the champion that lays that kind of mark (Juleth for enemy Spots, Jarek for your Rugs; the Nexus when neither is on the board). Hovering Juleth or Jarek threads all of their marks.
- Thomas then asked for effects that fit each mark: src/ui/spot_effects.gd draws a small animated scene per keyword inside the tile (Wet Floor a rippling puddle with a warning sign, Bleach rising bubbles, Polish a gleam over floorboards, Dust Sheet a draped sheet with drifting dust, Tidy Away a swirl and broom, Underlay a quilted pad, Thick Pile swaying tufts, Doormat a coir WELCOME mat, Hearth Rug an ornate rug with embers). The rim keeps the violet/amber meaning. Still with lower effects or reduced motion.
- Thomas chose painted AI art too: each look has a painted floor picture (assets/vfx/elements/spotp_*.webp, 256 px, 9 pictures $0.40 at medium quality, prompts tools/art/vfx_art.py SPOT_PAINTINGS, ledger openai_run/vfx_ledger.jsonl) drawn under the code animation, which keeps only its moving parts, sign and text on top. Without the picture the code drawing is used as before.
- Thomas then asked for them to feel more natural on the board: the marks no longer look like cards. No frame, caption or name on the table; the painting lies straight on the floor (its black keyed out and its edges faded round by src/ui/spot_floor.gdshader, turned a few degrees), over a soft contact shadow and a faint violet/amber glow. A unit standing on a mark stands on the same painting, which peeks out round its card. Names and NEXT live in the hover/tap box.
- The bright pictures then looked stuck on, so Thomas chose "blend in": a waiting mark is a shallow carved card slot in the table (darker inside, shadowed top/left edge, faint lit lip, thin violet/amber rim) with the painting inside it, greyed and darkened a little by the shader so it reads as part of the board.
- Tests tests/suites/spot_marks.gd; screenshots tools/spot_marks_shot.gd (PC 1920x1080 and phone 2400x1080; `all` shows every mark, `video=<dir>` saves frames).

## System requirements (2026-12-10, Thomas: "what are the specs to run this game")
- SYSTEM_REQUIREMENTS.md (linked from README): minimum and recommended specs for Windows and Android, what was measured and what is estimated, and a block for release notes.
- Measured on main 4de0dca2: peak RSS 1.40 GB PC (7 battles in a row, levels off after 4), 1.41 GB phone layout (4 battles), 0.52 GB headless; software-renderer frame times (PC Forward+ median 37.9 ms, phone Mobile 42.4 ms, Compatibility 64 ms); start-up about 2 s and 11-14 ms per battle move on one server core. The OpenGL (Compatibility) fallback draws menu, battle, shop, map and cards correctly.
- tools/memory_walk.gd: `battles=N` plays N more whole battles; `phone` works again (the profile is set once main is ready) and uses the phone cache budgets (TouchInput.force_phone).

## Card-game champions re-check (2026-12-10, Thomas)
- Thomas asked to check the 20 champions built on 8 Dec from broad Magic/Hearthstone/Yu-Gi-Oh-style mechanics. Sims (docs/balance/design_space_recheck_2026-12-10.md): fine in fresh adventures (68%, same as the 40 base champions), weak at Nightmare with all stars (59% vs 74%). Causes: Pascal's free One More Time copies drew his whole deck, Spillover emptied Ivo's deck, slow starters died by round 2-4 (Mabyn, Kragmaw, Ilyo, Ondine), control champions with no finisher ran out of cards (Raskol, Brea, Cyrene).
- Battle rules 6 (Combat.SPILL_RULES; older saved battles keep their rules): Reprise passes over Reprise spells, Spillover plays a copy and leaves the deck card, Amalgam works with one fallen follower. Thomas chose "weak ones plus level-ups and hints".
- Buffs only, in the kit files (tools/champions63/<name>.py; run tools/champions63/run_chain.sh): stats on the 9 weak champions' forms and own starting-deck units, Nexus damage on Raskol/Brea/Cyrene levelled forms, Kragmaw costs 4 and kills the weakest enemy follower when summoned, Ilyo's first move deals 2, Pascal reprises 1 cheaper and his Storm spells hit harder; deck swaps (Mabyn Bookbinder, Kragmaw Cave-In, Ilyo Practice Dummy, Raskol Ice Cartographer); +2 own units at level 18 for Brea, Raskol, Ivo, Pascal (tools/champion_buffs_list.py). Easier level-ups: Halja 2 and 3 different Shards, Ondine 1 and 3 Amalgams, Dace 5 and 10 edge plays, Kragmaw 3 and 6 Ruined, Ilyo 4 moves.
- Hints in the battle bar (main.gd): SURGE chip (on/off; off sends "surge": false), SnareChip (both sides' counts, yours named), EDGE marks on the two edge cards of your hand while an Edgeplay card is in hand or on the board.
- Results: Nightmare all stars 141 -> 161 of 240 wins, fresh Ashen Road 135 -> 152 of 200. Tests tests/suites/design_space_fixes.gd.
## Power dials, phases 5 and 6: the balance loop, Balanced tuning and polish (2026-12-10)
- tools/balance_loop.py plays every scenario in tools/balance_targets.json (Ashen Road, Crown of Ash, Nightmare Ashen Road, Nightmare Crown, and a player who does nothing) over the roster with tools/balance_sweep.py and marks win rate, average winning round, wins by Round 3 and deck-out losses against their ranges (report docs/balance/power_dials_loop_2026-12-10.md; `--check` in tests). It also lists who wins by Round 3. Sims are deterministic, so a number moves only when content or the roster changes.
- New Balanced rule levers (CONTENT_SCHEMA.md "Power dials"): star powers and adventure powers/relics sleep until Round 3 (wake_round_star/wake_round_power; their Game Start abilities go off then), alternative wins land from Round 4 (alt_win_round on the Champions dial: op win_game waits in players[p].pending_win; Seasoned: Round 3), and the first time your deck runs dry 10 starting-deck cards come back once (deck_refill on the Cards dial: Balanced fights last longer than a 20-card deck was built for, and draw-heavy champions such as the Unburdened and Kethra were losing Nightmare battles at full health).
- Dial steps carry per-tier numbers (`"tiers"`, merged with the DIFFICULTY TIERS panel by PowerDials.merge_tier). Balanced: player Nexus x1.3 (x1.1 more on 3-4 stars, x1.2 on 7 stars, x1.6 on Nightmare 7-8, x1.7 on Nightmare 9-10); enemy Nexus x1.25 on 1-2 star adventures; enemies x0.9 stats/effects on 7 stars, x0.85 Nexus and x0.65 stats/effects on Nightmare 7-8, x0.8 Nexus and x0.65 on Nightmare 9-10.
- Results (every champion at level 30 with max stars, AI on Easy; docs/balance/power_dials_loop_2026-12-10.md): normal Ashen Road 88% of runs won, fights won on round 7.6, 3.7% by Round 3 (still above 3%: Ottoline, Vosk), 1.5% deck-outs; Crown of Ash 87%; Nightmare Ashen Road 55%; Nightmare Crown 57% (aim 50-60), round 7.4; a player who does nothing wins 6%. Before: 73% / round 6.9 / 5.7% / 7%, hardest 49%. Power Fantasy is untouched (tests/suites/power_dials.gd still compares whole battles).
- Phase 6: every battle's recap keeps the power setting it was frozen with (RunRecap.battle_summary `power`, power_names); Battles > Runs rows say "Balanced power" and the run's end page has a POWER line. The Adventure page tour has a Power step (Options, SetupPower) and the Options section lists every dial's step (SetupPowerDials). Settings > Gameplay > Power passes the phone scroll check (scroll_check power_settings).
- Tools: simulate_adventure.gd takes `player_ai=passive`, `tier_<key>=` and prints early winners; `-v lostlog` prints a lost battle's whole log. Tests tests/suites/power_dial_tuning.gd, power_dial_polish.gd.
## The Forgotten One buff pass (2026-12-10, Thomas: check their power level and improve them)
Buffs only (Thomas: the kits must be as strong as the standard champions or stronger; balance comes from the power dials).
Sims: `tools/balance_sweep.py` with `forms only=<the eight>`, Nightmare Ashen Road level 30 all stars, and fresh Ashen Road level 1.
- Before: Nightmare 28/64 (44%; base roster about 74%), fresh 46/64 (72%). Battles were slow (round 5.4) and lost 4.5-6.5 Nexus each, so runs died of wear.
- After: Nightmare 80/96 (83%; battles round 4.6-4.8, Nexus lost 2.8-4.0, deck-outs 40 -> 16), fresh 85/96 (88.5%).
- Per champion at Nightmare (before -> after): Drystan 1/8 -> 11/12, Jarek 1/8 -> 12/12, Professor 2/8 -> 10/12, Jalena 3/8 -> 9/12, Juleth 4/8 -> 10/12, Emberlyn 5/8 -> 9/12, Tamlin 5/8 -> 8/12 (then 12/16 after his own pass below), Tad 7/8 -> 12/12.
- Changes (tools/champions63/forgotten.py, forgotten_home.py): Emberlyn levels at 4/12 Devoted (6/16); Tamlin at 2/5 Snaps (3/7), every form +1|+1, and calming down also heals your Nexus 2 and draws only while the deck has 8+ cards (he decked himself out); Tad level 2 summons Evander when he isn't there and they always form the Megabuild (Evander had to be on the board already: second level-up in 1% of battles), also the moment Tad levels into level 2; Jalena costs 3, bigger forms, level 2 at 4, Insisted enemies that die hit the enemy Nexus for 2, final form Overwhelm; Jarek bigger, Titanic and Overwhelm from level 2 (Frostmere foes froze him), his own Barriers count as Shields (level 3/6), Doormat Rugs also heal your Nexus 1, stronger stars; Juleth bigger forms, final form Overwhelm; Professor costs 3, levels at 3 Notebook, brings a Lab Assistant, Round Start fumes (1/1/2 to all enemies), lab bench moves also cleanse your allies, Overwhelm from level 2, stronger stars; Drystan's final form makes a random Lesson instead of drawing (0-cost Lessons drew him out by round 5), Evelune's final form Overwhelm.
- tools/simulate_adventure.gd `forms`: a level-up out of a form that is itself a levelled form now counts as a second level-up (Tad's Megabuild has no `_3` name and was never counted).
- Balanced card sheet: tools/card_sheet.py re-run, no change (champion forms and tokens belong to the Champions dial).
- Tests: tests/suites/forgotten_buffs.gd.

## Weaker phones: memory and a light renderer (2026-12-10, Thomas)
- Phone memory measured for the first time: tools/memory_walk.gd's `phone` mode read a setting that no longer existed and used PC cache sizes; it now sets up a real phone (phone caches, phone canvas at 2400x1080) and runs on the Mobile (Vulkan) renderer through lavapipe in about 3 minutes, and lists the biggest pictures on screen at the end.
- Found and fixed: Godot's renderer upload buffer (staging buffer, default 128 MB) held about 115 MB on a phone screen. Capped at 32 MB in project.godot: phone walk peak RSS 1.29 GB -> 1.05 GB (end of walk 1.27 -> 1.04), 15-screen median frame 50.8 -> 48.1 ms (noise level, not slower).
- Saved thumbnails (user://art_thumbs) had no disk limit and gained a fresh set with every phone update; the game now trims them at start on a worker thread (phone 200 MB, PC 400 MB, oldest first, down to 80%).
- Compatibility (OpenGL) renderer compared with Mobile (Vulkan) on the phone layout: same look on all 15 walk screens (differences only from saved state), painted level-ups, burning deaths, bent-air rings, keyword sigils and living cards match frame by frame; memory peak 0.93 GB vs 1.29 GB (1.05 after the buffer cap); frame cost equal on the cloud's CPU rasteriser (50.0 vs 50.8 ms median), which cannot tell how a real phone GPU does.
- New Settings > Display "Graphics engine": Standard (Vulkan) or Light (OpenGL), applied on the next start (user://graphics.cfg, src/ui/graphics_engine.gd). Default unchanged until Thomas tries Light on his phone. Tests tests/suites/phone_memory.gd.
- After PR 289 merged: the same phone walk with `battles=4` (5 battles in a row) peaks at 1.20 GB on Mobile with the 32 MB buffer (1.41 GB on main before it) and 0.90 GB on Light. SYSTEM_REQUIREMENTS.md updated (Android memory, Graphics engine, thumbnail caps, release notes block).
## Nightmare opening battles no longer run decks out (2026-12-10, Thomas)
- The first battle of the Nightmare Ashen Road walled slow decks: max-star champions lost 157 of their 188 deck-out losses there (the bare 20-card starting deck against an enemy Nexus of 42-47, grown by every star and level power held; worst against the slow Hollow Archive mill and Glacier Court Frostbite/Stun foes).
- Enemy rules version 5 (AdventureRun.ENEMY_TUNING 5): in a Nightmare the enemy Nexus growth comes in over your first wins (AdventureRun.NIGHTMARE_RAMP: 50% before the first win, +50 per win up to the normal 150%); stats, effects, gems and powers unchanged; saved battles and prestige runs keep their numbers; adventures can set `ramp_start` / `ramp_per_win`. A Nightmare's opening battles never roll a control/defensive foe (Foes.SLOW_PERSONALITIES, Foes.opening_stops).
- Sims (all 272 champions, level 30, all stars, Story, weaker enemies): Nightmare Ashen Road 70.4% -> about 75% of runs won, deck-out losses 188 -> 60, at the first battle 157 -> 27. Report docs/balance/nightmare_opening_2026-12-10.md. balance_sweep.py now prints deck-out losses per stop.
- The Nightmare Crown of Ash had the same wall at its two opening battles; its content takes no growth before the first win (enemy_scaling_from "5": ramp_start 0, ramp_per_win 100): 12-seed sample 60.0% -> 64.5% won, deck-outs 147 -> 86 (127 -> 58 at the opening battles).
- Tests tests/suites/nightmare_opening.gd.

## Release 2.6.3 (2026-12-10)
- main.VERSION and project.godot config/version 2.6.3, notes in docs/releases/2.6.3.md (with the SYSTEM_REQUIREMENTS.md "For release notes" block). Holds PRs 281-292: one-tap relic picking, champion item offers, region music, Null rework, memory cut with PC art/music/sounds back inside the Windows zip (no pc-art.zip or pc-audio.pck on the release any more: five files), Spot and Rug board marks, card-game champion fixes (rules 6), Forgotten One buffs, system requirements, power dials phases 5-6 (Balanced tuned), phone memory and the Light graphics engine, Nightmare opening fix (enemy rules 5).
## Oaths (2026-12-10, idea 2 of the patch-notes research)
- After an elite or a boss that is not the last stop, a run is offered two Oaths (always skippable): harmful powers that turn into their Vow, a paired power stronger than a normal legendary, after 3 more battle wins. Lose a battle first and the Oath is broken: the harm stays for the rest of the run. One Oath at a time; an Oath sworn once (kept or broken) is not offered again that run; guided runs and adventures with `"oaths": false` get none.
- Eight pairs from tools/oaths_batch1.py (content/base/powers/oaths.json, `--check`): Embers / Ember Vow, Empty Purse / Golden Vow, Scars / Unbroken Vow, the Hunted / Huntmaster's Vow, Closed Doors / Open Doors Vow, Blood / Blood Vow, Dull Blades / Iron Vow, the Long Night / Dawn Vow. Harms that hurt your Nexus skip when it is low, so an Oath never ends a battle by itself. Oath fields `oath` {becomes, wins} and `vow_of` (both validators check them).
- Engine: src/adventure/oaths.gd (state["oaths"] {id: {wins, state sworn/kept/broken}}; AdventureRun calls on_win/on_loss in finish_combat, swear in _add_power, reward pool "oaths"). Reward cards show the Vow's text and "Oath, 1 of 3 wins". tools/simulate_adventure.gd skips Oath offers unless given `oaths`, so balance baselines stay put.
- Art: 16 icons (low quality, $0.41; Thomas OK'd up to ~$3): purple Oaths, golden Vows. Tests tests/suites/oaths.gd.


## Guest stars (2026-12-10, from the patch-notes research; Thomas chose to build all eight ideas)
- Another champion's star power can join a run: src/adventure/guest_stars.gd picks the "portable" star powers (about 800 of 1,634: no self words such as "I", "my" or "level-up", no owner's name, generic triggers only, no conditions, cards or ops tied to one champion, counters the star both writes and reads), and offers only those whose keyword/subtype hooks have at least 2 cards in the run's deck.
- Where they come from: 15% of normal power offers put one in the last slot (hash roll of seed and stop, so older seeds keep their rolls), and half of all runs turn one event stop of their own map copy into The Wandering Star (content/base/stops/guest_stars.json: 90 gold for a choice of three, or 5 Nexus health for a choice of two, or rest). A run holds at most 2 guest stars; guided runs and adventures with `"guest_stars": false` meet none. Reward pool name "guest_stars"; event option requirement `guest_stars` (validators know both).
- Guest stars count as star powers for the power dials (db.power_kind) and show "Guest star from <champion>" on their reward card. Tests tests/suites/guest_stars.gd.
## Champion Ladder (2026-12-10, patch-notes research idea 3)
- New mode kind `ladder` (content/base/modes/ladder.json, base:mode_ladder "Champion Ladder", seed month, opens after one adventure won): forty rungs a month, each a small generated map with a starting power and one boss (MapGenerator `ladder` opt, _ladder_layout), seeded by month + rung so a rung is the same all month.
- src/adventure/ladder.gd holds the rules: each champion climbs `uses` (3) times a month, win or lose (Modes.start_attempt counts it, Modes.champion_offers hides champions with none left); a win climbs one rung (Modes.finish, only for a run built on the current month and rung), a loss is counted. `rung_rewards` pay every rung and `milestones` (rungs 10/20/30/40) add more, both through the map's own `rewards`. `ramp`: +2 enemy Nexus every 5 rungs, one star harder every 8, Hard AI from rung 31. The best month is kept (record `ladder_best`).
- Screens: the modes list shows "Rung N of 40 - losses - next reward at rung M" and the best month; the champion choice shows only champions with climbs left and "LEVEL n - N LEFT".
- validate_content.py checks ladder fields (validate_ladder). Tests tests/suites/champion_ladder.gd.
## Rule seasons (2026-12-10, patch-notes research idea 4)
- Every two weeks by the local clock a new season rule joins every normal adventure started then: a power for you, a power for every enemy, sometimes a run rule (gold/prices). Eight seasons in assets/seasons/seasons.json (anchor Monday 30 Nov 2026, 14 days each, then round again), all built from existing powers (no new art).
- src/adventure/seasons.gd picks the season; main.start_adventure puts it on the run (state["season"]); a run keeps the season it started in. AdventureRun.season_powers() fires like a pet perk (battles, after-win, run rules) and is never a held power, so the enemy "per_power" scaling is not raised. Enemy season powers join encounter_config and the stop preview.
- Settings > Gameplay "Rule seasons" (rule_seasons, on by default) turns them off; never on the sandbox profile, guided runs or game modes. Only the real game gets seasons (main.seasons_live, null = owns_window()), so tests and tools stay the same whatever the date.
- The Adventures world map shows a SeasonTile (name, days left, text and next season on hover; tap opens Settings > Gameplay).
- Tests tests/suites/rule_seasons.gd, tests/test_seasons.py.
## Big-card items and the item cost-band check (2026-12-10, patch-notes research idea 5)
- Card items may name a cost band: `min_cost` / `max_cost` on the card's printed cost (CardDB._item_fit, schema, both validators). Item offers already only show items some deck card can take, so a band item turns up once the deck holds such a card.
- tools/items_big_cards.py writes 12 big-card items (content/base/items/big_cards.json, archetype big_cards, min_cost 6; Lightened Load needs 7+): Quaking Tread, Giant's Tithe, Thunder Crown, Warhost Bell, Mountain Root, Lightened Load, Avalanche Spur, Elder Bulwark, Hearth of Titans (champions), and the spell items Deep Well Sigil, Landslide Rune, Sage's Margin. Icons: tools/art/big_item_looks.json (OpenAI low, $0.30).
- tools/item_cost_bands.py reports, per cost band, the player cards and the offerable items that fit units and spells (`--check` in tests/test_item_cost_bands.py). Finding: spells have few general items (16 per band; most spell items need a target or damage). Report at the time:
```
band   kind    cards  items  made for it
0-2    unit     1049    439            0
0-2    spell    1001     16            0
3-4    unit      879    439            0
3-4    spell     567     16            0
5-5    unit      173    439            0
5-5    spell      78     16            0
6+     unit      125    447            8
6+     spell      39     20            4
```
- The report also lists plain stat items with no cost band (13 of 614 offerable items, all +2|+2 or smaller), so no stat item needed a band.
- Tests tests/suites/big_card_items.gd.
## Rarity check of adventure powers (2026-12-10, patch-notes research idea 6)
- Riot's balance patches move a power's rarity before they touch its numbers. tools/power_sim.gd takes `dials=<preset>` now, and tools/rarity_check.py reads its csv rows (one per shard), ranks every general universal power inside its rarity by its win-rate change and moves clear outliers one rarity (at least the next rarity's median and 6 points over its own). Legendaries never move; powers that ask for a deck or lean on a synergy only move up (the sim plays them on champions they don't fit).
- The moves are a power dials rarity sheet, content/base/power_dials/balanced_rarity.json (base:sheet_balanced_rarity), named by the new rule `rarity_sheet` on the Balanced step of the Adventure powers dial. AdventureRun.power_rarity reads it for offer weights, "rare or better" offers, comeback offers and shop prices. Power Fantasy offers are unchanged.
- First run (Balanced, 237 powers x 48 games): 29 moved up (10 common -> rare, 19 rare -> epic), none down; report docs/balance/rarity_check_2026-12-10.md. Re-run after power batches: three power_sim shards with `universal dials=balanced csv=...`, then rarity_check.py.
- Tests tests/suites/rarity_sheet.gd, tests/test_rarity_check.py.
## Reward slots per adventure (2026-12-10, patch-notes research idea 7)
- Each adventure pays its first ten different winning champions a slot reward (economy "reward_slots" {count, rewards}; 3 wild fragments + 15 gemstones in every economy), on top of the first-win reward. Progression._reward_slot pays it (result["reward_slot"] = {slot, count, rewards}); the end page shows a REWARD SLOT line.
- The world map shows the slots: each pin reads "claimed/all" for its adventures (tooltip says what the slots are), adventure rows add "n/10", and an adventure's details say "REWARDS n OF 10 CLAIMED" and "Won with:" the champions that have won it (Progression.reward_slots, adventure_winners).
- Tests tests/suites/reward_slots.gd.
## Riot curve check (2026-12-10, patch-notes research idea 8)
- `tools/riot_curve_check.py` compares our player units per mana cost with the original game's collectible followers from Riot's public Data Dragon card files (`--fetch` downloads them to ~/.cache/realmsworn/datadragon, outside the repo; dd.b.pvp.net is allowed in the cloud environment). Only per-cost aggregates are written: no Riot card, name, text or stat line is stored.
- Report docs/balance/riot_curve_check_2026-12-10.md: Riot's textless followers score a median 0.91 of our card_curve line (our curve is close to the original baseline); our player units sit about +31% over it (intended, Power Fantasy untouched); cost 6+ is 6% of our units against 19% of the original's, which backs the big-card items of PR 299. Tests tests/test_riot_curve_check.py (synthetic fixtures).

## Shorter card text (2026-12-10, Thomas: "champion text is getting way too large on cards")
- Measured how much text the card frame holds (tools/card_text_fit.gd): champions start covering their art at about
  120 characters. New limits in tools/card_wording.py: cards 90, champions 115, relics/items/powers 100; details and
  before/after numbers in docs/card_text_length.md (champions over 120: 269 -> 58, the longest 280 -> 180).
- Short forms reword ~1,300 texts automatically ("Attack:", "Block:", "Strike:", "Nexus Strike:", "I get", "per",
  "Create a X"); ~630 more were shortened by hand (tools/card_wording_rewrites.json), keeping every part of a kit and
  what each level-up counts. Hover terms for the new headers, Chime, Talisman and Notebook (card_text.gd TERMS).
- Only `text` fields changed. Spells whose keyword is what they do keep it (R6): Unweave, Strike from the Record and
  Autumn Harvest had lost theirs in the 2026-12-06 pass.
- Tools that write entries put the same words in (card_wording.reword); everywhere_pass keeps its own length guard so
  no effect changes; champion_buffs accepts the rewritten texts. Pictures: /mnt/project-files/screenshots/card-text/.
## Big units batch 1 (2026-12-10, Riot curve check follow-up)
- The Riot curve check found cards costing 6+ were about 6% of our player units against 19% of the original game's followers. Thomas chose to lift each region to about 12% first, plus The Hollow Carnival (it had none) and two for The Drake Clans.
- `tools/big_units_batch1.py` writes 107 reward-pool units costing 6-8 (`content/<pack>/cards/big_units1.json` in base, beyond, hellbreak, forgotten, astra_elight and astra_torment). 21 of them are plain big bodies (keywords only). The rest have one simple effect. Every card scores 1.0-1.46 on card_curve.
- After the script, everywhere_pass.py and uncap_pass.py ran on the new files. The JSON is the source of truth: re-running the script undoes those passes, so run both again afterwards.
- Pictures: 107 low-quality OpenAI cards ($2.04, ledger openai_run/big_units_ledger.jsonl). The Balanced card sheet was refreshed (tools/card_sheet.py). Big units are now 10.3% of player units, and region-less pack cards dilute the share.

## Big units batch 2 (2026-12-10, Thomas: "Add more big units")
- `tools/big_units_batch2.py` writes 127 more reward-pool units costing 6-8 (`content/<pack>/cards/big_units2.json` in base, beyond, hellbreak, forgotten and the three Astralab packs). It takes each base region and The Worldspine, Neon Verge and The Hellbreak to about 19%, the share in the original game's card data. It also adds to the sets that sat lowest when counted by pack: The Hollow Carnival (8), the Drake Clans (4), Eternal Light (5), Torment (5), Revelation (3) and The Forgotten One (4). 25 of them are plain big bodies. Every card scores 1.0-1.45 on card_curve, and every text is at most 90 characters.
- Same follow-up as batch 1: everywhere_pass.py (14 converted) and uncap_pass.py (1 cap) ran on top, then card_sheet.py. Re-run them after re-running the script.
- Pictures: 127 low-quality OpenAI cards ($2.42, ledger openai_run/big_units2_ledger.jsonl). One look was reworded after a moderation refusal.
- Big units are now 15.0% of all player units (363 of 2426). The rest of the gap to 19% is cards without a `region` field (the six older Worlds Beyond sets, neutral base cards and Expansion 1). Reaching 19% there would need about 140 more.

## Big units batch 3 (2026-12-10, Thomas: "Do all" of the open list, item 7)
- `tools/big_units_batch3.py` writes 138 more reward-pool units costing 6-8 (`content/<pack>/cards/big_units3.json` in base, expansion1, beyond, forgotten and the three Astralab packs) for the groups batches 1 and 2 left low: 28 neutral base cards and 10 neutral Expansion 1 cards (no `region`, so every champion is offered them alike), 68 for the six older Worlds Beyond sets (Starfall 10, Moonward 11, Hikari 12, Ashfall 10, Gaslit 13, Necropolis 12), Carnival 6, Drake Clans 4, The Forgotten One 3 and the Astralab packs (Eternal Light 8, Torment 8, Revelation 3). 28 are plain big bodies. Every card scores 1.0-1.45 on card_curve, every text is at most 90 characters.
- Counted per set (the set's region cards plus its champions' cards, which print no region), every set, the neutral base cards and Expansion 1's region-less cards are now at about 19% (Starfall/Moonward/Hikari 22% without the 34 cards of the mixed batch 1/2 files). Overall 18.9% of player units (507 of 2676), was 14.5%.
- Same follow-up as batches 1 and 2: everywhere_pass.py (14 converted), uncap_pass.py (0), card_wording.py --fix (0), card_sheet.py, make_art_list.py.
- Pictures: 138 low-quality OpenAI cards (ledger openai_run/big_units3_ledger.jsonl).

## A big unit in every starting deck (2026-12-10, Thomas: "Can at least one of the large minions be added to starting decks that works with the champion please")
- `tools/starter_big_units.py` gives every champion whose starting deck had no fitting follower costing 6-8 one copy of the best-fitting big unit: kit_audit's fit decides ("tied" to the plan first, "bucket" second, never a misfit), then the champion's region, its own support cards and the two big unit batches, then card_curve ratio (a unit picked often loses a little so picks spread out). Only base cards or the champion's own pack.
- One card copy leaves so decks keep their size: never a champion or champion spell copy; a card the champion names only gives up a spare copy. A card whose last copy leaves goes to the champion's `reward_cards`.
- 246 decks got a big unit (most tied to the plan, the rest by synergy bucket), 26 already held one; 121 different units. Base champions only take a card without a region or of their own region (pack champions fall back to another region when nothing else fits); landmarks, equipment and the last copy of a card enemies also play stay. tools/smaller_decks.py keeps one big unit as a fixed card now, so re-running it never trims the pick out. card_power_pass.py rebuilt the 31 foe_starter copies; power_fit.py re-run.
- Sims (Ashen Road, every 3rd champion, level 30, all stars, Power Fantasy + weaker enemies): before 90/92 runs won, boss fights round 4.8, Nexus lost 1.7 a boss fight; after 90/92 won, round 4.9, Nexus lost 1.6 (the same two champions lose). Battles lost (revives used) 9 -> 13, out-of-cards losses 7 -> 12, mostly the first battle (bare starting deck): one more expensive card in the deck makes long first battles a little slower. batch_sim results now carry "decked" (Oren ran out of cards in one 16-round test game).
- Item offers (AdventureRun._roll_item_offers) pass over an item that fits only cards already offered while another item fits a fresh card: with one big unit in the deck, an item for 6+ cost cards made two offers on the same card. The AI duel test (ai_upgrade.test_new_ai_beats_the_old_ai) now adds up four runs of 80 games (seeds 500/900/1300/1700, new must lead by 20+): seeds 500-579 alone went from +19 to 0 with the new decks while the others stayed +15 to +22. Over the same 320+80 games the new AI plays more big units than the old one (150 vs 127), so no blind spot; its lead is smaller with big units in every deck (+56 vs +84 on main over 400 games).

## Card weight in the hand (2026-12-10, Thomas picked "card weight and hand feel" from the open ideas)
- Landings, deaths and big spells already went by cost (PR 184/192/196); dragging and the hand hover were the same for
  every card. Now a held card feels its cost (CardWeight.HOLD, four tiers like the landings): a 1-2 mana card stays
  under the pointer and flicks about; a 7+ mana card is heaved up (it sags for a moment, then lifts bigger), trails
  the pointer (about 80 ms behind), swings wider and settles slower, is held lower over the table (closer, darker
  shadow) and drops back into the hand without a bounce, with a soft thud. Picking up makes a code-made sound by
  weight (heft_0..3, built at start so the first drag never stalls). Dear cards rise a touch slower on hover
  (0.22 s to 0.30 s around astralab's 0.24 s); the opening hand keeps its own rise.
- Fixed on the way: a dragged card rode along with the hand when the hand sank (pointer leaving it), so it jolted
  and sat off the pointer until the next move. A card held off the hand is now top_level while it is dragged.
- Performance: only a dragged card does anything new (one vector step a frame); nothing changes while idle.
- Tests: tests/suites/card_hold_weight.gd. Real input check: tools/hand_drag_check.gd (mouse, touch, phone layout;
  0 failures). Clip: /mnt/project-files/screenshots/card-feel/hand_weight_1x.mp4.

## Shareable run codes (2026-12-10, Thomas: "Shareable run seed codes")
- `src/adventure/run_code.gd` turns a run into a code of 26 letters and digits (Crockford base32 in groups of four, about 31 with a duo partner, +3 letters per curse): adventure or game mode, champion, run seed, partner, curses, prestige tier and rule season, plus one byte each for the power/offer/AI settings and the loaded content, and a check byte that catches typing mistakes. Ids are stored as 3 bytes of their MD5 and found again by hashing every loaded id of that kind (two ids sharing a hash are refused, never guessed). Lower case, spaces, O for 0 and I/L for 1 all read.
- Every new run that can be shared gets `run.state["share_code"]` (main._stamp_run_code): normal adventures and Journey legs, and the seed-only modes (random, quick, boss rush, endless, drafts, double, trials). Daily/weekly/monthly maps, the Nightmare of the week, ladders and worlds already follow the calendar, so they get none. Run history entries keep the code.
- `main.start_from_code(text)` (check_run_code / _why_not_code say why a code can't start: a run in progress, a locked champion/partner/adventure/mode, a prestige tier or curses not reached yet, missing content). A code run skips the comeback roll (it would use the run's random numbers) and carries the sharer's season instead of today's; mode runs skip the champion-offer check. The player's own level, stars, relics, pet and treasure come with them, so the same setup and the same choices give the same map, foes, offers and battle shuffles; the preview adds a note when their settings or game version differ.
- Screens (`src/ui/run_code_panel.gd`): RUN CODE on the Adventures world map title bar opens the box (RunCodeInput, PASTE, a preview, START RUN; on phones the box sits high so the keyboard leaves it visible); the run panel, the Runs history recap (RunCodeRow/RunCodeCopy) and the end page (EndRunCopyCode) copy the code. Screenshot scenario `run_code`. Tests tests/suites/run_codes.gd (the same code gives the same map, first offer, powers, first battle seed and enemy).
## Weak champions and first-fight deck-outs (2026-12-10, Thomas: "rework Mabyn, speed up Halja's level-ups, stop Ottoline and Vosk winning by round 3 on Balanced, smooth first fights")
- **Spare deck (Combat rules 7).** In every adventure battle your side gets `spare_deck` 10 (AdventureRun.SPARE_DECK in encounter_config): the first time your deck runs dry, 10 cards of the deck you started the battle with are shuffled back in, once a battle (Combat.draw_card, the same refill the Balanced dial's `deck_refill` uses; the larger count wins, so Balanced is unchanged). The enemy never gets one. Battles saved under rules 6 replay without it. Sims (Ashen Road, every 3rd champion, level 30, all stars, Power Fantasy + weaker enemies): out-of-cards losses 12 -> 4 (first battle 10 -> 1), runs won 90 -> 92 of 92. The first-battle deck-outs after the big starter units were draw-heavy champions (Zell, Agathe, Quenna, Tokiko, Wynn) losing at full Nexus in rounds 4-15, and two 21+ round stalls.
- **Balanced: no Nexus falls before Round 4.** New Champions dial rule `nexus_win_round` (Balanced 4, Seasoned 3; Combat.damage_nexus): before that round the enemy Nexus holds at 1 instead of falling, the twin of `alt_win_round`. Power Fantasy and above carry no rule, so they play as before. Ottoline (chained charges after the Round 3 star wake) and Vosk (one 45-56 damage hit from stacked Overclocks) won 39 + 10 battles by Round 3 in 8 Balanced Ashen runs each; now 0, runs won 12 -> 11 of 16.
- **Mabyn rework** (patches in tools/champion_buffs_list.py, applied by champion_buffs.py over the champions63 kit): her summon plants a random Chronicle (Chapter I happens at once) instead of creating one in hand; Tale of the Wandering Star's Chapter I summons a Moon Acolyte (was Draw 1), Ballad summons 2 Acolytes and its chapters give +1|+1 / +2|+2, Falling Sky deals 2 / 3 to all enemies; Moon Acolyte 3|5, Starwatcher 6|6; forms 5|7, 6|8, 8|10; second level-up at 4 Ripens (was 6); final form's Chronicle payoff +2|+2; level 18 adds 2 Patient Readers. Max-star Nightmare Ashen Road: 1/12 -> 16/24 runs won.
- **Halja:** her second level-up counts with 2 different Key Shards held at Round End (was 3). Final form reached in 12 of 137 max-star Nightmare battles (was 0; she mostly wins with the Key before playing herself) and 24 of 53 fresh battles (was 20).
- Tests: tests/suites/spare_deck_and_nexus_hold.gd; design_space_batch1's Chronicle test follows the new Chapter I.
## Story events and road moments (2026-12-10, Thomas: "more events and mid-run choices")
- Event stops deal a different event on every journey (src/adventure/stories.gd): on the map they read "A Story
  Awaits" and the event is dealt on arrival from a story deck that fits the adventure's region and the run's champions,
  with four story threads whose later parts follow flags (torn map, the stray, the moneylender's debt, the rival).
- Road moments: a normal battle win opens a short event 30% of the time (at most 3 a floor, never two battles running).
- New choices: pacts (take a curse for a strong power; heat pays at the end), give up maximum Nexus health, free card
  removals, revive tokens, rerolls, options for the wounded or for runs with enough wins.
- 92 new original events (tools/events_batch2.py): every base region, every Worlds Beyond set, the Astralab packs,
  Hellbreak and The Forgotten One. No new art: events reuse the regional paintings.
- Setting Settings > Gameplay "Story events" (on). Tests tests/suites/story_events.gd (every option of every event is
  picked), tests/test_events_batch2.py. Sims are unchanged unless `stories` is passed to tools/simulate_adventure.gd.


## Champion puzzles (2026-12-10, Thomas: "win this turn" boards for each champion)
- Battles > Puzzles lists one puzzle per champion (all packs): a set board with the champion and its own cards, a fixed number of mana gems, and an enemy with blockers whose Nexus must fall before this round ends. The enemy holds nothing it can play, so it only blocks, chosen by the normal AI (deterministic: the same moves always meet the same blocks). Filters for solved/unsolved and Easy/Tricky/Hard, a champion search, "Solved X of N".
- In battle the top bar has a PuzzleChip ("PUZZLE: WIN THIS ROUND - HINT"): pressing it shows the next move of the stored winning line while your moves follow it, or says you left it. A win marks the puzzle solved (profile["puzzles"]) and offers NEXT PUZZLE; a loss TRY AGAIN. Puzzles never count as battle wins or go into match history; Restart replays the puzzle's own seed.
- Engine (combat.gd, small): config `round_limit` (Round End of that round with no winner: the enemy wins), side flags `hand_exact` (no opening top-up to 4 cards) and `draw_safe` (an empty deck draws nothing instead of losing). Rules unchanged for every other battle.
- Puzzles live in assets/puzzles/puzzles.json, written by tools/puzzle_gen.gd: per champion it tries candidate boards from the starting deck, plays 100 random lines each against the puzzle AI with the enemy Nexus at 99, sets the Nexus to the most damage found, replays that line at the real Nexus (the AI blocks differently facing lethal) and refuses boards where passing or attacking with everything wins. Difficulty from how many random lines reached it (Easy when a left-to-right "play everything, attack with all" try wins). Each puzzle stores its rules version, seed, winning moves and the same moves in words.
- tests/suites/puzzles.gd replays every champion's stored line against the real engine and AI (it must win, passing must lose), and plays one through the UI. When content or AI changes break one, re-run `godot --headless --path . -s tools/puzzle_gen.gd -- only=<champion ids>`; after card renames run it with `words`. New champions need a puzzle (the same test fails without one): run it with only=<new id>.
## The Void War (2026-12-10, Thomas: 15 original sci-fi six-star champions in three factions, "in our game style")
- Own switchable pack `content/packs/voidwar` (region "The Void War", hue 220), built on the champions63 framework: kits in `tools/champions63/voidwar_covenant.py` (Iron Covenant: Ostrag Heat, Lyss Locked On/holograms, Draxon Linked drones that Graft, Kaela Airspeed, Orion Weighted), `voidwar_ascendancy.py` (Aethurion Sunblades + Formations, Vael'Kor Rifts and Riftstep, Seralyth Prisms/Refract, Mal'Zareth Ward, Chron'Vel Recorded replays) and `voidwar_brood.py` (Vorath Gorge/Devour + mutations, Xyra Spores, Gorvax Carapace sheds Volatile Husks, Nethryx Assimilate, Sythrix Reactive + three Trials that the enemy's own play picks). Shared helpers `voidwar_extras.py`; set rows (region pictures, lore, 5 foes, adventure "The Shattered Front" (6 stars, bosses Ostrag/Aethurion/Vorath, final Nethryx, secret Sythrix), 8 relics, 8 powers) in `voidwar_set_extras.py`; art looks `voidwar_looks_extras.py`. Thomas's names Varek/Nyx/Iron Dominion became Ostrag/Lyss/Iron Covenant (clashes).
- Every champion: 3 forms (Sythrix 5), a champion spell, 8 support cards, six stars, bonus stars, signature relic, two Marks, signature item, champion items, synergy rows, Journey story, lines, sounds. 15 pack keywords with icons, sigils and painted effects.
- Factions are subtypes `covenant`, `ascendant`, `brood` and decide a faction card border drawn in code (`src/ui/frame_accents.gd`: rivets and hazard chevrons, crystal shards, creeping veins; main._card_info sets `frame_accent`).
- Engine: `subtype_count` can count the landmark row (`"in": "landmarks"`). Nothing else new: Heat/Airspeed/Weighted/Sunblade/Ward/Spores/Carapace are stacking pack keywords.
- Rebuild: `voidwar_set_extras.py --content`, then `tools/champions63/run_chain.sh` (restore every other pack it rewrites), then `voidwar_looks_extras.py`; pack_adventures.py / foes_packs.py re-runs also rewrite other packs (keep only voidwar). Region rows: region_icons.py, world_maps.json (Worlds Beyond map), vfx.json regions, backgrounds.json, events_batch2.py (3 events), music_jobs/sfx_jobs.
- Art: 551 OpenAI pictures ($13.70 of the $20 Thomas approved; ledger openai_run/voidwar_ledger.jsonl; sheets art/new_champions/void_war_champions_1/2.jpg). Sythrix was repainted (first look read too close to a well-known film alien). ElevenLabs: map, battle and boss tracks + 31 sounds (~3,800 credits); the second battle track waits for the 7 Jan credit reset.
- Sims (champion_matchups games=4 vs the 40 base champions), after buff-only passes: Orion 72, Mal'Zareth 66, Vorath 59, Aethurion/Kaela/Seralyth 51, Nethryx 49, Ostrag 49 (from 20), Lyss 46, Gorvax 44 (from 24), Chron'Vel 44 (38), Sythrix 43 (12), Vael'Kor 43, Xyra 42 (28), Draxon 40 (36). Adventures at Power Fantasy (level 30, all stars): The Shattered Front 27/30, Ashen Road 30/30. Balanced: Ashen Road 15/60 (25%), against 39% for Hellbreak + Forgotten champions and 56% for the base roster.
- Tests: tests/suites/voidwar_engine.gd (14 tests: every mechanic through the real cards).
- Puzzles: tools/puzzle_gen.gd made one for each of the 15 and re-made Liesl's and Ambrel's, whose winning lines main's newer decks had broken.
## Readable Volley and ability hits on the PoC board (2026-12-10, Thomas picked "volley and ability animations" from the open ideas)
- Recorded on the 2D PoC board (PR 268) at 1920x1080 and on the phone board: the blades of a Volley flew while its spell card was still held in the middle, the enemy Nexus's "-4" rose inside the Nexus widget under the painted explosion (it showed only once the flames had gone, half off the left edge), the count and its change tag were covered for about a second per blade, and a spell card's region signature and big-spell paintings (sprites at z 5-6) covered its own text.
- battle_fx.plan: strikes that come with a cast start at `after_cast` like the spell's other effects (variable `s0`; zap launches, `struck` and keyword_moments' "start" follow). Without a cast nothing moves.
- battle_fx.play: a Nexus being hit or healed is lifted to the stat plates' z (`nexus_lift_z`, Juice.STAT_Z) from its first to its last hit + NEXUS_LIFT_AFTER, so its count and tag read over the bursts; its "-N" rises on the effects layer above them (`_nexus_number`, `nexus_number_spot` keeps it inside the screen with room to rise); the bursts sit on the planet (`_planet_of`), are sized to it (`nexus_scale`, NEXUS_PAINT) and each later blow of the same move is smaller (NEXUS_FOLLOW_UP). Unit hit/heal numbers also rise on the layer above the painted impact (`_number(..., layer)`). The cast card is held at CAST_Z (7), over its own light.
- tools/anim_frames.gd `volley` waits longer before the next step (the demo's instant enemy pace cut the blades short). Tests tests/suites/volley_readable.gd. Clip: /mnt/project-files/animations/volley_and_ability_readable_1x.mp4.
## Filters and search on card lists (2026-12-10, Thomas: "Can we have more filters such as keywords and search")
- One shared filter bar, `src/ui/filter_bar.gd`: a search box that filters as you type (every word must appear in the name, rules text, keywords, region or type), keyword chips with their icons (the most common keywords in the list first, then "All keywords (n)"), cost, type, rarity, region crests and set chips, and a row of the filters that are on, each with an x, plus Clear all. Typing refreshes only the list, so the search box keeps its focus and the phone keyboard stays up.
- Where: the card library (PC: a column beside the cards, keywords right under cost/type; phone: search + FILTERS drawer above the cards), the deckbuilder's card pool (cost chips stay in the bar on PC), the run viewer's Deck, Powers & Relics and Items tabs, the Codex (cards, champions, relics, powers) and the champion page's relic picker (from 9 relics: search, rarity, keywords). The card details' keyword chips toggle the same keyword filter.
- Keyword filters match cards that print the keyword or grant/name it in their effects (CardLibrary.keywords_of, from the effect data like CardRefs), as card games' keyword filters do; several keywords show cards with any of them. The old single `keyword` filter stays printed-only. Powers, relics and items use src/content/entry_filter.gd.
- Speed: walking every card's effects takes ~250 ms on a desktop, so the granted keywords are saved under user://card_keywords named after db.content_key (like the Codex index); keyword chips are only counted when they are drawn (an open drawer or the PC column). Screen sweep (desktop, second run): library 495 ms vs 488 on main, Codex 557 vs 595, deckbuilder and run viewer unchanged. The deckbuilder no longer builds a new CardLibrary on every tap (CardLibrary.shared).
- Tests tests/suites/card_filters.gd; pictures tools/filter_shot.gd (`-- <screen> <out> WxH phone|pc open kw=<id> text=<words>`).


## Answer window and deck & discard view (2026-12-10, Thomas chose two open gameplay ideas)
- The combat trick rules were already there (rules 3: tricks back and forth until both pass); what was missing was a readable moment. src/ui/answer_window.gd draws a plate at the right end of the attack lanes whenever the battle waits for your answer to an enemy move: ENEMY CASTS <spell> (with its target, above the spell on the stack; on the phone board just above the lanes), ENEMY ATTACKS, ENEMY BLOCKED / NO BLOCKS, BEFORE THE FIGHT, and how many cards in hand can answer ("2 ANSWERS IN HAND", the rim breathes while you have one). AnswerWindow.state(game, me) is pure data.
- Settings > Gameplay "Answer window" (answer_window: auto default, always, off). Auto: Auto pass still waits while you hold an answer, and an enemy spell you can't answer now stands on the stack for ANSWER_PAUSE (1.1 s at 1x, at least the move's animations plus a beat) before it lands (main.answer_pause_due, once per move, not with battle effects off or instant enemy pace). Always: every enemy spell, attack and block waits for the dial. Off: the 2.6 behaviour. Auto pass stays on by default.
- Deck & discard view (src/ui/deck_viewer.gd) has tabs: DRAW (your deck by cost, never in draw order), DISCARD (spells cast, fallen units, discarded, tossed and milled, countered and faded, then what you played) and ENEMY (its discard pile and plays; deck and hand as counts only). The engine now keeps a discard pile per side, Combat players[p]["grave"] ({card, how}) filled by Combat.to_grave from _cast, discard, toss, mill/bury, unweave and Fleeting fades; no rule reads it, so no rules version change. Open it from either deck pile, the new "discard N" line under each pile (opens that side's discard) or the new cards icon on the battle bar (DeckViewButton).
- Screenshot scenarios respond, respond_attack, deck_view, deck_view_discard, deck_view_enemy. Tests tests/suites/answer_window_deck_view.gd. battle_fit_check passes at 1920x1080, 1280x800, 1733x800 touch and 2400x1080 phone; phone edge=large is 2 px over on main too (not from this change).

## Upright phone layout (2026-12-10, Thomas: play one-handed)
- Settings > Display "Screen" (phone layout only): Sideways (the default, as before), Upright, or Turn with the phone. On Android it turns the screen (DisplayServer.screen_set_orientation: sensor landscape / sensor portrait / sensor); on a PC a window taller than wide with the phone layout on is upright.
- Upright canvas: 600 wide and as tall as the screen's shape gives (600x1333 at 20:9, 600x1067 at 16:9; TouchInput.layout_size / upright_canvas), so letters and buttons are as big as on the phone held sideways. UITheme.upright says it is on; main._set_upright redraws the page when the phone turns.
- Battles: main._build_upright puts the enemy's bar, Nexus and mana on top, the table (main.UPRIGHT_TABLE, grown or shrunk to the screen's height by _grow_upright_table) and hand in the middle, and your Nexus, deck, mana, prompt, name plate and the PASS dial along the bottom, under the thumb. Sideways battles are built by the old code (_build_columns) unchanged.
- Pages: home (rail + a column), hub pages and the champion page (sections in a strip that scrolls sideways, SideNav._strip), run pages (the run panel is always the DECK drawer, footer stacked), rewards two a row, XP results page stacked, scenes picture over words, world map that drags sideways (MapPan), adventure options page in one column, constellation with the star details under the chart, settings rows, quests, modes, tutorials, card library (filters above the cards, a tapped card opens full size), history, Journey legs two by two.
- Safety net: a page still wider than 600 widens the canvas for that page only (main.upright_widen, measured a frame after it is drawn), so nothing is ever cut off; the dense making and testing tools (Codex, deckbuilder, Play local, simulation, tournaments, library details) use it. tools/scroll_check.gd prints WIDENED lines for them.
- Checks: tools/scroll_check.gd -- 1080 2400 touch phone <scenarios> (105 screens, 4 processes; leave out simulation_all, it takes too long), tools/battle_fit_check.gd and drag_check.gd -- 1080 2400 touch phone (0 failures, also 1080x1920 and edge=large). Tests: tests/suites/upright_layout.gd.

## Release 2.6.4 (2026-12-10)
- main.VERSION and project.godot config/version 2.6.4, notes in docs/releases/2.6.4.md (with the SYSTEM_REQUIREMENTS.md "For release notes" block). Holds PRs 294-317 and 319: guest stars, Oaths, Champion Ladder, rule seasons, big-card items, rarity check, reward slots, Riot curve check, 372 big units + one in every starting deck, shorter card text, run codes, champion puzzles, story events, card weight in the hand, readable volley/ability hits, spare deck and weak champion fixes, card filters and search, answer window and deck/discard view, upright phone layout.
- Phone art pack: the 400 new pictures (+3.8 MB) would have taken it from 97.9 to about 101.7 MB, so tools/android/stage_project.py cards go 200 -> 192 px (-4.1 MB, about 97.6 MB). The next art batch must cut first (cards 184 or quality 0.45).

## Release 2.6.5 (2026-12-10)
- main.VERSION and project.godot config/version 2.6.5, notes in docs/releases/2.6.5.md (with the SYSTEM_REQUIREMENTS.md "For release notes" block). Holds PR 318, The Void War pack (15 champions, The Shattered Front adventure, music and sounds). Phone cards were already cut to 184 px in PR 318 (art pack about 97.7 MB).

## Treasures for the newest packs (2026-12-10)
- Thomas asked again for treasures as a carried collection with levels to 10; that system shipped in 2.4 (PR 204). The gap: The Hellbreak, The Forgotten One and The Void War came later and had no treasures, so their bosses handed out random ones from elsewhere.
- tools/treasures_batch2.py now also writes six treasures for each of those packs (content/packs/<pack>/cards/treasures_batch2.json, looks tools/art/themed_looks/treasures_<pack>.json), each a different playstyle: 158 treasures in 25 regions/sets plus 8 regionless. Hellbreak's gear treasure is an Arm (equipment subtype). The script now refuses art motifs outside Vocab.ART_MOTIFS (the Godot pack loader refuses them, validate_content does not).
- 18 OpenAI pictures, medium, $0.63 (ledger /mnt/project-files/art/openai_run/treasures3_ledger.jsonl). Phone art pack: about +0.2 MB (about 9.5 kB a card picture at 184 px), so roughly 97.9 MB, still under 100.
- Tests: tests/suites/treasures.gd counts 158 treasures and 26 homes; every treasure plays at level 1 and 10.

## Monthly button with a run saved (2026-12-10)
- Thomas: the Monthly button seemed to go to the wrong page. Game modes > Monthly Trial > Choose champion opened the right page, but picking a champion while another adventure was saved dropped you on the home page with one line of text. main.run_in_progress_stop() now keeps the page and opens a RunInProgress panel (CONTINUE IT opens the saved run, STAY keeps the page) for every mode and adventure start, and Game modes shows a RunInProgressNotice with Continue it. Tests: tests/suites/monthly_button.gd.
## 2-star tools that improve instead of stacking (2026-12-10, uniqueness report direction 4)
- Thomas picked the remaining uniqueness directions. 232 of 287 2-stars were "Game Start: Gain 1 mana gem and create/summon <card>": a one-off card that made the 2-stars blur together. tools/star_tools.py (run by tools/star_rewrite.py after star_openers.py) turns them into tools: the gem stays at Game Start, and every Round Start the card comes again; if you already hold it, that copy gets better instead (a unit +1|+1, any other card 1 cheaper down to 0), and a summoned unit already on the board gets +1|+1 instead of a second one. Never weaker: the Round 1 card still arrives.
- Engine: create `improve_cost/improve_power/improve_health`, summon `improve_power/improve_health` (EFFECT_ENGINE.md). Six champions keep a one-off card because their forms already make it every round (star_tools.KEEP, star_audit hand_clog).
- The texts name the card twice with few shared words, so uniqueness_check reads no new twins; 32 old 2-star baseline pairs went away (baseline 45 -> 13). Tests tests/suites/star_tools.gd.


## Deck Bonds (2026-12-10, Thomas: small run-wide bonuses for building around one keyword or subtype)
- Content kind `deck_bonds` (content/base/deck_bonds.json, written by `python tools/deck_bonds.py`, `--check` in
  tests/test_deck_bonds.py), rules in src/content/deck_bonds.gd. Ten keyword bonds (Tough, Elusive, Overwhelm,
  Challenger, Quick Attack, Fearsome, Lifesteal, Regeneration, Barrier, Scout) with tiers at 4 / 8 / 12 cards of the run
  deck (copies count, items' keywords count), and one Kinship bond that works for every subtype of every pack at
  12 / 18 / 24 (starting decks already hold about ten of their champion's kind, so Kinship rewards picking more).
  Tier I: a Game Start Everywhere buff to that group; tier II: a themed trigger payoff; tier III: Round Start +1|+1.
- Tiers hold their abilities inline; CardDB.ability_source builds the power on demand ("<bond>=<tier>",
  "<bond>=<tier>=<subtype>", "bond": true, weight 0), so bonds need no art, never show in power lists or offers, and
  pack subtypes need no content of their own.
- Battles: AdventureRun.encounter_config adds the active tiers when the battle froze `bonds` on (main.start_run_battle,
  setting Gameplay > "Deck Bonds", default on; like story events only the real game or `main.bonds_live` turns it on,
  so sims and tests are unchanged; battles saved part-way before this stay without).
- Screens: run panel section "Deck Bonds" (rows Bond_<id>: keyword icon, count toward the next tier, a pip per tier,
  hover lists every tier), run viewer powers tab (kind "deck bond"), reward and shop cards say what they feed in their
  details and wear a "BOND UP" ribbon when taking them turns a tier on. Shots: tools/deck_bonds_shot.gd (map|reward).
- Overlap: synergy buckets steer which cards are offered; relic sets reward relic combinations; bonds reward the deck
  you actually built. Tests tests/suites/deck_bonds.gd.

## Boss phases (2026-12-10, Thomas: every final boss gets a second phase at half health)
- Before: 42 of 44 final bosses had a one-off burst at half Nexus health (a summon or a buff) and nothing after it; the Iron Warden (Ashen Road and its Nightmare) had none. Now every final boss turns into a second phase there that changes its rules for the rest of the battle, on top of that burst.
- Engine: a power with `"phase": 2` sleeps until its side's Nexus first falls to half (Combat._fire_powers checks half_fired, which is set just before the nexus_half event), then its "Now:" part (nexus_half abilities) goes off with the boss's own burst and its other triggers (Round Start, Round End, when an ally dies/attacks/is summoned) stay on.
- Content: tools/boss_phases.py writes 48 phase powers into <pack>/powers/boss_phases.json (base, the three Astralab packs, Worlds Beyond, Expansion 1, Forgotten, Hellbreak, Void War): 40 for the named final bosses ("phase_bosses" by stop name; the Nightmare copies of a boss share its phase) and 8 in a shared pool ("phase_pool") for secret bosses, generated maps (quick, endless floors, boss rush end, ladder rungs) and any future boss without its own. `--check` is in tests (tests/test_boss_phases.py); it also fails when a fixed final boss has no phase of its own.
- Runs: AdventureRun.boss_phase(n) gives the stop that ends a map its phase (a stop's enemy "phase" may name one or "none"), from enemy rules 6 (ENEMY_TUNING 6), so a battle saved part-way keeps its powers. Not in guided runs or event fights.
- Screen: the enemy Nexus mark and the intent chip say "AT n HEALTH: SECOND PHASE" (EnemyIntent.sleeping_phase; the sleeping power's Round Start is not warned of until it wakes), the stop preview lists it as SECOND PHASE, and when it comes the painted phase cracks are followed by a crimson SECOND PHASE banner with the power's name (BattleFx._phase_banner) while the boss says its phase line (boss lines, PR 253). Record it with `tools/anim_frames.gd -- <dir> full boss_late wide`.
- Icons: 48 painted at low quality ($1.26, tools/art/themed_looks/boss_phases.json).
## The Ascent difficulty ladder (2026-12-10, Thomas approved an ascension-style ladder)
- src/adventure/ascent.gd + content/base/curses/ascent.json: 20 levels, each a curse with an `ascent` number. The rules add up (four levels replace a smaller earlier one: Nexus +5/+10/+15, elite and boss extra effects), so Ascent N has heat N. Rules: more enemy Nexus, extra enemy effects on normal/elite/boss stops (new curse mutators, AdventureRun.extra_enemy_effects), Quick Hands, War Paint, Warded Champions, Iron Skin, Early Embers, Restless Dead, Ember Rain, dearer shops, less healing, a smaller start Nexus, one reward option fewer, and Hard AI at 20. Only existing powers are used (no new art).
- Climbing: winning a normal adventure of 3 stars or more (or a Nightmare) at your highest level opens the next and moves your choice up; game modes ignore the Ascent. The first win at each level pays its `first_clear` currencies (more each level, nova crystals at 5/10/15/20). Heat raises XP and currencies as for curses; gold per win is 1 per level (picked curses keep 3 per heat).
- Built on what is there: curses (rules, heat pay), run codes (a code carries only the top level's curse, so the format is unchanged), win marks (seals and the portrait text keep the best level), achievements (stat `ascent_level`: Foothills 5, Above the Clouds 10, Thin Air 15, The Summit 20) with a card back, board, Nexus style and card back as cosmetics. Prestige tiers and power dials stack on top unchanged.
- Screens: adventure setup Options tab "Ascent" section (level chips SetupAscent_<n>, the rules in force SetupAscentRules, the next unlock and first-clear reward), summary line, run panel "Ascent N" in the curse line, results page ASCENT line. Testing profile has every level open. Sims: tools/simulate_adventure.gd `ascent=N`. Tests tests/suites/ascent.gd.
- Sim (Undercity, 3 stars, level 30 all stars, Power Fantasy story + weaker enemies, easy AI, 18 champions = shard 1/16, one run each): Ascent 0 won 18/18 (Nexus left 26.6), Ascent 10 17/18 (24.3), Ascent 20 11/18 (12.5). A gentle climb with a real top; balanced play and Nightmares will be harder.


## The Void War on Balanced (2026-12-11, Thomas: raise the Void War champions toward the roster on Balanced)
- Measured with `python tools/balance_sweep.py base:adv_ashen_road 8 level=30 stars dials=balanced forms only=<the 15>`: 19/120 (16%) against the base roster's 89/160 (56%). Dial by dial, the Star powers dial alone held them back (Power Fantasy stars: 71%); inside it, holding the 2-star's mana gem until Round 3 cost them 43 points (base roster 10) and stars sleeping until Round 3 cost 55 (base 35). Their champions cost 3-5 and everything they do runs through the champion, so on Balanced it landed after 10-20 damage. Sturdier forms, sooner level-ups, cheaper deck cards and a Void War reward pool each changed almost nothing; a cheaper champion did.
- Patches in tools/champion_buffs_list.py ("The Void War"; tools/champion_buffs.py applies them): base forms cost 2 (Gorvax 3, stats unchanged), levelled forms +1|+1, every level-up target about a third lower, each starting deck holds 3 champion copies (16 other decks already do); to make room 12 decks trade a 3-4 cost card for one copy of a cheap card of their own plan (the traded card joins the champion's reward_cards) and Gorvax, Nethryx and Seralyth keep one copy of their dearest card. Champion spells stay at two copies (tests/suites/champion_spells_all.gd). card_sheet.py re-run; the 15 puzzles were made again (tools/puzzle_gen.gd only=..., spliced into puzzles.json).
- Result (16 runs each): Balanced 114/240 (48%; Vorath 16/16, Draxon 13, Ostrag and Aethurion 10; lowest Vael'Kor 2, Gorvax 3, Lyss 3). Power Fantasy (dials=power_fantasy, 4 runs): 60/60 before, 59/60 after.

## Distinct items and relics, batch 1 (2026-12-10, uniqueness report directions 7-10)
- tools/distinct_batch1.py writes 22 base items (content/base/items/distinct_items.json) and 10 universal relics (content/base/relics/distinct_relics.json), icon looks in tools/art/distinct_looks.json (32 OpenAI low icons, $0.81).
- Price and payoff: strong pieces with a cost (Glass Cleaver +4|+0 Can't Block, Featherweight Oath costs 3 less but Ephemeral, Titan's Yoke +5|+5 costs 3 more, Rushed Ink, Overwound Heart, War Chest, Cracked Crown...).
- Map relics: relic fields `run`, `after_elite` and `after_boss` now work like a power's (AdventureRun.run_rule, finish_combat); each map relic also has a battle half.
- Identity items: item field `adds_subtypes` (CardDB._apply_item; schema, Godot validator) makes a unit a Knight, Beast, Pirate, Wraith, Smith, Mage or Soldier too, each with a rule of its own; Patchwork Heraldry adds four.
- Spell and landmark items: Encore Ribbon (costs 1 more, the spell happens twice), Tithe Glyph, Cornerstone Rune, Beacon Brazier.
- Quest relics (direction 11): relic field `quest` {goal, count, becomes}; five quest relics (Unproven Blade, Untested Shield, Hunter's Tally, Usurper's Signet, Wanderer's Boots) turn into finished epic versions for the rest of the run (AdventureRun._quest_relics, quest_progress; the hover panel shows "Quest relic, n of m" and the finished text). 10 more icons ($0.25).
- Tests tests/suites/distinct_items.gd.

## 4-star verbs (2026-12-10, uniqueness report direction 5)
- The plainest 4-stars only handed each summoned ally a keyword. tools/star_tools.py `_verbs()` keeps that and adds a verb from the report's menu: Oswin (Threshold: Deep turns on with 5 more cards left), Hadda (Double: Tough blocks 1 more), Dain (Threshold: 3+ allies, Rivalry allies +1|+1 each Round Start), Lumen Rae (Double: every Hype gain is 1 more), Moxie (Copy: a popped Balloon leaves a Fleeting copy of its card), Tiko and Mother Caldera (Reach: the keyword goes Everywhere, hand and deck too). Never weaker. Tests in tests/suites/star_tools.gd.

## Two-half signature relics (2026-12-10, uniqueness report direction 6)
- A signature relic can have a card half: an item with `half_of` = the relic id (CardDB.relic_half) that AdventureRun.start puts on every copy of its champion's card for the run, beside the relic's power half. Archetype relic_half, weight 0: never offered.
- tools/relic_halves.py writes the 40 base champions' halves (content/base/items/relic_halves.json; each uses the champion's own tokens, subtypes, counters or keywords on a trigger of the card) and copies the relic's picture as the item picture (no art spend).
- Shown in the relic hover panel ("On the champion card: ..."), the relic picker and the champion page's signature slot. Expansion 1, Worlds Beyond, Astralab and own-pack champions have no half yet.
- Tests tests/suites/relic_halves.gd.


## Ascent, Deck Bonds and boss phases balanced together (2026-12-11, Thomas: "1 2 and 6")
- Sims: `simulate_adventure.gd` `bonds` (Deck Bonds on, as in the game) and `spread` (every champion its own run seeds; shared seeds let one map or foe roll decide a whole sweep), plus lost battles per stop type/stop and bond tiers at run end (`balance_sweep.py` adds them up). The Balanced loop plays with `bonds treasure=fit spread`.
- Balanced enemies step: 1-2 star roads enemy stats/effects x1.3, 3-4 stars x1.1, 5-6 stars x1.07 (normal 97.9% -> 84.7%, mid 91.7% -> 87.5%, hardest 59.2% unchanged).
- The Ascent (Thomas chose harder roads): a win at Ascent n opens the next level only on a road from Ascent.ROADS (3 stars to A5, 5 to A10, 7 to A15, Nightmares from A16). Nexus levels are percent now (A1 +10%, A7 +20% and units/effects +10%, A17 +30% and +10%; mutators `enemy_nexus_percent`, `enemy_power_percent`), A19 adds one more effect to the final boss only (`final_effects`), so a Nightmare's first mid-boss is no longer the wall at A19-20.
- Report: docs/balance/ascent_bonds_phases_2026-12-11.md. Tests tests/suites/ascent.gd.

## Story event scene paintings (2026-12-11)
- Every story event of tools/events_batch2.py (95: 62 base, 33 in the packs) has its own painted scene,
  art/scenes/<pack>--story_<key>.jpg (960 wide), instead of borrowing a regional painting. Prompts in
  tools/art/event_scenes.py (one hand-written scene per event + the region's land and style from region_art.py; Hikari
  Academy in the anime style), list tools/art/art_list/event_scenes.csv. OpenAI medium 1536x1024, $3.31.
- events_batch2.event() points `art` at the event's own picture when the file exists. Phone art pack: scenes are shrunk
  to 768 wide (stage_project.MOBILE_WIDTH["scenes"], about +3.6 MB).
- tests/test_event_scenes.py: every story event has a SCENES row, its picture and uses it; the csv is up to date.

## Smaller phone art pack: plain WebP files (2026-12-11)
- The phone art pack had reached 97.7 MB (11,778 pictures), close to the 100 MB line. Its pictures were Godot imports
  (an .import file plus a texture from Godot's WebP encoder), about 1.16 x the size of the same pictures as WebP files
  plus 0.5 kB a picture.
- tools/android/stage_project.py --split-art now writes the pack's pictures as plain WebP files (Pillow, same phone
  widths and quality 50, method 6) in .gdignore'd folders; tools/android/make_art_pack.gd packs any picture without
  an .import as it is; the game reads them with ArtFolder.load_image (FileAccess), the PC art folder's path, and
  decodes them on worker threads straight away. Keyword icons (in the APK) and ART=inside builds keep the imports.
- Measured: 78.3 MB for 11,926 pictures (was 97.7 MB); with the 95 story event scenes merged the same day (768 wide,
  3.5 MB) about 81 MB. Side-by-side crops at 3x zoom show no difference from the old
  pack (PSNR against the shrunk source 29.3 dB, was 29.6). Older packs with imported textures still load.
- Tests: tests/test_android.py (plain staging), tests/suites/plain_art_pack.gd (a mounted pack of plain WebP files is
  found, read and drawn).

## Champion big units (2026-12-11)
Thomas: too many big units (cost 6-8) only said "deal 1 to all enemies" or "draw 2"; they should be strong and unique to their champion. `tools/big_units_signature.py` rewrites them in place from one design module per pack (tools/big_signature/). 245 designs:
- Base game 98 (PR 334): two for each of the 40 base champions, 18 regional archetype pool cards.
- Worlds Beyond 86 (one for most champions of every set), Expansion 1 11, Order of the Eternal Light 10, Final Revelation 4, Reign of Torment 10, Hellbreak 10, Forgotten One 11 (3 Kin pool cards), Void War 5 (its plain ones; the Dreadnought Titan is a treasure).
- Each own big unit feeds its champion's plan (its keyword, counter, tokens or trigger; tests/test_big_units_signature.py checks kit_audit calls it "tied"), carries `support_of` + `own_big_unit`, and the champion's starting deck holds it (tools/starter_big_units.py now swaps out another champion's big unit).
- Checks: card curve 0 weak (own big units sit at 1.0-2.7 of the curve), card wording, everywhere, uncap, kit_audit 0 errors, validator, pytest, Godot suite.

## Champion identity pass (2026-12-11, Thomas: every champion fresh and unique to play)
- tools/kit_review.py fingerprints all 287 champions (plan words from kit_audit, a weighted trigger>op profile, win condition, tribe, deck fit, early curve) and lists each champion's closest twin and look-alike. Every starting deck fits its plan (no DECK verdicts), so decks stay; the look-alikes were kits.
- 16 reworks in tools/champion_identity_list.py (applied by champion_buffs.py, old values stamped in tools/champion_identity_before.json): win conditions Vexa (Crowd 16 wins), Ourin (win at Round End from Round 12/10/8), Sev (Virus deaths wipe the enemy deck, an empty deck burns), Seratha (Contagion deaths hit the enemy Nexus), Glimmerscale (Hoard Coins burn), Silas (every 2-3 Rounds fired hit the enemy Nexus); tribes Ada (Lawmen), Hask (Soldiers), Wren (Beasts), Tsubaki (Yokai), Xyra (Brood), Daigo (Samurai); engines Ilyth (cost cheat), Jed (Nuggets become mana gems), Velvetine (charm for good), Gaurok (Roars damage enemies). Every counter, keyword and token id stays.
- Sims and the full list: docs/balance/champion_identity_2026-12-11.md.

## Bug sweep, part 1 (2026-12-11)
- Swept: CI logs of main (errors that do not fail a test), tools/monkey.gd (4 x 2,500 steps, PC and phone: 0 errors),
  champion_dupes (0), region_music_audit (0), battle_fit_check sideways and upright phone (0), scroll_check PC
  1920x1080 and 1280x800, phone 2400x1080 and upright 1080x2400 with heavy + rich, and a 2.6.3 save resumed mid-battle
  and played to the end (playtest.gd only=oldsave, 0 errors).
- Fixed: the page tour's re-place lambda held the tour panel strongly; when a page was rebuilt in the same frame
  (starting a run) the engine logged "Lambda capture at index 0 was freed" (now a weakref). Card upgrade rewards on
  a sideways phone: each version's text kept a fixed 200 px width, so three choices of two versions wrapped to a
  second row below the page; the width now shrinks with the row (not under 150). Scene pages (defeat, healer,
  events) on PC: a long stop name ran the panel past the page; the title wraps now. A stray CSV named "--help" (an
  art list written by `make_art_list.py --help`) is gone, and the script no longer treats options as its output
  folder. tests/suites/item_icons.gd called CardWidget.setup twice on one card (signals connected twice).
- Support champion rewards on touch: the card rows fill most of a support column, and a tap on a row opened the
  full card view over the page while the column chose itself underneath (reward_tap_check FAIL support_reward).
  In a reward on touch the row now leaves the tap to the column (a hold still opens the card big); clicks on PC are
  unchanged. reward_tap_check sideways and upright phone: 0 failures.
- Map stop TRAVEL card on a sideways phone: it was placed before the page (a MarginContainer) fitted it inside the
  screen's edge margins, which then moved it down and right, so the bottom of the card ran off the screen. It is
  placed again whenever its veil moves. stop_popup_check sideways, upright and PC: 0 failures.
- tools/tutorial_check.gd tapped the guided adventure's first battle stop again and again: the stop opens its
  enemy panel first (setting stop_preview) and the tool never pressed its go button. It does now (PC and phone, 0
  failures). The game itself was fine.
- Also run clean: playtest.gd (PC and phone, full route), world_map_start_check, adventure_start_check (upright),
  relic_pick_check (upright), simulate_adventure at Ascent 20 with Oaths and story events. studio_drive's export
  steps reached Packs through the old CREATE button; they press the home rail's Create now (597 steps, 0 failures).
- Left open: reward_tap_check in mouse mode (no "touch") taps at layout points without the PC canvas scale, so every
  PC tap misses; the touch runs are right.

## Run pacing, map fog and run records (2026-12-11, study of runs at every star level)
- Notes and the table of what was built: docs/designs/poc_runs_study.md.
- src/adventure/run_pacing.gd: gentle enemy openings on 1- and 2-star roads (enemy rules 7, Combat side config `open_cards`), mid-boss recovery by star level, Regen (run `regen`, champion levels 9/20/32/44), mid-boss pools rolled at run start.
- src/adventure/map_fog.gd + setting `map_fog` (on): far stops show as UNKNOWN; sight 2 + run `vision` (levels 16 and 38); bosses and power stops always show. Only the real game draws it (main.fog_live for tools; tools/screenshot.gd `fog`).
- src/progression/run_records.gd: play time, fastest clear, fewest rounds and feats per adventure (profile `run_records`).
- Tests tests/suites/run_pacing.gd, run_records.gd.

## Release 2.6.6 (2026-12-11)
- main.VERSION and project.godot config/version 2.6.6, notes in docs/releases/2.6.6.md (with the SYSTEM_REQUIREMENTS.md "For release notes" block). Holds PRs 322-347: treasures for Hellbreak/Forgotten/Void War, Monthly button fix, Deck Bonds, 2-star tools, the Ascent, boss phases, distinct items/relics/4-stars/quest relics/two-half relics, Void War Balanced buffs, event scene paintings, phone art pack as plain WebP (97.7 -> ~81 MB with the scenes), run pacing/map fog/run records, champion big units, 16 champion identity reworks, bug sweep fixes, refactors 1-10 (big file splits, no behaviour change), Ascent/Bonds/phases balance.

## UI pass toward 9-10 on PC and phone, part 1 (2026-12-11, Thomas)
- Review that started it (scores, findings): https://claude.ai/artifact/LjtibNyei2XKT3tmZjq8Jb (PC 7/8, phone sideways 6.5/7.5, upright 5/6.5).
- Battle: the table is an "arena" (battle_table.gd: tinted glass back rows and field over the region's painting, each half lit towards the centre line in its side's colour, a gold seam, a faint duelling ring, a slimmer frame; two gradient quads for the field, no slower than the stone it replaced: tools/battle_board_perf.gd PC and phone level with main). Battle backdrop dim 0.66 -> 0.48. PC windows taller than the 800 px table give their spare height to the bands, the board/lane cards and the hand (battle_screen._grow_pc_table, up to x1.35; main.HAND_CARD is a var now). Hand ribbons (hand_peek.gd) stay off when the card's own name plate is on screen (no more names printed twice). Upright: the enemy's Nexus stands over its mana (the row was 46 px wider than the 600 px page and pushed the dial and speed chip off the right edge); bands grow further (UPRIGHT_GROW). Pets: FreeSpot.reserved counts the four table bands and the prompt at its tallest, and a spot is never taken while the page is shifted (slide-in); a pet had settled in your empty back row and on the prompt.
- Pages: upright card library showed no cards (cards_screen.gd column without EXPAND_FILL). Upright run map runs bottom to top (AdventureScreens.map_dir), the champion chip stands above the footer, the token stands beside its stop. Starting deck cards sized to the section (menus.deck_card_size, at most two rows). Quests: "Close to done" panel of the nearest account achievements. Healer: a Nexus meter of what resting gives back. Deckbuilder tiles four to a row. Run viewer veil opaque. Upright section strips (SideNav._strip_row, champion page) wrap instead of hiding sections past the edge.
- Settings: Power is its own tab (presets, dials with plain words under each name, advanced numbers, difficulty tiers, power offers, reward profiles; Restore defaults there resets them); Gameplay keeps battles and toggles with Girlfriend mode at the end; the tutorial buttons that repeated the Tutorial page are gone from Gameplay (Start over moved to the Tutorial page).
- Studio Content tab: packs and subtypes as full-name pills, keyword names under their icons.
- DIM/FAINT caption colours lifted (ui_theme.gd) for contrast.

## UI pass toward 10 on PC and phone, parts 2 and 3 (2026-12-11, Thomas: "aiming for 10 out of 10", overhaul screens where needed)
- Sideways phone shop: the wares slide sideways at a readable size (stop_screens sideways_phone_shelf/slide_room) instead of
  shrinking to fit the width; an upgrade's price sits under its name and item pictures are dropped there (the card hexagon
  shows the item). Scale on the review save 0.55 -> 0.8, every price on screen.
- Champion Overview rebuilt: region, pitch and themes on top; Playstyle / Difficulty / Prestige boxes in plain words
  ("None yet - Light all six stars to start"); "Every adventure starts with" tiles that name themselves (icon, number,
  word); How to play as cards in two columns (one upright), the Skill line left to the Difficulty box; bigger forms.
- Adventure map opens with the road filling about three quarters of the page height (AdventureScreens.auto_map_zoom; main.map_zoom 0 = not zoomed yet).
- Star and stop names sit on a soft dark plate (node_button._plate), so the lines between stops never cross them.
- World map: a locked START says why under the panel (StartLock); upright RUN CODE moved into the title bar.
- Battle: the prompt's enemy line skips round banners and Power notes (main.enemy_said); side plates are navy name plates.
- Home: the HOME pill is gone (the rail's Home says it). Sideways phone rewards get their real room (reward_screens SIDEWAYS_PHONE_REST).
- Run viewer deck cards grow to fill the page (RunViewer.deck_card_size). Upright strips: foot buttons are never trimmed.
- Sideways phone champion page fit the 600 px page again (it was 20 px too tall on main): Swap champion sits under Play adventure there.

## UI pass toward 10 on PC and phone, part 4 (2026-12-11, Thomas: "i am aiming for 10 out of 10")
- Sideways phone battle: PHONE_TABLE back rows 94 -> 106 and board cards 112x82 -> 126x92 (lane 116 -> 104, lane cards 156x96); battle_fit_check 2400x1080 phone and drag_check phone 0 failures, battle_board_perf not slower than main.
- Upright battle: back rows take up to 72 px of a tall screen's spare height (UPRIGHT_GROW), a quarter of the spare each for lanes and back rows.
- Small print: captions use UITheme.CAPTION (#c09c52, was GOLD_DIM) and FAINT is lifted to #8f98c0.
- Phones: studio, sandbox and packs (PC canvas) lay out on SettingsModel.PHONE_TOOL_HEIGHT 680 instead of 800, so their letters are about a sixth bigger; scroll_check 2400x1080 phone on every tool scenario: 0 problems.
- Upright events, healers and traders: the scene picture fills the top and the story panel sits at the bottom, sized to its words (stop_screens._scene_side_panel).
- Settings: an explanation longer than 110 letters shows its first sentence and a gold "More" that opens the rest in place (settings_screen._hint, hint_short).
- Enemy AI: a Balloon whose card makes Balloons scored forever (Stack overflow in Battles > Simulation "all", also on main); AIPlayer._pop_payoff nests POP_NEST (3) deep at most.

## UI pass toward 10, part 5 (2026-12-11)
- Phones: the studio, sandbox and packs turn the screen sideways while they show (main.SIDEWAYS_TOOLS in _apply_orientation, Android only); the upright studio was drawn 1280 wide at a quarter of its size. The Screen setting's hint says so.
- Battles > Puzzles: picture tiles (champion art, champion name, puzzle name, stars and the enemy Nexus or tries, a green tick when solved) in a grid as wide as the page; the whole tile is the PuzzlePlay_<id> button. Upright: two tiles fill the width.
- Quests: progress and rewards are icons with amounts (QuestReward flow, StatIcon), the full words on hover; the upright "Close to done" header shows the count only.
- Puzzles use the whole hub width (no centred column). Deckbuilder: every deck you can copy shows as picture tiles under your own ("START FROM A DECK", LazyList grid, enemy copies and repeated names left to the drop-down; CopyDeck_<id>); the upright header row wraps.

## UI pass toward 10, part 6: upright phones (2026-12-11)
- Codex upright: the list sits on top and the entry's detail (card art, text, references) below it, each half the page; the side-by-side layout left the detail 200 px wide.
- Battle stop preview upright: a sheet over the lower 58% of the page (AdventureFeel.UPRIGHT_SHEET_TOP) instead of a 500 px side panel over the whole page. The map moves the chosen stop into the part above it (MapPan.show_above: holds the view through a late open or resize, lets the map move up past its foot by the covered height; clear_tail on close).
- Shop upright: the whole shop scrolls, so the wares keep full size (scale 1) and wrap three to a row instead of shrinking into one row of thumbnails.

## UI pass toward 10, part 7 (2026-12-11)
- PC battle table: the back rows took 13 px from each lane (PC_TABLE back 141, lane 147; board cards 165x121, lane cards 219x135). Units sit in the back rows for most of a battle; 165 wide keeps the thumbnail picture tier at 1080p (176 tried: table redraw 1-2 ms slower than main). battle_fit_check (1920x1080, 1280x800, 1280x720 touch) and drag_check: 0 failures; battle_board_perf equal to main.
- Game modes: picture tiles in a grid (ModeList, 2-3 columns by width, ModesScreen.mode_columns; buttons at each tile's foot) instead of wide rows with half the page empty; upright keeps one a row.
- PC shop: wares may grow past full size (StopScreens.WARE_GROW_MAX 1.3, `_fit_row(..., top)`) into a page that has room.


## UI pass toward 10, part 8 (2026-12-11)
- Scene pages (healer, event, trader): the story panel is sized to its words (phones at the page's foot, PC in the middle) instead of a full-height pane of mostly empty glass.
- Champion page header: the portrait is drawn bare (ChampionPortrait.bare: picture and frame only); its level badge, pips and crest crowded a 64 px phone portrait and the level, XP and stars stand beside it.
- Quests: a group's name is not repeated in its quests ("Monthly Challenge: Pathfinder" shows as "Pathfinder" under MONTHLY CHALLENGES; QuestsScreen.short_name).

## UI pass toward 10, part 9 (2026-12-11)
- Phone battle (sideways): while no fight is on, the two battle lanes fold to one thin band (Main.PHONE_FOLDED_LANE 52, BattleScreen.lanes_can_fold: no attack, attack group, blocks or pairs; never in the opening hand, at the end or while watching) and the hand strip takes their height (BattleBoard.phone_hand_strip), so the hand rests as whole cards with their pictures and text instead of a strip of names. The lanes open again as soon as units are sent to fight. The fold only applies on the sideways phone board (upright and PC keep their tables). _side_lift may lift the side columns up to 28 px (edge=large fit).
- Card glow: the playable/marked glow is drawn as rings around the card instead of four filled boxes, and StyleBoxes with a see-through middle skip the middle (CardWidget._rounded draw_center). Phone renderer (frame_check, Mobile on lavapipe): battle 66 ms vs main 69, combat level with main; battle_board_perf phone level within noise.
- Phone Settings: Restore defaults sits at the end of the settings on sideways phones; in the side list it covered the Tutorial row, so a tap there restored defaults (tools/tutorial_check.gd failed 9 steps on main). tutorial_check scrolls the adventure setup page to its tour button first.

## UI pass toward 10, part 10 (2026-12-11)
- Rewards: on sideways phones a unit's item line under a card reward reserves 30 px instead of 60 (the page had about 50 px spare), so the cards are about 12% bigger. Item rewards (PC and sideways phones) show the item's picture, name and words beside the card (AdventureScreens._item_offer `beside`, RewardScreens._items_beside, ITEM_WORDS_W) instead of above a small one; the card grows like a card reward's (RewardFeel.grow) and the three line up at the top whatever the words' length. PC words read at 21/18 px.
- Content packs: every pack row has a picture (PacksScreen.pack_picture: the pack's first champion's art, a gradient in the pack's colour when it has none or is turned off).
- Side lists on phones: a name of 12 letters or more (ACCESSIBILITY) closes up its letters and drops a size rather than end in "..." (SideNav.row).

## UI pass toward 10, part 11 (2026-12-11)
- Upright phone battle: with no fight on, the lanes fold as on the sideways board (BattleScreen._fold_upright_lanes): the hand cards grow by Main.UPRIGHT_FOLD_HAND (1.3, BattleBoard.phone_hand_card) and each back row by up to UPRIGHT_FOLD_BACK (36 px; three units across already fill the width); the rest keeps the lanes a little open. The page keeps its height.
- Card drawing: the drop shadow under a full card and under a board tile, and the dark base under a full-art card's picture, are rings instead of filled boxes (the card body hid the middle; overlapping hand cards painted their whole area twice more). This pays for the bigger upright cards: phone renderer (frame_check, Mobile on lavapipe, 1080x2400, 4 alternating pairs) battle 67 ms vs main 71, combat 56 vs 55.
- Upright adventure setup: the column takes the page's width (it was a 300 px strip; the champion list showed one portrait a row, now three).

## UI pass toward 10, part 12 (2026-12-11)
- PC support champion reward: on a wide page (content 1500+ px) each champion's column is wider (SUPPORT_COL_W_WIDE 420) under a picture of the champion (SupportBanner, SUPPORT_BANNER_H 210); the three columns were a small strip in an empty page.
- Codex on a wide PC page: the entry's card or picture is 40% bigger (it was a small corner of an empty panel).
- Side lists: names of 15 letters or more close up on PC too (COSMETICS (8 NEW) ended in "...").

## UI pass toward 10, part 13 (2026-12-11)
- Upright item rewards: one card a row with the item's picture and words beside it (RewardScreens._reward_grid 1 for items, _items_beside everywhere); the card grows to the row's share of the page.
- Upright home: the rail is a tab bar of two rows (5 + 4) along the foot (HomeParts.Rail.bottom, UPRIGHT_BAR_ROW 64) instead of a side rail that took a fifth of the 600 px width; the picture panel takes the full width and its card fan is centred and bigger (CardFan centre_x/wide). Corner notices sit above the bar.
- Upright tutorial (tools/tutorial_check.gd 1080x2400 touch phone failed on main too, now 0 failures): the guided map opened on the old view size with the first stop under the champion chip (MapPan re-centres on resize while it sits on "you are here", and foot_cover centres home above the chip); the full card view on a tall screen puts the name over CLOSE/PLAY and the card over its details (CardZoom.tall; PLAY was off the right edge); lane "BLOCK HERE"/"UNBLOCKED" words wrap inside their slot (five of them pushed the upright table 90 px wider than the page and the dial off screen); page tour steps take an "upright" part (PageTour.current merges it; the Adventure page's first step points at the champion list, as the upright page has no champion column).

## UI pass toward 10, part 14 (2026-12-12)
- Tutorial words for upright phones: steps and guided tips take an "upright" string (Tutorial.text_of(s, touch, upright); battles pass UITheme.upright, pages upright and phone_pages). The map tip says the road runs from the bottom up, the first battle step names the Nexus places of the upright board.
- Upright card rewards: three choices are two a row with the third centred (an HFlow exactly two of its widest choices wide, RewardScreens._two_wide), and the cards are bigger (two a row only take the 30 px item-line allowance, guided runs keep 60).

## UI pass toward 10, part 15 (2026-12-12)
- 16:9 phones held sideways: the phone canvas keeps the 1280 page width (TouchInput.layout_size: min width BASE_SIZE.x when the canvas is under 800 tall, so 1920x1080 gives 1280x720 and a 4:3 tablet 1280x960). At 1067 wide about thirty pages ran past the right edge (scroll_check 1920 1080 touch phone, main too); now none but the known local_message clip. BattleScreen._content_w takes the window width on sideways phone pages.
- Tutorial page: lesson and tour panels share the page's width (were 600 each, 140 px past a 20:9 phone too); sandbox Game row wraps (too wide at 1280 on PC too); adventure tab tools row wraps; relic build names 240 px on phones; the phone champion page's button says Play.
- Sideways card rewards: item names may take up to 100 px more than their card (one line), the card fit allows for one line, cards about 13% bigger; item rewards put the words under the card when three cards with words beside them don't fit (16:9).

## UI pass toward 10, part 16 (2026-12-12)
- Draft: card size and layout from the room (RewardScreens.draft_fit: one row, or two a row on upright phones, never smaller than before, at most 1.6x); upright cards went from 164 to about 260 px wide.
- Full card view backdrop 0.94 (bright card art behind showed through its words). Upright page titles "<name>  -  <part>" are two lines (name small over the part, TitleLines) instead of ending in "...".
- Upright world map: round arrows on the map's edges while more of it lies that way (WorldMapMoreLeft/Right, a tap glides most of a view); only four of twelve places showed with nothing saying the rest were a drag away. tools/world_map_start_check.gd pans to a pin off the screen first (upright pins failed on main too).
- Relic slot boxes share one width (rows were ragged); relic inventory names wrap (the upright options page was 707 wide, main too); build names wrap on PC (the options page ran 98 px past a 1280 window, main too); the constellation picker is 200 wide under a 1300 px page (4 px past a 1280 window, main too).

## UI pass toward 10, part 17 (2026-12-12)
- Full upright sweep (scroll_check 1080 2400 touch phone heavy, every scenario): Battles pages were drawn shrunken because they were wider than the 600 canvas (WIDENED). Play local: column from LocalScreen.column_w (no 600 floor upright), choices wrap (HFlow), the two players' lists stand one over the other and fill the height, tiles two a row across the page (914 wide before). Simulation: sides one over the other, numbers wrap, win tile titles and result values wrap, all-decks names wrap, results in the page's own scroll upright (783 wide before; a box that scrolled by itself kept the page from scrolling). Tournament: the bar's title over its buttons (817). Deck editor: pool over the deck (674).
- Champion overview: a long word ("INTERMEDIATE") is 12 upright instead of clipping.
- Studio, Packs and Sandbox stay wide upright on purpose: the phone turns sideways there (main.SIDEWAYS_TOOLS).

## Gameplay engagement rounds 1-3: enemies that bite back (2026-12-12)
- tools/engagement_check.py (+ tools/engagement_targets.json, simulate_adventure.gd `engage`): close calls, damage taken and real choices per battle across five stages of a player's journey on the default settings. Baseline: your Nexus low point 89-97% of the start, bosses took you under half in 0-4% of fights, 96-100% of runs won at every stage.
- Enemy rules 8 (AdventureRun.ENEMY_TUNING 8, src/adventure/run_pressure.gd): AI floors (elites/bosses Normal, later encounters Normal, bosses Hard past the threat top), Power-only bias x1.2 (Combat `power_mult.unit_power` -> pf `power_bias`), growth past the threat curve's top. Only on boosted player power (not Balanced), never prestige/guided runs. Report docs/balance/engagement_2026-12-12.md; tests tests/suites/run_pressure.gd.
- Round 2, rewards always help: with pressure on, enemies grow on the powers the run started with plus every power reward offered (taken or skipped; state start_powers, stats power_offers; RunPressure.counted_powers, also used by AdventureRun.enemy_power_growth/enemy_scaling_percent), never on rewards taken. Max stars: 94% won taking rewards vs 75% skipping (was 92% vs 100%). simulate_adventure.gd rewards=skip|last.
- Round 3, plain fights: encounters after the road's first two wins start with one more enemy mana gem (two past the threat top; RunPressure.ENCOUNTER_GEMS). Probe `entry` column (Nexus at battle start). adventure_flow UI tests set start_powers with the powers they fake.
- Round 4, no champion left behind: a battle retried with a revive gets a second wind (RunPressure.second_wind: no pressure, from at least half your Nexus; state "second_wind" = the stop's id, set by AdventureRun.use_revive). Ulla, Calliope and Sorrel buffed in tools/champion_buffs_list.py. 3-star road: whole roster 90.1% -> 95.6% of runs won; report docs/balance/engagement_2026-12-12.md "Round 4".
- Round 5, bosses: a boss on a 2-star road or harder in a run under the threat top starts with one more mana gem (RunPressure.BOSS_GEMS, BOSS_GEMS_FROM); Nightmares grow more past the top (NIGHTMARE_OVER power 0.5, nexus 0.6) and their bosses carry boss_bias 1.25. 2-star boss low point 90% -> 81%, Nightmare boss fights under half 15% -> 26%.
- Round 6: tools/simulate_adventure.gd `route=safe|greedy|smart` (does the route matter? yes: elite roads end with ~3 more powers and an easier boss, safe roads arrive fresher; both win ~95%). Plain fights on 3-star+ normal roads start with one more enemy gem after the first wins (RunPressure.ROAD_ENCOUNTER).
- Round 7: NIGHTMARE_OVER eased to power 0.25 / nexus 0.45 / boss_bias 1.1 after a whole-roster sweep (round 5 gave 66.6% of runs won on max-star Nightmare Ashen Road, now 71.8%; before round 5 76.3%). Check Nightmare changes over the whole roster, not sample=16.
- Round 8: whole roster on the 5-star road at max stars 96.5% won; on the 1-star road at level 1 it had fallen 99% -> 77% (no revives at level 1), so plain fights on roads under 2 stars keep the player's AI level and get no extra gems (RunPressure.first_road): 90.6%.
- Round 9, variety: simulate_adventure.gd `variety` (repeat enemies per run, personalities). Mid-bosses never bring the enemy of the run's final or secret boss or of an earlier mid-boss (RunPacing.cast, enemy_of): boss repeats on the 3-star road 9% -> 0%.
- Round 10, long-term goals: tools/progression_pace.py models a fresh profile through 150 adventures from the real content (level track, star prices, run rewards, first wins, Journey legs, Ascent, Weekly Cache, prestige) and reports runs to each goal and dry spells (runs in a row with nothing new). 22 of 49 levels gave nothing and a maxed champion had nothing left: longest dry spell median 4 runs (one champion) / 7 (three in turn), worst 18. Now every level gives something (the 22 empty levels pay gemstones/stardust/wild fragments, nova crystals at 29/39/49, Pet Treats at 13/23; level reward key `currencies`, paid once by Progression._pay_level_currencies; old saves are paid once for levels already passed, pay_missed_level_currencies, profile "level_currencies") and XP past level 50 fills Mastery ranks (Progression.MASTERY: every 2000 XP, 40 gemstones + 40 stardust + 4 wild fragments, a nova every 5th; experience page "MASTERY n", champion page level line). Dry spells: median 2, worst 4-5. tests/test_progression_pace.py, tests/suites/level_track_rewards.gd.
- Round 11, route choices: on a 3-star road an elite cost 2.2 Nexus, the same as a plain fight (plain fights get gems after two wins, elites got none), and each elite's power offer grew the enemy for the rest of the road, so the elite route won fewer runs than the safe one (94% vs 100%) for no bite. Elites on 3-star roads and harder now start with 2 more gems and Power bias 1.35 (RunPressure.ELITE_GEMS/ELITE_BIAS/hard_elite; 2-star elites already cost 6.4), their power offer counts half toward the enemy's growth (ELITE_SPOILS_COUNT, stats power_offers is a float now; Nightmares count it whole), and normal-road bosses carry OVER boss_bias 1.12 so the safe route meets a harder boss. 3-star road, every 8th champion: elite route 95.8% won (boss costs 3.8 Nexus, elites 3.2), safe route 97.9% (boss costs 7.8, 20 boss battles lost to revives); 5-star road the elite route wins more. Full engagement check level with main.
- Round 12, unlocks that are felt: a new profile opened about 400 bundled champions at its second win and nothing after, and the results page never said a win had opened anything. Progression.apply_run now reports `unlocked` {champions, adventures} and `next_unlock` {wins, champions, adventures}; the results page lists them (AdventureScreens.result_lines rows "UNLOCKED" and "NEXT"). Thomas chose "Spread over first ~15 wins": the unlock ladder (assets/unlocks/unlock_ladder.json, src/progression/unlock_ladder.gd, Progression.unlock_wins) opens one region or set per win from win 3 to win 16 for pack champions whose own unlock asks only for wins (base, Thomas's three Astralab originals and studio champions keep their own). main.start_ladder runs once at load in the real game (main.ladder_live for tools): profiles with 2+ wins keep the old rules (profile unlock_ladder "old"), newer ones climb ("on") and keep whatever they could already pick (unlock_kept). Champions a win opens go in profile new_champions (Progression.new_champions/seen_champion) for a NEW mark. tools/engagement_check.py also prints how often rounds 1-2 had nothing to play (3-7%, so early rounds are not empty hands). Tests tests/suites/unlock_news.gd, tests/test_unlock_ladder.py; tools/progression_pace.py reads the ladder (`no_ladder` = before).
- Round 13, a play in round 1: on 1- and 2-star roads a third of battles opened with nothing you could play (starting decks hold 3-6 one-cost cards and low-star champions have no extra round-1 gem). Adventure battles under the boosted presets now give your side Combat config `open_play` (RunPacing.playable_open, enemy rules 9 = ENEMY_TUNING 9): an opening hand with no unit, landmark or untargeted spell at or under the round-1 mana swaps its costliest card for the first such card from the top of the deck (Combat._playable_opening, no random draw, the mulligan still follows). Nothing to play in round 1: new player 34% -> 3%, 2-star road 35% -> 4%; 3-star and up already 2-4%. Tests tests/suites/playable_opening.gd.
- Round 14, late fights a little longer: max-star runs on the 5-star road ended fights in 4.8 rounds (target 5-8) and won 100% of the probe. RunPressure.OVER nexus 0.6 -> 1.0 (enemy Nexus past the threat top): Crown of Ash probe 5.1 rounds, 95.8% won, choices a battle 9.0 -> 9.7; whole roster 94.8% won (boss fights 5.8 rounds). Nightmares keep NIGHTMARE_OVER.
- Round 15, goals within reach: the results page named quests only when they finished. Goals.record_run now also returns `quests_near` (Goals.near_done: quests and achievements this run moved that are half done or more, not finished or claimed, visible; closest first, at most NEAR_MAX 2) and the results page shows them as ALMOST rows ("Win 5 battles: 4 / 5"), so a run ends by pointing at the next one. Tests tests/suites/near_quests.gd.
- Round 16, a next step for every champion: Progression.next_goals(champ, limit=3) lists what a champion can do next, most pressing first: a star or bonus star it can light now ("star", node), a prestige tier it can rise to, the next level reward with XP to go ("level", xp), and the next unlock ("unlock", wins). Data for the home and champion pages (the UI thread draws it). Tests tests/suites/next_goals.gd.
- Round 17, 2-star bosses bite: they left your Nexus at 84% on average (target 80 or less) and the 2-star probe won every run. Bosses on 2-star roads (difficulty 2, not Nightmares) start with RunPressure.TWO_STAR_BOSS_GEMS 1 more gem on top of BOSS_GEMS (a Power bias of 1.15 was tried first and moved nothing). Frostmere probe: boss low 84 -> 78%, under half 9 -> 16%, 97.2% won; whole roster at level 8, 1 star: 97.6% won (was 97.9%). The 1-star road keeps its gentle bosses (new players have no revive).
- Round 18, Nightmare bosses bite: max-star Nightmare bosses left your Nexus at 76% (target 70 or less). After the Nightmare opening ramp they start with RunPressure.NIGHTMARE_BOSS_GEMS 1 more gem and NIGHTMARE_OVER boss_bias 1.1 -> 1.25: probe boss low 76 -> 72%, under half 19 -> 24%; whole roster 72.5% of Nightmare Ashen Road runs won (71.8% before). Also re-checked: 5-star road whole roster 94.8% won (the probe's 98.6% was sample bias).
- Bug hunt with tools/monkey.gd (random play): 3 of 6 walks logged "Lambda capture at index 1 was freed" in battles. An enemy card reveal flew toward its goal widget after a redraw had freed it (BattleFx._show_reveal now holds the goal through weakref; the error is logged before the lambda body runs, so is_instance_valid in the body does not help). New tools/lambda_trace.py instruments a COPY of the game so the first lambda to run after that error prints "LT CULPRIT <file>:<line>". After the fix 14 walks: one rarer index-0 error once when leaving a battle for the main menu mid-animation (not reproduced in 11 traced walks). Monkey: buttons without text show <name in parent>; engagement_check prints enemy idle and dead opening rounds.
- Round 19, smarter plain fights: on 2-star roads and harder (not Nightmares; RunPressure.ENCOUNTER_HARD_FROM 2), encounters after the road's first two wins play Hard AI until the run is past the threat top (RunPressure.ENCOUNTER_HARD_BELOW 0.5 overflow; past it overflow already grows them and Hard only cost runs). Undercity L15 3 stars, every 4th champion: fights 4.9 -> 5.2 rounds, low 93 -> 91%, choices 8.1 -> 8.8. Whole roster: 94.8% won (95.1% before), encounters 4.7 -> 5.0 rounds, won by round 3 36 -> 33%, Nexus lost 1.9 -> 2.3. Frostmere L8 1 star whole roster: 97.6 -> 96.5% won, encounters 5.5 -> 5.8 rounds (probe choices 6.5 -> 6.9).
- Round 20, elites open with a move: on the 2-star road an elite did nothing in round 1 in 52% of fights (a third of their decks hold no card one mana can play). Enemy rules 10 (ENEMY_TUNING): elites and bosses get the round-1 play swap (enemy side open_play, RunPacing.enemy_open_play), and 2-star elites start with RunPressure.TWO_STAR_ELITE_GEMS 1 more gem in place of their Power bias (TWO_STAR_ELITE_BIAS 1.0; with both, the probe lost 7 more runs of 72). Elite round-1 idle 52 -> 6%, elite low 83 -> 79%. Frostmere whole roster 96.5 -> 95.1% won, elites 6.9 -> 7.1 rounds and 4.7 -> 5.6 Nexus lost; Undercity 3 stars whole roster 94.8 -> 94.4% won. Plain fights get the swap too (their gentle smaller hands stay): 1-star road enemy round-1 idle 48 -> 25% (the rest have no one-mana play in the deck), 2-star 25 -> 17%; Ashen Road L1 whole roster 90.6% won (as before).
- Round 21, battle trials carry risk: the sim gained `trials` (take every trial offered). Taking every trial won as many runs as taking none or more (Undercity 90.3 -> 93.1%: the gold bought power), so the choice cost nothing. Enemy rules 11: a trial's enemy starts with RunPressure.TRIAL gems 1 and Power bias x1.15 (trial_bites). Now taking every trial: Frostmere 93.1 -> 88.9% of probe runs won, Undercity 90.3% (as without) with elites cutting deeper (under half 6 -> 12%, Nexus hit 15 -> 19%) for a little more power; runs that skip trials are unchanged.
- Round 23, healer blessing: runs reached the final boss holding about 85 gold (median, Undercity and Crown of Ash) with nothing left to buy, and the stop before most final bosses is a healer. A healer also sells one blessing: AdventureRun.BLESSING_MAX 4 more max Nexus (healed at once) for blessing_price() = 40 + 10 x the road's stars, once per healer (state blessed; not in guided runs; healer page button HealBlessing). Shops stay a real choice (about half the wares affordable). Sim flag `bless`: probe runs won Frostmere 93.1 -> 95.8%, Undercity 90.3 -> 93.1% when bought, a little less spent in shops.
- Round 24, every reward helps (enemy rules 12, ENEMY_TUNING 12): skipping every reward won more runs than taking them. (1) Supports and card items held grew the enemy Nexus (6% / 2% each; a run gains 16-38 items): RunPressure.held_percent now grows it with wins instead (SUPPORTS_PER_WIN, ITEMS_PER_WIN by road, NIGHTMARE_ITEMS_PER_WIN) plus the run's start (state start_items / start_supports), boosted presets only. (2) "Draw a champion" effects (Champion's Call) took the first champion in the deck and a support in hand stopped them: battle side config "lead" (AdventureRun.lead_cards, Combat._lead_kinds/is_lead) makes them pick your champion first. To keep 3-star bite: LEAD_BOSS_ROADS (3-/4-star bosses take the 2-star extra gem), LEAD_BIAS 1.6 on encounter/elite Power and LEAD_ELITE_GEMS 1 on 3-/4-star roads (lead_road), LEAD_NIGHTMARE_BOSS_GEMS 1. Probe: Undercity take 93.1% vs skip 83.3% (main 90.3%, skip won more), Frostmere 94.4 vs 91.0. Sim flags skipkind=<kinds>, growthlog. Report docs/balance/engagement_2026-12-12.md.
- Round 25 (enemy rules 13): round 24 lifted the whole-roster max-star Nightmare Ashen Road 72.5 -> 80.8% won; after the Nightmare ramp, encounter/elite Power x1.3 and boss x1.15 (RunPressure.NIGHTMARE_LEAD_BIAS, nightmare_lead) -> 70.7%.
- Round 26 (enemy rules 14): longer max-star fights past the threat top: RunPressure.over_nexus uses LONGER_NEXUS (normal 1.5, Nightmare 1.3) instead of the table nexus, NIGHTMARE_LEAD_BIAS_V14 encounter/elite 1.2. Probe Crown 5.0 -> 5.3 rounds, Nightmare 4.6 -> 5.1; whole roster Nightmare 70.7% won (unchanged), boss fights 5.4 -> 6.1 rounds. RunPressure.lead_road also covers 5-star+ roads under rules 14 (Crown whole roster 97.2 -> 92.0% won).
- Sim: event stops take the last option the run can pick (a locked one stalled Blood Pits runs: 50% -> 91.7% won at level 50). Round 28 (enemy rules 15, onboarding): first-road bosses/elites have less Nexus (RunPressure.FIRST_ROAD_NEXUS 0.8) and FIRST_ROAD_BIAS (boss 1.1, elite 1.25): whole roster level 1 91.3 -> 90.9% won, boss 8+ rounds 37 -> 31%, elite 49 -> 36%.
- Enemy rules 16: AdventureRun.lead_cards (your champion first in "draw a champion") only for boosted player power (BALANCED_LEAD_OFF): under Balanced it lifted the hardest Nightmare 55.1 -> 64.1% (target 50-60); back to 55.1%.
- Round 29 (decisions): late shops let a 5-star run buy everything in 1 shop of 4 (3-star 1 in 9), so on 3-star roads and harder (boosted power, RunPressure.showpiece) each shop also shows a SHOWPIECE: an epic-or-better power at 1.5x price (ware "showpiece", header SHOWPIECE in gold); buying it counts RunPressure.SHOWPIECE_COUNTS (0.5) power offers for the enemy. Late shops cleared 25% -> 10%; buying it first or never wins the same (5-star 90.3% both). Sim flags offerlog (OFFER/SHOP lines), noshow, showfirst; tests/suites/shop_showpiece.gd.
- Round 30 (checks): sim flags event=first|random (event options are fair: walk on / first / random all within 2 runs of 72) and an EVENT line in offerlog; late losses: final boss 25, elites 23, other bosses 10, plain fights 11 of 69 lost battles.
- Round 32 (route choices): you reached healers already at full Nexus 57-86% of the time (in-battle healing under boosted power), so a healer also lets you TRAIN (AdventureRun.train/can_train, TRAIN_OPTIONS 2 card upgrades, Nexus unchanged; RunPressure.healer_train = boosted only; not guided; button HealTrain, primary when full). Sim trains when resting would heal under half its amount (healer=heal|train force one); offerlog adds HEAL and FOE lines. Late: always rest 90.3%, always train 87.5%, smart 93.1%. tests/suites/healer_train.gd.
- Round 33 (meta): feats Elite Hunter (3+ elites, RunRecords.ELITE_HUNTER_ELITES) and Daredevil (2+ trials won, DAREDEVIL_TRIALS); RunRecords.live(state) lists the feats still in reach with progress, shown as RunFeats in the run panel (AdventureScreens._build_sidebar). Tests in tests/suites/run_records.gd.
- Round 34 (first hours): src/progression/intro_features.gd: on the new-player unlock ladder a run carries state intro_wins (main sets it from Progression.intro_wins); battle trials (AdventureRun.trial_for) open at 2 adventures won, Oaths (Oaths.enabled) at 3; apply_run result "features" -> results line NEW ON THE ROAD. Older profiles, sandbox, run codes, tests and sims are unchanged. tests/suites/intro_features.gd.
- Round 36 (long fights, nothing changed): sim `rounds` now also prints battles of 11+ rounds, `draglog` prints each one's log. On the 2-star roads the long tail is one boss: Frostmere's final boss (Rime Matron, control deck, ~40 Nexus) runs 11-15 rounds (Frostmere bosses 24% 11+, Saltspire 4%). Nexus -25%, +1/+2 Power for both sides from round 8-9 and half her Rime Thralls each left those fights as long; reverted.
- Round 37 (onboarding): src/progression/stop_guide.gd: the map's TRAVEL card says what a non-battle stop does (StopPopupWhat; phones have no hover details) and, on the new-player unlock ladder, NEW TO YOU on a kind of stop never entered (profile seen_stops, recorded in AdventureScreens._enter_node; SaveTransfer PROFILE_LISTS). Sideways phones shrink the card's picture to 64 px so it still fits (stop_popup_check 0 failures in three layouts). tests/suites/stop_guide.gd.
- Round 38 (long fights, nothing changed): sim draglog prints each 11+ round fight's Nexus trail; the sim's enemy AI now gets the encounter's ai_weights as main does. Long Rime Matron fights are active (7% of rounds with no play or attack), not stalls; phase power, a lighter-frost deck and an enemy stall-breaker left them as long.
- Round 39 (Frostmere final boss): the Rime Matron hunts with frost beasts instead of walling with frostbite (enemy deck base:foe_rime_matron in content/base/decks/boss_decks.json, boss power base:boss_rime_hunt, phase base:phase_winter_hunt from tools/boss_phases.py, whose rows may now name no bosses: picked only by a node's enemy `phase`; Nexus 14 -> 11, aggressive). Whole roster Frostmere 94.8% won as before, boss fights 8.3 -> 6.9 rounds, 8+ rounds 49% -> 27%.

## UI pass toward 10, part 18 (2026-12-12)
- Sideways phones: the draft page keeps the run panel in its drawer and the reroll button sits in the footer beside the champion chip, so the draft cards are about 30% bigger (RewardScreens.show_draft). Card removal and the run end summary (show_end) also keep the run panel in the drawer there.
- Upgrade choices on phones drop the "Choose one version" line (the page prompt says it); heavy_upgrade no longer runs 4 px past a sideways phone (it did on main too).
- Play local on phones: the chosen RANDOM banner shows one line "?  RANDOM DECK" (the big "?" was cut by the 66 px banner).
- Checks: scroll_check 0 problems upright, sideways and PC on draft/upgrade/removal/reward/end pages and local_message; TEST_FILTER local, draft, reward_, end, xp 0 failures.
- Battle bar (UI pass 19): info chips (enemy effect, intent, trial, Din, Snares) that don't fit the bar fold into one "INFO n" chip whose tap/hover lists every text, after the enemy's name plate gives up to 90 px (BattleScreen._fold_info_chips, FOE_PLATE_LEAST). On an upright phone "ENEMY EFFECT: ..." showed as a cut-off "ENEMY". Sideways and PC bars are unchanged. Tests tests/suites/bar_chip_fold.gd.

## UI pass toward 10, part 20 (2026-12-12)
- Full scroll_check sweeps of every scenario: upright (1080x2400) and sideways (2400x1080) phones print 0 problems; the only WIDENED pages left upright are the studio, Packs and sandbox, which turn the phone sideways (main.SIDEWAYS_TOOLS).
- Tournament on an upright phone: the set-up rows wrap (HFlow, TournamentScreen._setup_row), entrants are one picker a row across the page, the hint and summary wrap (the page was 806 wide); the WINNER line sits on its own wrapping line over the buttons (725 wide). PC and sideways are unchanged.

## UI pass toward 10, part 21 (2026-12-12)
- Full PC sweep at a 1280x800 window: only Collection > Cards ran past it (128 px; 511 with the card details open, also on main). The results bar wraps on every layout now (HFlow), the details panel takes 31% of a page under 1100 px (36% above), and with the details open a group name longer than CardsScreen.GROUP_NAME_MAX (300 px) ends in "..." with the full name on hover. scroll_check 1280x800, sideways and upright phone: 0 problems; the upright and sideways sweeps of every scenario stay clean.

## UI pass toward 10, part 22 (2026-12-12)
- Empty back rows show faint card places (BattleTable._ghost_slots: outlines only, the size of main.BOARD_CARD, at least three on a narrow row), so a fresh battle reads as a board waiting for units instead of bare dark panes. Idle frame and table redraw measured level with main (battle_board_perf 1920x1080, two alternating pairs). Tests tests/suites/table_places.gd.
- Upright map: the road opens as wide as the page allows (auto_map_zoom up to 1.35 for "up" roads), and the zoom buttons sit bottom right beside the champion chip instead of over the road's names. tutorial_check, stop_popup_check, world_map_start_check and scroll_check upright: 0 failures/problems.

## UI pass toward 10, part 23 (2026-12-12)
- PC hand: held cards lie side by side with a 6 px gap while the table has the room (battle_board.HAND_PC_GAP); the fixed 116 px step hid half of every name once the 1080p hand grew to ~170 px cards. Phone hands keep their overlap. battle_fit_check 1280x800 and 1920x1080, drag_check and hand_drag_check: 0 failures.
- End-of-run page (xp_results): the PC rewards list is as tall as its lines up to the room left (XpResults.list_height); a fixed 170 px box cut the last line under a scroll bar above an empty third of the page.
- Settings: every section (LAYOUT, WINDOW, PERFORMANCE ...) sits on its own framed panel (SettingsScreen._section marks the heading, _group_sections moves the rows that follow into SettingsGroup_<name>); Gameplay splits BATTLES and ADVENTURES. scroll_check of every settings scenario on PC, sideways and upright: 0 problems.

## UI pass toward 10, part 24 (2026-12-12)
- End-of-run page on phones: the rewards list is as tall as its lines there too (XpResults.list_height takes the layout: PC, sideways, upright, where both columns stack above it); the tag column is 156 px so WEEKLY CACHE no longer pushes its text out of line. scroll_check xp_results PC, sideways and upright: 0 problems.
- Side lists (SideNav): an entry may carry `badge` (a count): drawn as a small gold disc at the row's right end (SideNav.Badge); the upright strips keep "(n new)" in the words. Collection's Cosmetics uses it ("COSMETICS (11 N..." was cut on phones).
- Battles > Runs says "1 power", not "1 powers".

## UI pass toward 10, part 25 (2026-12-12)
- Crowded upright hand: with seven cards on a 600 px page each card's name lay under the next ("CINI", "OATHB"). When the step is under HandPeek.SPINE_BELOW of a card's width, every card but the last carries a spine: a band down the right of the strip that shows, in its kind's colour, with the name reading upwards (HandPeek spine mode, battle_board._fill_hand). Tests tests/suites/hand_spines.gd; battle_fit_check and hand_drag_check upright: 0 failures.

## UI pass toward 10, part 26 (2026-12-12)
- Run viewer: the cards sit centred (FlowContainer alignment) on a deep-blue backdrop that falls to near black (RunViewerVeil, a 4x64 gradient texture), not flat black with every card against the left edge.
- Map under a panel: MapPan took presses and wheel turns anywhere inside its rect, also under the run viewer or another panel on a higher layer, so on a sideways phone a finger drag on the viewer's cards panned the map behind it and the deck never scrolled (also on main; scroll_check DRAG run_viewer). MapPan._inside now also asks `_covered`: the control on top must be the map's own, a page behind it or nothing. scroll_check run_viewer/map/map_crown on PC, sideways and upright, stop_popup_check, world_map_start_check, touch_check phone and tutorial_check upright: 0 problems/failures.

## UI pass toward 10, part 27 (2026-12-12)
- Battle choices (Conjure, Foresee, level-up paths, Gambit) on a grown PC table: the cards grow by the table's factor (HAND_CARD.x / 134) and sit on its centre line (choice_layout moves CHOICE_MID_Y by the grown CENTRE_Y); at 1080p they were 200 px cards on a table made for 1.35x. battle_fit_check 1920x1080 and scroll_check choice/combat: 0 failures/problems.
- Sideways phone choices sit a little higher and smaller (BattleScreen.PHONE_CHOICE_MID_Y 282, PHONE_CHOICE_K 0.9): at the PC's 382 they covered the top of the hand.
- Upright hand: three or four cards lie side by side like the PC hand (step card + HAND_PC_GAP while there is room); fuller hands get the name spines from HandPeek.SPINE_BELOW 0.85 (the name is centred, so a card two thirds visible already showed only its first letters). battle_fit_check, drag_check and hand_drag_check sideways and upright, scroll_check choice/combat/mulligan: 0 failures/problems.

## UI pass toward 10, part 28 (2026-12-12)
- One of a counted reward reads in the singular ("1 Nova crystal", "1 star crystal"): UITheme.counted, used by the quest reward lines and tooltips and the end-of-run REWARDS line (AdventureScreens._bundle_text). Tests tests/suites/counted_words.gd.

## UI pass toward 10, part 29 (2026-12-12)
- Event, healer and trader scenes: the story panel no longer repeats the painting that already fills the page behind it (PC drew the same scene twice); the backdrop shows brighter (SceneBackdrop.DIM 0.5 -> 0.72) with a soft shade towards the right where the panel stands on wide pages, and a thin gold line sits under the stop's name.
- Quests: "close to done" fills whole rows (QuestsScreen.near_count; 6 in 4 columns left half a row empty) and takes a third row on a PC window 1000+ tall (a quarter of a 1080p page was bare). scroll_check event/healer_stop/quests on PC, sideways and upright: 0 problems. Tests tests/suites/near_achievements.gd.
- Reward choices on a big PC page: cards, powers and relics may grow to 1.75x (RewardFeel.GROW_MAX, was 1.45; at 1080p a third of the height was spare) and a unit's item line grows with its card (up to 1.35x, PC only). scroll_check reward/power_reward/relic_reward/item_reward/midboss_reward at 1280x800, 1920x1080, sideways and upright: 0 problems; reward_tap_check touch phone 0 failures.

## UI pass toward 10, parts 30-31 (2026-12-12)
- Shop on a PC window 1000+ tall: the removal tray's cards are a quarter bigger (StopScreens.remove_card_size, REMOVE_GROW 1.25; the wares' room gives up the difference), so the tray no longer holds thumbnails over a bare strip of page. scroll_check shop heavy at 1280x800 and 1920x1080 and shop_check: 0 problems/failures.
- Battles > Runs: a run's open recap sits in two columns on a wide page (best plays with gold titles and every battle with a WON/LOST tag on the left; powers and relics as picture plates with their words on hover on the right; stacked on phones), and each row shows its adventure's picture fading in behind its right half (RunHistoryScreen.RowArt). scroll_check run_history at 1280x800, 1920x1080, sideways and upright: 0 problems.

## UI pass toward 10, part 32 (2026-12-12)
- Upright Quests: the Legend bar runs the panel's whole width under the level and Claim all (it was a 120 px stub beside five lines of wrapped words).
- Codex "See also": related cards, champions and bosses show as their cards (CodexScreen._related_card; 120x168, x1.25 on a wide PC page, 96x134 on phones; up to 8), and a tap opens that entry. Keywords, regions and powers stay as chips under them. Before, the detail page's lower third was a single row of name chips. scroll_check codex scenarios at 1280x800, 1920x1080, sideways and upright: 0 problems.

## UI pass toward 10, part 33 (2026-12-12)
- Champion page Starting Deck: the deck's mana curve under the cards (src/ui/mana_curve.gd: one bar a cost 0 to 7+, units gold and other cards blue, counts above, the cost in a mana gem; 200 px tall on PC, 130 on phones). Two rows of cards left the lower half of a big page bare. scroll_check champion_deck at 1280x800, 1920x1080, sideways and upright: 0 problems. Tests in tests/suites/starting_deck_view.gd.
- Upright Battles > Runs (pass 34): the run totals and Clear sit on a line of their own under the filters, and the champion picker is 150 wide there (the flow left "Abandoned" and "Clear" alone on two more lines).

## UI pass toward 10, parts 35-36 (2026-12-12)
- Champion page Relics: the signature and three slot boxes run across the whole section in one row when they fit (they ended ~190 px short at 1080p), and two a row otherwise (a sideways phone and a 1280x800 window had three and a lone fourth). RelicsTab.SLOT_ROOM_PAD/_PC. scroll_check champion_relics/relic_picker at 1280x800, 1920x1080, sideways and upright and relic_pick_check 1280x800 and touch phone: 0 problems/failures.
- Champion page Marks (pass 36): on a section 900+ wide (PC 1080p) each mark slot stands on its own panel, side by side, with its mark as a 230 px medallion over centred words and a centred button (two thin rows left three quarters of the page bare). Upright, long mark names wrap: the 6-star one widened the page to 658 (also on main). scroll_check champion_marks at 1280x800, 1920x1080, sideways and upright: 0 problems.

## UI pass toward 10, part 37 (2026-12-12)
- Champion page > Champion Level: rewards of one level share a tile with a big level badge (LevelTile<n> in grid
  LevelRewards), two tiles a row when the section is at least 760 wide on PC (MenuScreens.LEVEL_TWO_COLUMNS_W),
  one on phones; the first level not reached is lit and marked NEXT; a gold bar counts reward levels reached
  (LevelRewardsBar). Tests tests/suites/level_reward_tiles.gd; scroll_check level_rewards 0 problems in 4 layouts.

## UI pass toward 10, part 38 (2026-12-12)
- Battles > History on PC: the shown battles' record as six big number tiles under the filters (HistoryTiles:
  games, wins, losses, draws, average rounds, longest battle; HistoryScreen.show_tiles, the bar's summary line
  only on phones), battle pictures 80 px on PC windows 1000+ tall. scroll_check history 0 problems in 4 layouts.

## UI pass toward 10, part 39 (2026-12-12)
- Battles > Tournament bracket on PC: the rounds share the page width, each round's matches spread over the same
  height so a match sits level between the two that feed it, gold lines join them (TournamentScreen.BracketLines,
  redrawn when the columns sort), every deck shows its champion's picture (deck_champion) and long names wrap.
  Phones list the rounds one under the other, two matches a row (BracketList), so the final is no longer off
  to the side. scroll_check tournament_* 0 problems in 4 layouts; tests
  tests/suites/tournament_bracket_view.gd.

## UI pass toward 10, part 40 (2026-12-12)
- Settings > Power: preset buttons get a face (SettingsScreen._preset_face: coloured edge PRESET_TONES, the name as a
  heading, CHOSEN on the one in use, the description under it; PRESET_H 104). Upright phones stack each dial's name,
  words and steps at full width instead of a 140 px column beside the steps. scroll_check power_settings/settings
  0 problems in 4 layouts; tests tests/suites/power_preset_faces.gd.

## UI pass toward 10, part 41 (2026-12-12)
- Constellation on PC: the star details panel (380 wide on 1500+ pages) shows the star's picture big and centred
  (224 px thumbnail), its place ("1 STAR") over its name as a heading, a rule, the words at 15 px, and the cards the
  star brings as small cards to click open (CardRefs.cards; StarCards). Phones keep the compact panel.
  scroll_check constellation/astra_stars/champion_stars/champion_prestige 0 problems in 4 layouts; tests
  tests/suites/ui_passes_41_43.gd.

## UI pass toward 10, part 42 (2026-12-12)
- Experience page on PC: what the run paid shows as a row of currency tiles under the XP bar (XpResults.currency_tiles,
  _tile_row, XpRewardTiles: icon, +amount, name), and the REWARDS line leaves the list; list_height takes the
  tiles' room (TILE_ROW). Phones keep the line. scroll_check xp_results/adventure_end 0 problems in 4 layouts.

## UI pass toward 10, part 43 (2026-12-12)
- Draft on PC: when the page has room under the cards (RewardScreens.DRAFT_CURVE_ROOM from the page height), the
  deck so far shows as a mana curve in a panel (DraftDeckCurve, the ManaCurve of pass 33), so a pick can fill a
  gap. scroll_check draft 0 problems in 4 layouts; tests in tests/suites/ui_passes_41_43.gd.
- Part 44: upright phones get the currency tiles too (smaller, TILE_ROW_UPRIGHT). Part 45: sideways phones show
  them three a row under the XP in the left column (FLOW_TILE_W), so the rewards list there no longer scrolls.

## UI pass toward 10, part 46 (2026-12-12)
- Champion roster: portraits grow (up to 1.25x, MenuScreens.roster_tile from page_w) so each row ends at the panel's
  edge instead of leaving a strip on the right (upright phones had ~80 px empty). scroll_check champion_list/
  roster/champions/roster2 0 problems in 4 layouts; TEST_FILTER roster 0 failures.

## UI pass toward 10, part 47 (2026-12-12)
- Mastery ranks (engagement round 10, PR 387) on screen: the Champion Level section of a champion past the last level
  shows a violet `MasteryTile` above the level tiles (rank badge, `MasteryBar` of XP into the next rank, `MasteryPays`
  "Rank n pays ..."), instead of only a line in the heading. The experience page's XP bar fills Mastery ranks there
  (`XpResults.mastery_bar`: only the XP the run put past the cap moves it; RewardFeel.XpFill `badge_offset`, `up_word`
  "RANK UP!", `tint`), the count reads "MASTERY n - x / 2000" and "MASTERY n REACHED" shows under it. Was "MAX LEVEL" on
  a full gold bar. Tests tests/suites/mastery_ui.gd; scroll_check 0 problems at 1280x800, 1920x1080, sideways, upright.
  tests/suites/star_details_big.gd.

## Game feel toward 10, round 1 (2026-12-12)
- Measured with tools/feel_probe.gd (the real game in the scene tree, a bot plays your side at a set thinking time;
  waits, enemy gaps, moves that cut the animations, sounds that come before their blow, silent/still moves,
  frame cost). Baseline at 1x: 16-26 of ~42 moves cut the board's animations, 16 of 111 redraws sounded their first
  hit/death/Nexus blow 0.13-0.7 s early.
- Sounds land with their blows: main._sounds_from_changes collects the redraw's sounds (main.redraw_sounds) and
  BattleFx.play schedules each on the step it belongs to (BattleSounds.timed); with nothing animated they play at
  once (tests, effects off).
- A move made while the board still animates waits for it: main._hold_move holds it (one at a time), the board
  fast-forwards (BattleFx.set_hurry, Engine.time_scale x HURRY, shared with the hit-stop) for at most HOLD_MAX real
  seconds, then the move runs. A redraw with nothing new to animate keeps fx_end_ms (the enemy no longer moves
  early after a selection redraw). After: 1x cut 2 of 43 moves.
- A card you can't play says no: dragging it (aim_layer) or tapping it buzzes, shakes the card, floats the reason
  over it and flashes your mana when it is short (src/ui/refuse_fx.gd, battle_board.refuse_card). Look:
  tools/refuse_shot.gd.
- Every button answers a press: src/ui/press_feel.gd (hooked from main._sound_control) dips it to 0.95 and springs
  it back, and clicks when its press made no sound of its own (Sound.heard counter; meta "quiet" opts out).
- tools/ai_think_time.gd: the enemy AI thinks 0.2 ms a move at the default level (hard: 4 ms median, 46 ms worst),
  so enemy-move frames are the redraw, not the AI.
- Tests tests/suites/game_feel.gd.

## Game feel toward 10, round 2 (2026-12-12)
- Stutters (tools/feel_probe.gd verbose prints each frame over 50 ms with what was playing): the longest frame at 3x
  went 186 ms -> 78 ms, frames over 50 ms 11 -> 6.
- PaintedFx's code-made stand-ins (BUILTINS, drawn pixel by pixel: the splinters of every Nexus hit took 70 ms) are
  made once into their own cache (PaintedFx.built, never evicted, out of the paintings' budget) and on a worker thread
  when a battle starts (PaintedFx.warm from battle_screen._plan_fx), which also starts threaded loads of the everyday
  blows' paintings (WARM_EFFECTS, up to half the cache budget).
- Goals._snapshot(stats) only checks the quests the added stats can move: a battle's end checked every achievement of
  every champion twice (about 80 ms in the frame of the finishing blow).
- 1x pacing: the enemy waits for the move's main action plus READ_BEAT (main.fx_core_end_ms from
  BattleFx.core_duration, which leaves out TAIL_ANIMS: mana, keyword pops, settle...); what is left of those then
  plays fast before its move (main._ai_step, ai_hurried, BattleFx.set_hurry). Wait for your turn at 1x: median
  2.18 -> 1.99 s, 90th 4.49 -> 4.14 s. Probe prints the tail (median 0.2 s, 90th 0.5 s).

## Game feel toward 10, round 3 (2026-12-12)
- Taps that only pick (an attacker or blocker, a spell's target, a card to aim, a challenger, Select all, Clear) go
  through main.tap_refresh: they click at once (cards and units made no sound before) and, while the board still
  animates, it fast-forwards for at most REFRESH_HOLD (0.3 s real) before the redraw, which used to cut the
  animations (unit drops too, see below). A refused card buzzes at once
  and its plate shows after the redraw (refuse_card(i, sound)).
- tools/refuse_shot.gd takes `phone` (sideways 2400x1080 and upright 1080x2400 checked: the plate sits over the card).
- Screens crossfade: on a move to another screen the old page fades out over the arriving one (main._fade_out_page,
  LEAVE_TIME 0.18 s; a LeavingPage veil above screen_root with mouse/focus_behavior_recursive DISABLED and
  PROCESS_MODE_DISABLED) instead of vanishing while the new page rose from black. Same-screen redraws (battle moves)
  free the page at once as before. Only in the running game (main.crossfade_live, null = owns_window()), so tests
  and tools see the old behaviour; tools/monkey.gd skips nodes that can't process. Monkey 3 x 600 steps with it
  forced on: 0 errors.
- Unit drops (attack, block, back home) also go through tap_refresh: the unit waits where it fell while the board
  fast-forwards. While a tap redraw is held, the old widgets take no taps or drags (battle_board checks
  ui.refresh_held): a touch release on a dropped Challenger used to reach the still-living widget as a second tap.
  tools/drag_check.gd waits for a held redraw before its checks; drag_check mouse/touch/phone, hand_drag_check and
  touch_check all 0 failures.

## Game feel toward 10, rounds 5-7 (2026-12-12)
- Round turnovers: BattleFx.core_duration counts a "round" banner only until it has been read (ROUND_READ 1.1 s of
  its 1.7 s); the enemy moves READ_BEAT after that and the banner's fade is fast-forwarded with the board's tail.
  Probe at 1x (3 seeds): longest wait 5.7 -> 4.7 s, 90th 4.1 -> 4.0 s. tools/feel_probe.gd verbose lists waits over 3 s
  with every redraw since your move.
- Ideas from the UI thread: a long-press on a phone showed nothing until the hover card opened. A ring now fills round
  the finger (src/ui/press_ring.gd; TouchInput shows it after RING_DELAY 0.12 s on anything a long-press opens, fills
  it over the press time, pops it when the press fires and fades it when the finger moves, lifts or a second finger
  lands). tools/touch_check.gd checks it with a real finger and saves touch_ring.png.
- A first tap on a reward eases the others down and flashes the chosen one (RewardFeel.mark_pick, 0.16 s; it was an
  instant recolour). The map's stop cards ease in (AdventureFeel.ease_in: the enemy panel slides from the right, the
  upright sheet rises, the TRAVEL card grows from its foot, the veil fades in). A hub section that keeps its screen
  (Settings tabs, Battles sections) fades its content in beside the section list (MenuScreens.hub_key, HUB_FADE),
  as moves to another screen already crossfade. All skip reduced motion, effects off and tests (outside the tree).
  stop_popup_check (PC, phone), reward_tap_check and touch_check: 0 failures. Tests tests/suites/game_feel_moments.gd.
- Round 7, ideas from the engagement thread: a ranked foe's half of the VS intro gets an ELITE or BOSS stamp that
  slams down after the diamond (VsIntro.RANKS/Stamp, plan "rank" from the side's kind; the half jolts, land_3 thud).
  A boss turning into its second phase now sounds (BattleJuice.sound_times "phase": land_3 slam, vs_impact gong as the
  banner lands) and the music dips under it and swells back (MusicPlayer.duck on its own MusicDuck bus, so the
  crossfade tweens are untouched; battle_screen._duck_for_phase). A win by round 3 adds a SWIFT VICTORY feat
  ("Won in round n", BattleJuice.SWIFT_ROUND) to the result screen after FLAWLESS. The experience page's level line
  counts up with the bar (it showed the new level before the fill reached it), pops on each level crossed
  (XpFill.on_level), and the LEVEL/MASTERY REACHED lines land when the bar is full (XpFill.on_done).
- Round 8: a spell you play no longer pops onto the stack. It flies from where it left your hand to its stack place
  and grows to size (StackView.arrive set by battle_screen._build_overlays when the stack grows, StackView._fly_in,
  FLY 0.24 s, scaled by battle speed); an enemy spell stays hidden until its reveal has flown to it (BattleFx "reveal"
  now aims at StackView.card_for when there is no summoned unit), else it pops in. Found with the new frame recorder:
  `tools/feel_probe.gd -- frames=<dir> [phone]` saves a small picture of every battle frame and the redraws, and
  `python tools/frame_jumps.py <dir>` lists the redraws whose picture changed most (moments with no motion).
- Round 9: a battle redraw rebuilds the page, and the frame after it carried that time as one long step, so every
  animation the redraw started jumped ahead by it on its first frame (a stutter at the start of each move on slower
  phones). That frame now runs nearly frozen (BattleFx.absorb_hitch, HITCH_SCALE), so animations start from their
  first frame; the real time held back by it and by hit-stops (BattleFx.lost_ms) is added to main.fx_left and
  enemy_wait, so held moves and the enemy still wait for the real end (main._fx_cut clears both). Probe at 1x
  unchanged (wait median 2.01 s, cut 2 of 43), longest frame 78 -> 52 ms.
- Round 10: about a second after VICTORY opened, the units of the last fight were sent home by a full battle redraw
  (battle_board._end_fight_lane), which rebuilt the page under the result screen and made it fade out and back in.
  That redraw is skipped once the battle is over. The page crossfade no longer warns when a full-screen part moves
  into the leaving veil. tools/feel_probe.gd `adv [foe=n] [after=s]` plays an adventure battle (real crossfades on)
  and records on through the result to the reward page.
- The VS intro's halves swept in over the map fading out and the battle's opening hand, which showed in the gap
  between them for a third of a second. A dark veil now fades in behind them first (VsIntro.veil, VEIL_IN 0.15 s) and
  leaves with them.
- Keeping the opening hand made its panel vanish with the cards already in the hand. The kept cards now glide from
  the opening hand down to their places in the hand, a little apart (FlowFx._keep_into_hand, KEEP_GLIDE 0.34 s; main
  _mulligan_keep recorded by battle_board._on_confirm_mulligan beside the swapped cards' _mulligan_out). The feel
  probe waits for the VS intro to leave before it plays (a player's tap can't reach the opening hand under it).
- Round 11: the ROUND banner stayed up 2.6 s while the battle counted 1.7 s for it (ROUND_BANNER), so a move made
  after that cut it off at full strength. It now holds BattleFx.banner_hold() and fades by ROUND_BANNER (its fade-in
  also waits for its `at` now). The feel probe reports `overrun`: effects still showing strongly after the plan's
  end (about a quarter of redraws, median 0.3 s: Nexus hit bursts and numbers, stat numbers, marks). main.fx_left
  reports LINGER (0.3 s) while the newest effects layer still shows something (main._fx_layer_busy, at most
  LINGER_MAX past the plan), so held moves and the enemy fast-forward it first; the fight lane's return goes through
  tap_refresh for the same reason. Whatever a redraw still cuts no longer vanishes: battle_screen._drop_stale moves
  the old page's effects layer over the new page and fades it out (FX_FADE 0.15 s). Probe at 1x: wait median about
  0.1 s longer, cuts unchanged.
- Round 12 (redraw cost): every move redraws the battle page, and the frame after the redraw ran ~30 ms longer than
  an idle frame under xvfb (OpenGL). Cause: main._clear_screen called UITheme.trim_font_cache on every redraw, and a
  battle uses more letter sizes than its limit, so each move threw away every letter sheet and drew them all again
  (outlined numbers most of all). A battle now trims once, on its first draw (main.font_trim_due, keyed by
  battle_serial); other screens trim as before. Card backs clip their lattice lines exactly (CardWidget.clip_segment)
  instead of a 33-step search per line end, and Cosmetics keeps each slot's ids and default (every card asks for the
  card back's look). Redraw loop (combat scenario, 1920x1080, 2 runs each against main): refresh 18.4 -> 16.2 ms, the
  next frame 82 -> 65 ms against an idle 51 ms, so a move's hitch went from ~49 ms to ~30 ms. Most of what is left is
  building the hand's card widgets (~1 ms each, mostly engine node set-up). Tests tests/suites/redraw_cost.gd.
- Round 13 (idle frame): the round dial (pass_ring.gd), both deck piles (deck_stack.gd) and the centre line
  (centre_line.gd) drew themselves whole every frame for slow motions. Each now draws once in layers (PassRing.Layer:
  glow, rim, disc with orbit/cap/spin inside it, top; DeckStack.Glow; CentreLine.Beam in a clipping BeamBox) and
  each frame only scales, turns or fades them; a layer draws again on hover, resize or a new caption. The dial's
  caption is fitted to the disc's middle size, so its letters no longer change size as the disc breathes.
  tools/frame_check.gd (lavapipe Mobile renderer, 2400x1080 phone, combat): redraw/frame 4 -> 0; the frame time
  itself is level within noise there (a single run first showed 71 -> 63 ms; repeated pairs 71/70 vs 75/70 ms): the
  saving is the dial's script drawing, ~0.4 ms a frame in the profiler. Screenshots match main. Lavapipe frame
  times swing several ms between runs: compare alternating pairs, never one run each.
- Round 14 (taps while the board finishes): a tap that only picks (a spell to aim, an attacker, a blocker) holds its
  redraw up to REFRESH_HOLD while the animations hurry (round 3), and every tap or drag in that time was dropped, so a
  quick second tap did nothing. Now a second tap draws the waiting redraw at once (main.flush_held_refresh, held
  redraws carry a serial so the hold's own timer then finds nothing to do) and acts on the fresh board; a picked
  spell lights gold on the spot (battle_board._echo_pick) instead of after the hold. Drags that start inside the hold
  are still ignored (their widget is about to be replaced). tools/touch_check.gd crashes (signal 11) at its first
  screenshot under xvfb on main too.
- Round 15 (drags while the board finishes): dragging a second unit straight after dropping the first into the lane
  (or a hand card straight after a picking tap) did nothing for up to REFRESH_HOLD. Now, once the pointer moves
  UNIT_DRAG_START from a press made during the hold, the held redraw is drawn at once, the old widget lets go
  (disabled + hidden, so no click) and the press is handed to the same unit or card on the new board
  (battle_board._hand_press_over); main._input feeds it the pointer until the release (battle_board.feed_handed),
  since the GUI cannot move a held press to another control. Also fixed a touch regression from round 14: the release
  that ended a unit drop reached the card's button as a click, which now acts during a hold, so a unit dropped into
  the lane toggled straight back out (drag_check touch failed its Challenger checks on main); a click in the same
  frame as a drop is ignored (battle_board._drop_click). Check: `tools/hold_drag_check.gd -- [mouse|touch] [WxH] [phone]`
  (0 failures PC, phone sideways and upright); drag_check and hand_drag_check 0 failures; tests/suites/held_drags.gd.
- Round 16 (the wait after you act): rebuilding the hand cards on every redraw costs nothing measurable (next
  frame with 6 cards 55 ms vs 58 ms with none, xvfb), so the hand stays rebuilt. The feel probe showed 16 of 28 of
  your moves waiting for the board (median 1.1 s of animation left; at HURRY 3 about 0.37 s real). Your own moves
  and picks now fast-forward at MOVE_HURRY 4.5 (about 0.24 s; the enemy's tails keep HURRY 3), and a second press
  while a move waits plays the waiting move at once (it was ignored; the second press itself is dropped, it was aimed
  at the old board). Held moves carry a serial so their timer finds nothing left. Probe 1x: cut 2 -> 0 of 28,
  frame times level with main.
- Round 17 (enemy passes, after the engagement thread's note on slow early rounds): when the enemy can do nothing
  but pass (main.enemy_can_only_pass: no card it can play, no attack, no Signature Move, no choice), the pass no
  longer waits the READ_BEAT after the last move's main action nor for the after-touches to fast-forward
  (main._ai_early_pass / _ai_pass; the AI still chooses when it moves). Probe 1x, those passes: 0.98 -> 0.65 s,
  2.19 -> 1.84 s at a round start (the banner is still read), 1.62 -> 1.28 s. Tried first: making the AI's choice
  0.1 s after every redraw so chosen passes went early too; that put the AI's cost (115 ms on a battle's first choice)
  in the middle of the animations, so it was dropped. The probe's verbose enemy-gap line now names the round and the
  moves before it.
- Round 18 (phone haptics): the phone only buzzed when a long-press opened card details. Now every battle screen
  shake (heavy landings, big blows, Nexus hits, level-ups, the finishing blow) also buzzes, 10-55 ms and stronger for
  a bigger shake (src/ui/haptics.gd, called from BattleFx._quake, so it also works with Screen shake off). It is under
  the existing Settings > Controls "Vibrate"; never on PC; buzzes closer than 90 ms merge and none play while the
  board fast-forwards. Also checked 2x/3x with the probe after rounds 14-17: no cut animations (waits median 1.05 s /
  0.74 s). A spell cast costs about 50 ms more than a plain redraw on the software renderer (every cast, not a one-off);
  left alone. The probe's verbose mode names the moves behind frames over 100 ms.
- Round 19 (numbers that finish): a buff's stat plate (Juice.stat_burst) read for 1.85 s but the plan counted a
  buff as 0.5 s, and a Nexus hit's number and burst (~0.8 s) as 0.5 s, so the next move's redraw cut them at full
  strength (1x probe: 9 of 70 redraws cut, up to 0.63 s past the plan). The plan now counts the plate until it starts
  to fade (Juice.STAT_SHOWN; STAT_HOLD 0.9 -> 0.6) and a Nexus number for BattleFx.NEXUS_READ 0.8; core_duration keeps
  the old counts, so the enemy moves just as soon and the rest fast-forwards as an after-touch. After: 3 cuts, longest
  0.12 s; waits and battle length unchanged (median 2.11 s, 42.9 s); 3x clean. The probe now names inner classes by
  their first real variable (it printed "Built-in script"). Tests tests/suites/feel_reads.gd.

## UI pass toward 10, part 48 (2026-12-12)
- Two lines of words beside a button wrapped one letter a line down the page (no width in their HBox): Settings >
  Sound's credits line and the Tutorial page's "Start over" note. They now take the row's width.
- tools/scroll_check.gd reports such a label (wrapping, under 12 px wide, on screen) as "squeezed"; before, a 1 px
  wide label counted as scrolled out of its list and was skipped.
- Tutorial page: the lessons sit three a row when the page has room (LESSON_W_MIN 480), the guided adventure panel
  spans the same width.
- Battle prompt: the enemy's last move reads as words (main.said_line: "Enemy passed", "Enemy played X"; other lines
  keep "Enemy: ", your own seat "You"), not the raw log line "Enemy: P1: passed".
- Shop on PC: every ware column stands at the bottom of the shelf (ALIGNMENT_END), so the prices sit on one line;
  plain cards hung at the top while item and upgrade wares sat lower. Tests tests/suites/ui_pass_48.gd.

## UI pass toward 10, part 49 (2026-12-12)
- PC reward cards: the item a unit arrives with sits on a dark plate edged in its rarity colour (`RewardItemPlate`),
  12 px under the card, so its words read over any painted background and no longer touch the card's stat gems.
  Phones keep the plain name line. scroll_check of every reward page 0 problems at 1280x800 and 1920x1080.

## UI pass toward 10, part 50 (2026-12-12)
- Cosmetics: tiles share out the row (CosmeticsScreen.fit_tile: as many 196 px tiles as fit, then widened to fill);
  upright phones showed two 196 px tiles and a third of the row empty, PC a part-empty last column.
- Upright support champion reward: the columns (one a row) take the page's width instead of 330 px in the middle.
- Tried: sideways reward cards bigger by trimming SIDEWAYS_PHONE_REST; scroll_check showed ~17 px OVER, reverted.
  Tests tests/suites/ui_pass_50.gd; scroll_check 0 problems in 4 layouts for cosmetics and support pages.
- Part 51: the Pets page's tiles fill the row the same way (PetsScreen.fit_tile; the parts inside a tile keep to its
  padding), and an upright phone's relic slot boxes (one a row) take the section's width instead of half of it.

## UI pass toward 10, part 52 (2026-12-12)
- Weekly Cache (Collection > Weekly Cache, src/ui/cache_screen.gd): was a progress bar and "[x] Tier n (p embers): ..."
  text lines. Now a "this week" panel (big ember count, time until it seals, CacheTrack: a bar with a numbered stop per
  tier, lit when reached), tier tiles in a grid (CacheTier<i>, tier_columns: 3 a row on PC, 2 upright; reward lines
  with StatIcons, REACHED / NEXT marks, the next tier rimmed in ember orange), sealed caches as panels above it with
  icon counts and Open (Open<i> as before), and how embers are earned as chips. Singular "1 star crystal".
- Treasure Vault (Collection > Treasures, TreasureUI.show_vault): was one thin row per treasure with the middle of the
  page empty. Now a LazyList.grid of treasure tiles (Treasure_<id>, TreasureUI.vault_cell fills the row): the card,
  ten level pips (LevelPips), region and playstyle, and the Level up button (UpgradeTreasure_<id> as before).
- New screenshot scenarios treasure_vault and weekly_cache. Tests tests/suites/ui_pass_52.gd; scroll_check 0
  problems in 4 layouts for both pages.

## UI pass toward 10, part 53 (2026-12-12)
- Battles > Tournament set-up: the entrants are deck tiles (TournamentEntrants grid, Entrant<k> / EntrantYou: the
  deck's champion picture on a DeckBanner strip with "#n" or "YOU" and the deck name, the drop-down under it), as many
  a row as fit (TournamentScreen.entrant_columns: eight decks four a row on PC, two upright). The set-up uses the whole
  page (the bracket view stays in the centred column) and scrolls above the Start row on PC too.
- Battles > Simulation: each side opens with its deck's picture strip (SimSide<s>: "SIDE n" and the deck name on the
  champion's art; "EVERY DECK" for All decks), redrawn when the deck changes.
- New screenshot scenario tournament_setup8; scroll_check SCENARIOS gained treasure_vault, weekly_cache and it.
  Tests tests/suites/ui_pass_53.gd; scroll_check 0 problems in 4 layouts.

## UI pass toward 10, part 54 (2026-12-12)
- Phones: MenuScreens.centred_column (Battles > History, Runs, a tournament's bracket) takes the whole page width
  instead of a 68% column (sideways History rows wrapped to four lines with empty margins both sides).
- History and Runs: Clear is a small chip beside the filter chips (a full-size button sat alone on its own line
  upright).
  Tests tests/suites/ui_pass_54.gd; scroll_check 0 problems sideways and upright (history, run_history, tournament
  bracket and round robin, replay).

## UI pass toward 10, part 55 (2026-12-12, from the game feel and engagement threads' reviews)
- Stop preview: a "StopStakes" row of chips under the stop's name says what is at stake before you pick a route:
  TOUGHER FIGHT for elites, BOSS FIGHT for bosses, then each thing a win pays from the stop's reward chain (gold,
  Power (rare+), Relic, Card, Item, Support champion) and an Oath where one may be sworn (AdventureFeel.stakes, pure).
  The preview's plain "Reward: ..." line is left out (node_details drawn).
- Champion page level line (MenuScreens._level_line, both the page and its side column): past the last level the bar
  fills toward the next Mastery rank in violet with "MASTERY n" under it (was a full gold "Max level" bar).
- A tap on a card you can't afford: the prompt says "Troll costs 5. You have 2." (RefuseFx.prompt) instead of
  repeating the NOT ENOUGH MANA plate. tests/suites/game_feel.gd's check follows the new words.
- New scenario map_preview_elite. Tests tests/suites/ui_pass_55.gd; scroll_check 0 problems in 4 layouts.

## UI pass toward 10, parts 56-57 (2026-12-12, from the engagement thread's review)
- Results page (XpResults.show): each reward row has an icon by its tag (XpResults.TAG_ICONS / tag_icon) and an
  UNLOCKED row sits on a gold "XpMoment" plate (XpResults.moment). The WEEKLY CACHE line says ", N more to tier T"
  when the run reached no new tier (AdventureScreens.result_lines).
- Home NEXT UP panel (src/ui/next_goals.gd; plan() pure, draw()): quest rewards ready to claim, the quest nearest done
  (daily/weekly), the champion's XP to the next level or Mastery rank (NextGoals.champion_of: the saved run's
  champion, else last_champion) and the Weekly Cache's next tier; rows are buttons (NextGoal_<key>) to Quests, the
  champion page and the cache. Bottom right of the picture panel on PC (4 rows from 900 px high, else 3) and sideways
  phones (first row only, under the card fan), top of the panel upright (3 rows); it waits while a corner notice
  (update, art/music offer, tutorial offer) shows (MenuScreens._next_goals).
- Tests tests/suites/ui_pass_56.gd; scroll_check menu/menu_fresh/xp_results/adventure_end 0 problems in 4 layouts.

## UI pass toward 10, part 58 (2026-12-12)
- Codex list rows (CodexScreen._fill_list): the entry's picture fades in over the right 46% of its row (inner class
  CodexScreen.RowArt, vertex alphas so it sits on any row colour; CodexScreen.row_art_file per kind: cards,
  champions, bosses, relics, powers; keywords/regions keep their icons). A row asks for its picture
  (CardWidget.texture_for, 224 tier) only once it is inside the list's scroll view; the scroll bar redraws the rows.
  screen_sweep codex open time level with main. Tests tests/suites/ui_pass_58.gd.

## UI pass toward 10, part 59 (2026-12-12, with engagement round 12's unlock ladder)
- Champions in Progression.new_champions() wear a gold NEW ribbon top left on their portrait (ChampionPortrait.is_new,
  set by menus.prestige_portrait, so every roster and picker shows it) and count on the home rail's Champions badge;
  opening the champion page clears it (MenuScreens.show_champions -> seen_champion).
- XpResults.TAG_ICONS gains ALMOST (engagement round 15). New scenario champion_list_new. Tests
  tests/suites/ui_pass_59.gd; scroll_check champion_list_new/menu 0 problems in 4 layouts.

## UI pass toward 10, part 60 (2026-12-12, with engagement round 16)
- NEXT UP on home reads Progression.next_goals(champ) (engagement PR 405): claimable rewards first, then your
  champion's next star or prestige step (gold, opens the constellation), its level line ("Veyra  -  400 XP to
  Mastery 9"), quests, then the next unlock (opens the world map) and the Weekly Cache. The champion is the run's,
  else the saved run's, else the last played (NextGoals.champion_of). Tests in tests/suites/ui_pass_59.gd;
  scroll_check menu/menu_fresh 0 problems in 4 layouts.

## UI pass toward 10, part 61 (2026-12-12)
- Sideways phone rewards: the title bar names the choice ("Choose a card", RewardTitle stays but hides) and the gold
  sits on the prompt's line (RewardPromptRow, only when both fit one line), so the cards get the 30-56 px back
  (RewardScreens.SIDEWAYS_TITLE_ROOM): card rewards ~25% bigger. scroll_check every reward scenario (plain and heavy)
  0 problems at 2400x1080, 1920x1080 and 1080x2400 phone.
- Settings > Gameplay: "Enemy turns" gets a hint; "Sandbox replay pace" is now "Replay speed" with a hint naming the
  Sandbox's Replay button.

## UI pass toward 10, part 62 (2026-12-12)
- Story event and trader choices show what they pay and cost as small icons at their right end (src/ui/option_icons.gd:
  kinds_for reads the outcome words, heart/heal/coin/power/relic/item/sword/unit/card/reroll/revive/shard/gem/star,
  at most three; OptionIcons.add keeps the option's words clear of them). Tests tests/suites/ui_pass_62.gd;
  scroll_check event/trader/healer 0 problems in 4 layouts.

## UI pass toward 10, part 63 (2026-12-12)
- PC star details (ConstellationScreen big_details): the price shows as currency chips by the title (StarPrice;
  CURRENCY_ICONS) or a gold LIT seal once bought, the words drop the repeated "Power: <name> -" and the Cost/state
  lines (_star_text `chips`), and on windows 900+ tall the champion's six stars sit as a short ladder at the foot
  (StarLadder, the one shown picked out). Phones keep the old words. Tests tests/suites/ui_pass_63.gd; scroll_check
  constellation/astra_stars 0 problems in 4 layouts.
- Part 64: phones get the same price chips / LIT seal under the star's name and the words without the repeated
  "Power: <name> -" or Cost line (the panel ended in a lone UNLOCKED); the Unlock button stays. scroll_check
  constellation/astra_stars 0 problems at 2400x1080, 1080x2400 phone and 1280x800.

## UI pass toward 10, part 65 (2026-12-12)
- PC adventure map: AdventureScreens.auto_map_zoom gives the road MAP_SHARE_PC (0.95, was 0.78) of the room between
  the bars, so a 1080p map opens ~22% bigger (the lower third was empty and stop names drew at 9 px); phones keep 0.78.
  A zoom the player chose still wins (main.map_zoom). Checks: stop_popup_check 1920x1080/1280x800, tutorial_check and
  adventure_start_check 1920x1080 0 failures; scroll_check map scenarios 0 problems; tests/suites/ui_pass_65.gd.

## UI pass toward 10, part 66 (2026-12-12)
- Battle stop panel (AdventureFeel.stop_preview): "CARDS THEY PLAY" shows four of the enemy's cards under the details
  (AdventureFeel.key_cards: champions first, then most copies, then the costlier; StopEnemyCards, each opens full size).
  The panel's lower half was empty glass on PC. Tests tests/suites/ui_pass_66.gd; scroll_check map_preview_elite 0
  problems in 4 layouts.

## UI pass toward 10, part 67 (2026-12-12)
- Run results page (AdventureScreens.show_end: the guided tutorial's last page and a finished run reloaded): the run
  panel goes in its drawer on PC too, the stat tiles share even rows (ResultsStatGrid, stat_columns: up to six in one
  row, two rows past that, upright three) with an icon beside each number (STAT_ICONS), and reward/best-play/power
  chips fill their lines (_results_flow; upright one chip a row). A finished run's PC page puts its DECK & POWERS
  button in the footer (drawer_in_footer), so the bar keeps room for all six chips (title_bar_fits huge numbers).
  On PC the tiles were 138 px boxes from the left
  and the page ran in a narrow column beside the run panel. Tests tests/suites/ui_pass_67.gd; scroll_check
  adventure_end + heavy_won/lost 0 problems in 4 layouts; tutorial_check 1920x1080 0 failures.

## UI pass toward 10, part 68 (2026-12-12)
- Sandbox Battle lab: the board and hand zones show their free places as faint card outlines (SandboxScreen.ZoneSlot,
  ghost_count: up to ZONE_PLACES 6 with the cards; the first shows a +, gold while the zone is being filled; a click
  aims the picker there) instead of a box saying "Empty". Tests tests/suites/ui_pass_68.gd; scroll_check
  sandbox_setup 0 problems in 4 layouts.

## UI pass toward 10, part 69 (2026-12-12)
- Upright phone section strips (SideNav._strip for hubs and the adventure options, the upright champion page's
  ChampionNav) are even tab bars: SideNav.strip_tab centres the words, closes their letters up a step, lets the tabs
  of each line share its width and marks the open one with a gold line under it instead of the column's left bar.
  The adventure options' five tabs now fit one line (Options sat alone on a second). Tests
  tests/suites/ui_pass_69.gd; upright scroll_check of 31 hub/champion/settings pages 0 problems.

## UI pass toward 10, part 70 (2026-12-12)
- Upright phone opening hand (BattleBoard._fill_hand): four or more cards lie two a row inside the table
  (mulligan_grid; upright_grid_card sizes them to the table's height, UPRIGHT_MULLIGAN_CARD 164x230 at most), the
  heading inside the table's top edge, SWAP under each card and "You attack first" just under the table. Four side
  by side overlapped at 140 px and cut each card's right edge. Tests tests/suites/ui_pass_70.gd; battle_fit_check
  upright/sideways/PC and tutorial_check 1080x2400 touch phone 0 failures.

## UI pass toward 10, part 71 (2026-12-12)
- World map places (WorldMapView.Pin): the progress under a place's name is a small dark pill filled in gold as far
  as the place is done (Pin.progress_part), light text, gold when complete. A bare "0/10" in thin gold was hard to
  read over the painting. Tests tests/suites/ui_pass_71.gd; scroll_check world_map/adventures 0 problems in 4
  layouts; world_map_start_check 1920x1080 0 failures.

## UI pass toward 10, part 72 (2026-12-12)
- Upright item rewards (AdventureScreens._item_offer_plate): each choice is a row with its card on the left and the
  item on a plate filling the rest of the row (picture, "RARE ITEM", name in its rarity's colour, words in full
  colour; rarity rim on the left). The words had a 200 px column and a third of the row stood empty. A see-through
  button over the plate (ItemPlateTap) chooses like a tap on the card. Sideways phones and PC are unchanged. Tests
  tests/suites/ui_pass_72.gd; scroll_check item_reward/midboss_reward heavy 0 problems in 4 layouts; reward_tap_check
  upright 0 failures.

## UI pass toward 10, part 73 (2026-12-12)
- Upright power and relic rewards (RewardFeel.PowerMedallion `wide`): one wide medallion a row, the picture disc at
  the left and the rarity, name and words beside it (words 16, fitted down to 9 as before; RewardScreens
  WIDE_MEDALLION_W/H). Two small medallions a row had 11-13 px words under each disc. Reveal and pick marks are
  unchanged; sideways phones and PC keep the round medallions. Tests tests/suites/ui_pass_73.gd; scroll_check
  power/relic/card rewards heavy upright 0 problems; tutorial_check 1080x2400 touch phone 0 failures.

## UI pass toward 10, part 74 (2026-12-12)
- A 16:9 phone held upright (1080x1920; a whole-game scroll_check there found three pages). Home: the card fan sits in
  the band between NEXT UP and the words under it (MenuScreens.CardFan.keep_clear, measured after layout; NEXT UP
  covered the top of the fan). Card rewards two a row count each row's item line (RewardScreens.UPRIGHT_ITEM_LINE:
  the grid's size is unknown before layout, so the fit could not see it; 35 px past the page). Upgrades with two
  versions are one panel per card: the card at the left and a tappable plate per version beside it
  (AdventureScreens._upgrade_rows, compact _item_plate; three choices ran 112 px past the page as stamp-sized cards).
  Tests tests/suites/ui_pass_74.gd; scroll_check heavy + rewards + menu at 1080x1920 and 1080x2400: 0 problems.

## UI pass toward 10, part 75, and the end of the UI rounds (2026-12-12)
- tools/monkey.gd takes `upright` (800x1778, touch, phone layout held upright). Upright seeds found "Lambda capture
  at index 1 was freed" in battles: the card reveal's fly-home callback (BattleFx._show_reveal) and the heavy-card
  waves (BattleFx reveal, CardWeight.heavy_cast) captured the unit widget / fx layer, which a redraw (Skip, Undo, a
  quick answer) can free first. They hold them through weakref now. Seeds 11, 12, 16 upright: 0 errors (12 and 16 had
  1-14 before).
- 12 Dec 22:59 UTC Thomas set the goal to 9.5 in every area and called the UI work done after it. Scores at the end:
  PC 9.5/9.5, phone sideways 9.5/9.5, phone upright 9.5/9.5 (usability/style; from 7/8, 6.5/7.5, 5/6.5 on 11 Dec).
  75 passes, PRs 349-427. Fit sweeps (scroll_check heavy) are clean at 1920x1080, 1280x800, 1366x768, 2560x1080,
  2400x1080 and 1920x1080 phone, 1080x2400 and 1080x1920 upright, 2000x1200 tablet. Ideas not done: lane unfold
  animation, PC empty-lane hints, studio/packs/sandbox stay PC-sized tools (phones turn sideways there).

## Release 2.6.7 (2026-12-13)
- main.VERSION and project.godot config/version 2.6.7, notes in docs/releases/2.6.7.md (with the SYSTEM_REQUIREMENTS.md "For release notes" block). Holds PRs 349-449: UI passes 1-75 (PC, sideways and upright phones, scored 9.5 everywhere), gameplay engagement rounds 1-39 (enemy rules 8-16, unlock ladder, healer blessing/Train, shop showpiece, feats in reach, stop guide, Rime Matron rework) and game feel rounds 1-19. Thomas approved it on 12 Dec 22:59 UTC, to ship once engagement reached 9.5.

## Game feel to 10, round 20 (2026-12-18)
Thomas asked again for game feel (and every section's UX) at 10. Battles measured clean (tools/feel_probe.gd 1x: no
cut moves, no early sounds, wait median 2.0 s), so this round went after the moments outside the battle and the pops
the frame recorder still finds.
- Menus answer the first tap at once: src/ui/script_warmup.gd compiles the screens a player opens next (world map,
  adventure setup, battle screen and board, modes, constellation, relics, quests, stop and reward pages, settings,
  cards, cosmetics, pets, Codex) on a worker thread a moment after the home menu shows (real game only,
  main.warmup_live). main._content_w lives in main again (the home menu compiled the whole battle screen for it), and
  AdventureRun.node_effect_pool keeps each stop type's pool. tools/screen_sweep.gd `warm`: Play 374 -> 58 ms, a
  champion page 255 -> 90 ms, start a run 440 -> 290 ms (cloud PC, headless).
- Landmarks sit in a slot like units, so they glide with their row (BattleFx.slide_landmarks) instead of popping, and
  a new landmark lands by its cost like a summoned unit (BattleFx._land_new_landmarks): yours from the hand card,
  an enemy's when its reveal flies to it (it used to sit on top of a unit through the whole reveal). The game waits
  for the landing (BattleFx.landmarks_end). Tests tests/suites/menu_snappy.gd.

## Code refactor and docs refresh (2026-12-18)
Thomas asked for a refactor of every area (no behaviour change) and for the old documents to be brought up to date.
- Content validator in three layers (PR 451): src/content/validator_rules.gd (state, errors, ids, references,
  abilities, effects, conditions, values) <- validator_adventure.gd (encounters, foes, adventures, stops, events,
  traders, rewards, music, curses, duos) <- validator.gd (validate(), cards, champions, items, powers, decks,
  constellations, Marks, relic sets, journeys). Functions moved word for word; a lower layer never calls a higher
  one. Checked by running old and new side by side on 58,392 validations (every loaded entry plus mutated copies):
  0 differences. ContentCache.LOADER_SCRIPTS lists the new files.
- Docs refreshed against 2.6.7: README (counts, modes, build, docs table), ROADMAP (phase status, ranked next list,
  code health), COVERAGE (by brief section), ARCHITECTURE (folder table), KNOWN_ISSUES (new "Open now" top section;
  the 0.3-0.30 list kept as early notes with fixed items removed), GAME_RULES, MODDING_GUIDE, TEST_REPORT (latest
  full run: 63,704 checks, 1,994 tests, 0 failures). Stale PRs #55 and #97 closed (their files were already on main).

## UX round 1 toward 10 (2026-12-18)
Thomas asked for every section raised to a 10, on PC and phone. A fresh sweep of 120 screens in three layouts
(tools/scroll_check.gd shots=, PC 1280x800, sideways 2400x1080 phone, upright 1080x2400 phone) found:
- The full card view (CardZoom) stayed open over every later page (upright Collection > Cards opens cards in it):
  main._clear_screen now closes it when another screen opens (meta "screen"); a battle's own redraws keep it.
- A menu page message (`ui.message`) followed the player to every later menu page: once a page header has shown it
  (main.message_shown_on), the next screen clears it; a message set for the page about to open still waits for it.
  Upright phones show it under the title bar (beside it, it squeezed BATTLES to "BAT").
- End-of-run page (xp_results.gd): the reward list's guessed height could run under the buttons on a sideways phone;
  XpResults._trim_list gives back what the columns ask for past their box after layout.
- Unlock and NEXT lines name several adventures once: "2 adventures (A, B)", "5 Nightmares (A, B, ...)"
  (AdventureScreens.adventure_group), not "the adventure" / "Nightmare:" before every name.
- Defeat page: the painting fills the page and the choice sits in the side panel, the run panel in the drawer (the run
  panel's long power list took half the page); "N battles won on this road so far." when N > 0.
- Support champion choice on PC: the champion picture over each column whenever the page has the height
  (reward_room - SUPPORT_REST_H), not only on 1500+ wide pages. Sideways phones have no room (tried).
- Upright constellation: details panel 390 tall (UPRIGHT_DETAIL_H; a locked star's words were squeezed), and the
  champion's name under the picture shrinks to fit between the 1 and 6 star (StarChart layout "name_room").
- Champion Overview's third box says it is about prestige ("2 / 6 STARS - Prestige at six stars", "READY", tier).
- Battles: no champion speech bubble under the result panel; no ROUND label under the opening hand.
- tests/suites/ui_pass_56.gd test_next_up_plan failed when run alone (the new profile's NEW HERE? offer holds the
  corner): it marks the tutorial as offered first.
Tests: tests/suites/ux_round_1.gd.

## Progression split (2026-12-18)
- src/progression/progression.gd (1,569 lines) is now three layers with every function moved word for word:
  progression_core.gd (profile, champion records, currencies, constellations, prestige, unlocks, duplicates) <-
  progression_rewards.gd (champion XP and level rewards, Mastery, start bonuses, relics, relic ranks, Treasure Vault,
  signature slot, saved relic builds) <- progression.gd (adventure results, reward slots, champion test bench). A sorted
  line diff against the old file shows only the new section headers. No behaviour change; TEST_FILTER progress,
  prestige, relic, treasure, bench, mastery and journey pass.

## Half-played battles after updates (2026-12-18)
Thomas picked item 3 of the 18 Dec improvement list. A saved battle is its seed plus its moves; when an update changed
anything the battle used, the moves no longer fitted and it started again from turn 1 (every release since 0.50).
- src/save/battle_freeze.gd: when an adventure battle starts, run.state["combat"] keeps its set-up ("config", what
  AdventureRun.encounter_config gave, in save-file form) and every content entry that set-up reaches ("content":
  cards, items, powers, relics, keywords, decks, followed through each entry's own ids: level-up forms, made cards,
  transforms). About 12 kB a battle (a run save of 28 kB). encounter_config returns the kept set-up while the battle
  is on, so undo and match records use it too.
- main.start_run_battle: kept content that still matches today's is used as it is. When any entry differs, the battle
  plays on BattleFreeze.battle_db (the card database with the battle's entries laid over, derived cards rebuilt from
  them) and main.db is that copy while the battle is on screen (main.live_db holds the real one; _clear_screen puts it
  back for any other screen). A move that still does not fit restarts the battle on today's content, kept again.
- Imported saves (Settings > Saves) never bring kept content: those battles replay on the game's own content.
- Checked with real saves: 15 battles saved in 2.6.6 and 14 in this version carry on unchanged; 12 saved in 2.4 (with
  this change on top) resumed on today's content: before, 9 played differently and 3 restarted; now 11 carry on exactly
  and one restarts (an engine change, KNOWN_ISSUES). Tests tests/suites/battle_freeze.gd.

## Game feel to 10, round 21 (2026-12-18)
Cold first moments: things that happened for the first time stalled their frame.
- Painted battle effects made every layer when the move was planned, so a level-up 0.6 s into a move read its four
  paintings (~40 ms) in the frame the move began. Layers that start PaintedFx.LATE_LOAD (0.15 s) or later now load
  on a loader thread and are made halfway to their start (PaintedFx._prepare / _spawn_later). Battle start makes all
  seven code-made stand-ins on workers (one made on the main thread took ~13 ms mid-move) and warms the round
  banner's and the mana refill's paintings first; main._exit_tree waits for the workers (PaintedFx.finish_tasks).
- The deck piles' seeded-card index (SeededCards.of, ~190 ms on the cloud PC, a phone several times that) was built
  as the first battle opened: it is saved under user://seeded_cache by db.content_key like the Codex index.
- The Codex prep 4 s after the menu compiled codex_screen.gd on the main thread (~110 ms) when the script warm-up
  had not reached it yet: it waits for the warm-up now (MenuScreens._warm_codex_now).
- Menu pages redid work on every visit: CardLibrary keeps region_names/set_ids, Codex keeps facets per kind, and
  Cosmetics.unseen/owned_count (every hub page's NEW count) run in one Goals.batch, which now also counts
  champions_unlocked once. Card library repeat open 144 -> 118 ms, quests 94 -> 84 ms (cloud PC, headless).
- Left: the first move of the first battle still takes one ~120 ms frame on the cloud PC (new letters and widgets
  drawn for the first time, nothing loaded from disk). Tests tests/suites/cold_stalls.gd.

## UX round 2 toward 10 (2026-12-18)
- Battle result panel (TableMoments.ResultScreen): the veil is darkest from the crest down to under the buttons (was
  darkest around their midpoint, so units showed through behind AGAIN / MAIN MENU on sideways phones); no ROUND label
  on the centre line once the battle is over (it showed through the panel).
- Big numbers read with thousands marks: UITheme.amount (50024 -> "50,024") on the constellation currency chips, the
  champion page fragments chip and the end-of-run reward tiles.
- Battles > History rows no longer repeat the two names in the facts line (HistoryScreen.same_words: a Play local
  game's name is the title again).
- The full card view belongs to a page, not only a screen: main.zoom_page() adds the Collection cards tab, so a view
  opened in the card library closes on the Deckbuilder tab (both are screen "cards"; the upright sweep showed it).
- Quests: "Featured Champion: <name>" shows as "Featured: <name>" (QuestsScreen.short_name; it took four lines in a
  sideways phone column).
Tests: tests/suites/ux_round_2.gd.

## Enemy AI round 1: Normal judges its attacks, open mana, blocks (2026-12-18)
- Thomas (18 Dec): "improve the AI across the board". Measured first: a bench of the AI against a frozen copy of
  itself (current rules, every bundled champion's starting deck, seats swapped) showed where Hard's edge over Normal
  comes from. Hard beat Normal 62.8%; with only its block look-ahead or only its answer look-ahead it beat Normal
  52.5% and 51.1% (noise), with only its main-phase look-ahead 62.9%. Inside that, judging attacks on copies of the
  battle (and keeping units home when no attack group is worth it) was most of it.
- Normal now picks its attack that way (AIPlayer._normal_attack: Hard's _best_attack with 2 block plans per group,
  HOLD_ATTACK 0.25). Against the old Normal it wins 58.3% (control 51.4%), against the old Hard 47.1% (the old Normal
  won 38.8%), at about 4 ms a decision instead of 3. Easy keeps the heuristic attack (its strength is unchanged:
  50.9% vs control 50.3%), because Easy carries the power fantasy on default settings.
- Open mana (AIPlayer.trick_threat, Normal and Hard only): the other side's unspent mana and spell mana and its hand
  size (never which cards) give a chance of a combat trick and its size (+1|+1 to +3|+3). Attack trades, smart blocks
  and, on copies, Hard's and Normal's attack values (_trick_copy buffs the blocker whose fight it turns around) count
  what a trick would take away. Against AI opponents this changed no results (they seldom punish an attack with a
  trick); it is there for players who do.
- Blocks (every level): a block's Nexus value is measured after the rest of the attack lands, one block at a time
  (_block_score). Two 8|8 attackers at 20 Nexus now draw a chump block that keeps the Nexus at 12 instead of 4.
- Tried and left out (no gain against the frozen Hard, 240-320 games each): a next-round look-ahead for Hard (each
  option played on to the next Round Start; the opponent in the copy cannot play its hidden cards, so it reads as
  passive: 53.6% and 48.5% vs control 54.7%), 12 instead of 6 play candidates, every attack group of up to 4
  attackers, play-then-attack follow-ups for every candidate. Hard is held back by how it judges a position
  (evaluate), not by how many moves it tries.
- Player win rates (tools/engagement_check.py, player bot held still with player_ai=<frozen copy>; new
  simulate_adventure.gd args player_ai=<res:// script>, enemy_script=<res:// script>): runs won 1-star 91.7 -> 90.3%,
  2-star 95.8 -> 95.8%, 3-star 93.1 -> 91.7%, 5-star 93.1 -> 84.7%, Nightmare 79.2 -> 77.8% (72 runs each). Whole
  roster on the Crown of Ash (5-star road, level 30, all stars, 287 runs): 93.4 -> 88.2%: elites and later encounters
  play at least Normal there (RunPressure.ai_floor). The balance thread was told.
- Default road kept (coordinator, for Thomas's power fantasy: only a chosen higher difficulty gets harder): an enemy
  raised above the player's own AI choice by a floor (enemy pressure or the Enemies power dial) plays classic
  (AIPlayer.classic: the heuristic Normal attack and no open-mana read; main.enemy_ai sets it, simulate_adventure.gd
  too). Probe after: 91.7 / 95.8 / 93.1 / 93.1 / 77.8% (before the round 91.7 / 95.8 / 93.1 / 93.1 / 79.2%: one
  Nightmare run in 72); Crown of Ash whole roster 93.7% (93.4% before the round). A chosen Normal or Hard plays the newer AI.
- Tests: tests/suites/ai_attack_judgement.gd.

## Game feel to 10, round 22 (2026-12-18)
Thread "Raise game feel to a full 10". Goal: no frame of a battle waits for a picture to be read from disk.
- The "first move of the first battle" stall (~120 ms) left after round 21 was the feel probe's own doing: it ran without the
  game's background script warm-up, so the Codex warm-up 4 s in compiled its screen on the main thread. The probe now turns
  `main.warmup_live` on as the real game does.
- `tools/perf_profiler.gd` takes `SLOWFRAME=<ms>`: it names the script functions inside every frame at least that long, so a
  one-off stall shows up instead of drowning in the run's totals.
- Every painted layer goes through `PaintedFx._place`. A layer that starts at once and whose picture is not in memory no longer
  reads it on the main thread (1024 px sheets 7-11 ms here, several times that on a phone; keyword pieces, champion bursts and
  region signatures also called `_spawn` directly and always loaded in the frame): it waits for the loader thread
  (`_spawn_when_in`, a tween on the effects' own clock so battle speed and hit-stops keep it in place, `WAIT_MAX` 0.1 s, then it
  is made anyway). In the probe the waits were 0-28 ms (median 0).
- `PaintedFx.prefetch(els, share, most)` (warm() uses it): finished thread loads go into the cache first (`_settle_loads`), so
  every loaded painting counts against the budget, and new loads start only within `share` of it; `most` caps loads on their
  way. After each battle redraw `battle_screen._prefetch_fx` asks for what the board may show next: countdown paintings when a
  landmark is counting down, level-up and the champion's own painting for champions in your hand or on the board, region
  signatures/spells and keyword pieces of your hand and both boards (the enemy's hand stays unseen), at most 3 loads at a time.
- Probe 1x, 3 seeds, back to back against main (both with the warm-up on): longest frame 65.2 -> 45.8 ms, frames over 50 ms
  5 -> 0, paintings read on the main thread ~30 -> 0; wait median 1.99 -> 1.98 s, cut 0, early 0, overrun 17 -> 16.
- Looked at and left: the battle's last move records quests and goals (~15 ms) in the redraw frame; the frozen frame after a
  redraw (BattleFx.absorb_hitch) already keeps the finisher from jumping.
- Under xvfb with llvmpipe the renderer takes every core, so thread loads come in slower in `tools/anim_frames.gd` recordings
  than in the game; compare recordings by what is on screen, not frame numbers (stalls shift the frame times).
- Tests: tests/suites/painted_waits.gd.
## Balanced stars (2026-12-18, thread "Raise gameplay to a 10")
- Enemy rules 17 (AdventureRun.ENEMY_TUNING 17): on Balanced, star powers count only part of a power held toward enemy Nexus growth and threat (RunPressure.balanced_star_discount, BALANCED_STAR_WEIGHTS), so each star is a gain: whole roster on Ashen Road 0/3/6 stars 77/89/90% won (was 75/56/73%).
- Power dial rule `awake_powers` (Balanced powers step: Champion's Call): the level-15 champion draw comes on Round 1 again.
- Balanced enemy tiers raised for 5-6 star adventures and Nightmares; balance loop in range. Report docs/balance/balanced_stars_2026-12-18.md; tests tests/suites/balanced_stars.gd.
## UX round 3 toward 10 (2026-12-18)
- Battle result: the result screen (TableMoments.ResultScreen with its own ResultButtons) is the only way on. The
  prompt under the dial no longer repeats VICTORY!/DEFEAT/DRAW and no Main menu / Puzzles / Back to studio buttons sit
  under the dial any more (BattleScreen._prompt / _build_controls; replays still show their result and Main menu).
  tools/studio_drive.gd presses the result screen's BACK TO STUDIO (case-insensitive): tolliver + quillon 0 failures.
Tests: tests/suites/ux_round_3.gd.

## UX round 4 toward 10 (2026-12-18)
- End-of-run reward list (src/ui/xp_results.gd): `_trim_list` measured overflow against `cols.size`, but a Control is never smaller than its minimum size, so it never saw any overflow and a sideways phone showed the NEXT line beside Start a new adventure. It now measures against the room the anchors give, and `trimmed()` (pure, tested) also grows the list back when a trim made before the rows wrapped left a gap.
- `AdventureScreens.adventure_group` names at most three adventures, then "and n more" (an unlock of seven adventures ran to five lines).
- Tests tests/suites/ux_round_4.gd. Sweeps: scroll_check of the end-of-run pages at 1280x800, 2400x1080 and 1080x2400 phone, 0 problems.


## main.gd window part (2026-12-18)
Refactor, no behaviour change (Thomas asked for a refactor of every area). main.gd's window and screen-shape code
(apply_edges, window_mode, _apply_window, fit_window_shape, fit_canvas, _set_upright, _apply_orientation,
_redraw_turned, toggle_fullscreen; about 200 lines) moved to src/ui/window_fit.gd; main keeps the vars and one-line
forwarders, and signals still connect to the forwarders. tests/suites/window_1080p.gd reads the deferred
size_changed connection from the new file. Checked: every suite that calls these functions, Python tests,
tools/window_check.gd (its one failure, "a short press still enters the stop", happens on main too: the stop
preview panel opens first since 2026-12-08), a short monkey run on PC and phone.

## Adventure map page part (2026-12-18)
Refactor, no behaviour change. The map page code in src/ui/adventure_screens.gd (show_map, the map bars and zoom,
node_label/node_details/tier_text, the TRAVEL card and stop preview, trial badges, the token walk, entering a stop;
19 functions, about 550 lines) moved to src/ui/map_screen.gd, loaded on first use like stop_screens.gd and
reward_screens.gd; AdventureScreens keeps the vars, the static helpers and one-line forwarders. Checked: the 19
suites that drive the map (adventure_flow, map_stops, stop_preview_record, wayfarers, classic_adventure ...),
tools/stop_popup_check.gd, tools/world_map_start_check.gd and monkey runs on PC and phone.

## UX round 5 toward 10 (2026-12-18)
- Sideways phone shop (src/ui/stop_screens.gd): the sliding shelf moved a champion upgrade's price under its name by removing the panel's second child, meant to be the "Choose one version" line. Phones have left that line out since PR 402 (12 Dec), so it removed the row of versions instead, and the upgrade showed only a name and price and could not be bought. Now only a Label is removed. Version cards of one upgrade stand level (AdventureScreens._upgrade_offer, column ALIGNMENT_END).
- PC draft (src/ui/reward_screens.gd): DRAFT_PC_SLACK 100. reward_room counts a reward page's hint and second title row, which the draft page lacks, so at 1280x800 the cards left a fifth of the page empty below them.
- Tests tests/suites/ux_round_5.gd. A test that sets ui_layout on runner.make_adventure_ui must call save_profile after erasing it, or later suites (fullscreen_map_pan's shop fit) run at phone scale.
## Weak champion buffs (2026-12-18, thread "Raise gameplay to a 10")
- The six weakest champions on Nightmare Ashen Road (max stars, Power Fantasy) got buffs only (tools/champion_buffs_list.py "Gameplay round 2"): +5 starting Nexus at level 19 and Regen +2 at level 22 for all six, sturdier forms and deck units, Sabine summons two Masks of herself and levels at 3/7 Ruses, Raskol's levelled forms hit the Nexus harder, Morel summons Spores, Thale grants Clue. Sabine's 4-star no longer gives Masks Elusive (they could not block). 12 runs each: 17 -> 35 of 72 won.
- Nightmare first-battle deck-outs: already rare (12 of 340 lost runs), nothing changed.
- Balanced Nightmare 9-10 enemy tier: Nexus 0.77, stats/effects 0.74 (hardest loop scenario 65.5% -> 52.3% after the AI rework). Report docs/balance/weak_champions_2026-12-18.md.

## main.gd lessons and puzzles part (2026-12-18)
Refactor, no behaviour change. main.gd's lesson, guided adventure and puzzle code (14 functions, about 230 lines:
start_tutorial, next_lesson_id, on_tutorial_continue, _tutorial_panel, coach_target, start/skip_guided_tutorial,
guided_to_tour, reset_tutorial, start_puzzle, next_puzzle, puzzle_hint, _puzzle_chip, _on_puzzle_hint) moved to
src/ui/tutorial_flow.gd; main keeps the state and one-line forwarders. Checked: tutorial_redo, puzzles,
guided_tutorial_codex, tutorial_coach, classic_card_library_0_24, and tools/tutorial_check.gd with real taps on PC
(1920x1080) and phone (2400x1080 touch), 0 failures each.

## UX round 6 toward 10 (2026-12-18)
- Home page (src/ui/menu_screens.gd): the card fan now stays above the boxes in the panel's lower right (CardFan.keep_above(node): its band ends 10 px above each such node, re-laid out when one resizes). Before, NEW HERE?, the download offers and NEXT UP covered the lower half of the fanned cards on PC and phones.
- Page tours (src/ui/page_tour.gd): the box moves up off the page's own ways on (buttons outside any scroll list ending in the page's lowest fifth, or the footer panel holding them; PageTour.clear_of is pure). On a sideways phone the Adventure page's tour box hid EMBARK. The box is placed in its layer's frame (inside screen_root's margins, so it no longer runs off the right edge) and again over the next PLACE_FRAMES frames, because the footer buttons still sit at 0,0 one frame after the page is built.
- Tests tests/suites/ux_round_6.gd.

## UX round 7 toward 10 (2026-12-18)
- Sideways phone shop (src/ui/stop_screens.gd): an item ware's words were cut after three lines ("Grant your weakes..."). The sliding shelf drops the item's picture; its words now get lines SHELF_WORDS_WIDER (1.5x) wider instead. More lines would make the column taller, and the shelf's fit would shrink every card. An upgrade's versions keep their width. AdventureScreens.SHOP_ITEM_LINES names the 3.
- Upright end page (AdventureScreens._result_chip): a level reward of 25+ letters now wraps. "Start adventures with Quick Study" stayed on one line beside the champion card and ran the page 4 px off a 600-wide screen (scroll_check 1080x2400 adventure_end OVER; on main too).
- Sweeps: 16 more pages sideways (0 problems), 12 upright (that 1).
- Tests tests/suites/ux_round_7.gd.
## Weak champions, round 3 (2026-12-18, thread "Raise gameplay to a 10")
- Thale and Morel get their own support cards at level 18 (Inspectors, Spore Mothers) and reach on their forms (Morel's later forms hit the enemy Nexus when an ally dies; Thale levels sooner, early items, Echo Rune on The Reveal). Nightmare Ashen 12 runs: Morel 3 -> 11, Thale 4 -> 5-6.
- Whole-roster Nightmare Ashen sweep (72.1% won) named 18 more weak champions; all get +5 Nexus at level 19 and Regen +2 at level 22 (16 -> 44 of 114 won), and the worst six (Tamsin, Tokiko, Gorm, Juno, Hadda, Kethra) sturdier forms, sooner second level-ups and kit fixes (Gorm Overwhelm/Tough/Lifesteal: 0 -> 6 of 12). Hardest Balanced Nightmare unchanged at 52.3%. Report docs/balance/weak_champions_round3_2026-12-18.md.

## Balanced first roads for new champions (gameplay round 4, 2026-12-18)
- A fresh champion (level 1, no stars) on Balanced won 35.2% of the Ashen Road (whole roster). Max-star Balanced is inside every target (Ashen 93.0, Crown of Ash 80.1, Nightmare 8 75.6, hardest 52.3).
- Dial steps may carry `tier_ramp` {tier id: level} (PowerDials.ramped): the step's own numbers for that tier grow in with the run champion's level. The Balanced enemies step ramps the 1-2 star tier (enemy Nexus x1.25, stats/effects x1.3) to level 15. main freezes the dials with main._run_champion_level(); simulate_adventure.gd uses `level=`.
- Ashen Road Balanced level 1/10/15/20/30: 71.1 (whole roster) / 81.2 / 76.4 / 77.1 / 80.6%. Report docs/balance/balanced_first_roads_2026-12-18.md; tests tests/suites/balanced_first_roads.gd.


## Content checker never passes a broken entry (2026-12-18, thread "Rate every part of the game and fix weak spots")
- A mutation fuzz (every field of real entries of every pack kind swapped for numbers, text, lists, objects, null)
  found 79 places where the in-game validator (src/content/validator*.gd) hit a script error on a field of the wrong
  type. Godot then stops that check half way and validate() returned no errors, so some broken pack or studio
  entries loaded (a keyword with `"abilities": [5]` passed and would break battles later).
- Every spot now gives a readable error (shared readers `_list_of`, `_dict_of`, `_text_of` in validator_rules.gd).
  As a net, validate() refuses any entry whose check raised an engine error on its thread
  (Validator.ScriptTrap, an OS logger): "could not be fully checked (a field has the wrong type)".
- After the fix: about 650,000 fuzzed checks over six seeds with 0 script errors; full test run 64,294 checks, 0 failures. Tests tests/suites/validator_fuzz.gd.

## Cards library opens twice as fast; docs brought up to date (2026-12-18, thread "Rate every part of the game and fix weak spots")
- The cards library's first visit built the granted-keyword list (~250 ms on the cloud PC after every update, about
  a second on a phone), sorted every card with a script comparison (~50 ms) and read every card's keywords. The
  home menu's warm-up (src/ui/script_warmup.gd) now runs data jobs after the scripts, a 3 ms slice per frame:
  CardLibrary.warm_step (granted list, saved as before) and warm_keywords (sorted list, keyword lists). The sort is a
  native sort of "<key>\t<id>" strings. tools/screen_sweep.gd `warm`: first visit 527 -> 249 ms (again: 151 -> 144).
  Tests tests/suites/library_warm.gd (the sliced build gives exactly the one-go lists).
- KNOWN_ISSUES "Open now" and ROADMAP "Next" brought up to date with today's merges; four repeated CLAUDE.md notes
  removed (the longer copy kept).

## Pack Export asks where to save (2026-12-18, thread "Rate every part of the game and fix weak spots")
- Packs > Export wrote to the path typed in the Pack file box (user://exports/pack.json by default), a folder a
  phone player cannot open, so a pack could not leave a phone. Export and Export without art now open the system's
  save window (packs_screen.export_dialog: Documents, "<pack id>.json" / "<pack id>-no-art.json"; the native
  picker on Android, which hands back a content:// path FileAccess can write, like Settings > Saves). The note
  names where the file went. PackManager.export_pack makes folders only for real paths.
- Install, Update and Browse are unchanged. Tests tests/suites/pack_export_picker.gd. Not tried on a real phone.

## Champion playstyle swaps (2026-12-18, thread "Check our champions cover LoR playstyles")
Thomas: "Yep do the swap". The playstyle check (61 broad styles: 50 covered, 8 in part, 3 missing) proposed ten
champions that shared their plan with another champion; each now plays one of the missing or thin styles. Only broad
playstyles, every mechanic and word our own. Patches in tools/champion_swaps_list.py (applied by
tools/champion_buffs.py with the identity reworks; old values stamped in tools/champion_identity_before.json). Every
level-up counter, keyword and token stays and nothing is taken away (each form only gains).
- Tamsin: Backlash, every 3 non-combat damage the enemy Nexus takes (2 at her last form) deals 1 to all enemies.
- Vesna: Ash Ledger deals 1 more per Ledger cast this adventure (up to +4); a discarded Ledger counts too.
- Nerra: after an ally strikes the enemy Nexus, allies summoned later that round get +1|+0 / +1|+1 / +2|+1.
- Orla: Round Start arms your strongest ally with the next weapon of a rotating rack (Iron Edge, Hearthsteel Hammer,
  Oathbound Plate; equip_from_hand pick "newest", new param kind equip_pick).
- Hrodna: her Attack bonus also counts +1|+0 per 4 damage on the enemy Nexus; last form Rallies at Round Start while
  the enemy Nexus is at half or less.
- Dagny: Round Start summons Ephemeral Steppe Outriders (2 at her last form); her Attack gives Ephemeral allies +1|+1
  more.
- Lyss: Attack sends a Phantom Decoy with her Power into the attack (2 at her last form).
- Vorath: keeps the helpful keywords and stacks of what he kills (strikes and devours).
- Abaket: attackers with less Power than the strongest enemy get +2|+2 (+3|+1, then +3|+2).
- Koharu: Dusk, units summoned after your first card each round get +1|+0 (+1|+1 later).
- Engine: trigger `enemy_nexus_damaged`, `nexus_damaged` carries `noncombat`, op inherit `helpful`, on_kill and duel
  wins carry the loser's keywords (EFFECT_ENGINE.md "Playstyle swaps"). Five texts in card_wording.LONG_OK (116-125).
- card_power_pass.py gave Vesna's foe deck a weaker copy (Ash Ledger now rates 1.75) and re-picked Nerra's and Kael's.
- Tests tests/suites/champion_swaps.gd. Sims (Nightmare Ashen Road, the ten: 58 -> 66 of 120) and report
  docs/balance/champion_swaps_2026-12-18.md.

## Menus work with the keyboard (2026-12-19, thread "Rate every part of the game and fix weak spots"; Thomas chose it)
- On 15 main screens 134 of 294 things a mouse can click could not take keyboard focus (cards, picture tiles,
  champion portraits, map stops, world map pins, the home rail and pills were made FOCUS_NONE), focus was never
  drawn (the theme's focus box is empty) and an arrow key on a fresh page did nothing.
- src/ui/key_nav.gd (main.key_nav, on its own CanvasLayer): outside battles every button drawn as a picture takes
  focus (meta "no_key_focus" keeps one out; mouse_filter IGNORE pictures stay out); one gold ring follows the focused
  control while the keyboard is in use (Control.has_focus(true): a click or tap gives hidden focus, so mouse and
  touch players never see it); the first arrow or Tab on a page lands on its main button (meta "primary":
  UITheme.primary and the home PLAY = 1, the map's next open stop = 2) or the top left control; the focused control
  is scrolled into view (ScrollContainer.ensure_control_visible, MapPan.show_control) and told it is hovered, so
  details boxes follow; after a press redraws the page the focus returns to the control in the same place (path and
  words). Settings hints ("More") open with Enter. Battles keep KeyBindings and are left alone.
- tools/key_nav_check.gd walks every scroll_check scenario with real key events (START, UNREACH, RING, HIDDEN,
  STUCK): 0 problems on PC 1280x800 and phone 2400x1080. Tests tests/suites/key_nav.gd.
- One file window at a time across the game (main.open_file_window, used by Packs Browse/Export, Settings > Saves,
  the download offers and the studio picture picker): the monkey had Packs' Export window and Saves' window open
  together, an engine error (two exclusive windows).

## UI overhaul, part 1: one navigation bar, a new home and a new look (2026-12-22, thread "Redesign the UI to modern standards"; Thomas: "match modern video game standard", "feel like a total new game")
- src/ui/shell.gd (main.shell, beside main.screen_root): a navigation bar that stays while menu pages change. PC and
  sideways phones have a rail on the left (92 / 84 px), upright phones five tabs along the foot (72 px) with the other
  four places as icons on the home page. Runs, battles, studio, sandbox and packs have no bar (Shell.HIDDEN). The room
  it takes is main.shell_inset, added to the edge margins by WindowFit.apply_edges and left out by main._content_w().
  Q and E step through the places; the keys that work show in the rail while the keyboard is in use.
- PLAY goes on with a saved run from any page, else opens the world map. CREATE is a page of its own (three picture
  tiles). The old home rail, pills and groups are gone; the button names tools press are the same.
- Home: one full-window painting (the run's road, else a region of the day's champion) that drifts and leans with the
  pointer, the champion's cards over it, one gold button. Level and currencies (HomeParts.Purse) stand in every menu
  page's title bar; the constellation page no longer repeats the ones the bar shows.
- Look (src/ui/ui_theme.gd): Oswald for buttons, tabs, labels and small headings (UITheme.ui_font), Cinzel only for
  titles of 20 px and up; flat layered surfaces (SURFACE, SURFACE_2, SURFACE_3, HAIR); solid gold with dark letters
  for the main action (UITheme.primary) and active chips only; thin pale scroll bars.
- src/ui/toasts.gd (main.toasts): finished quests, achievements and unlocked champions slide in at the top right on any
  page but a battle; a press opens the page they are about (in a run it only closes the notice).
- Buttons lift a little under the mouse (press_feel.gd); questions darken the whole window (ConfirmPanel.dress).
- "<name>  -  <part>" page titles are two lines in every layout; a long title ends in "..." instead of widening a page.
- Tests tests/suites/modern_ui.gd.

## UI overhaul, part 2: the menu pages (2026-12-22, same thread)
- Hub pages (Collection, Quests, Battles, Settings) and the champion page show their sections as tabs in the title bar
  (SideNav.bar; in a row of their own when the bar has no room), the open section's parts as pills under it. The
  second column of rows beside the navigation bar is gone, so pages have the whole width (menus.page_w()). Upright
  phones keep the strip.
- Champion page: the champion's painting fills the left side and melts into the page (HomeParts.SidePicture), with the
  name, level, stars, ADVENTURE and arrows to the next champion (menus.step_champion; order menus.roster_order).
- Quests (src/ui/quest_parts.gd): the Legend rewards are a track of levels, every quest has a ring that fills, and
  Claim shows only when there is something to claim (Swap is a small round arrow).
- What a page has to say about the last press (ui.message) slides in as a notice (toasts.say) instead of pushing the
  page down. Outside the scene tree (tests) it is still a line on the page.
- Settings: Restore defaults stands at the end of each section. Puzzles: tiles fill the row.
- Tests in tests/suites/modern_ui.gd (part 2 section).

## UI overhaul, part 3: adventure pages and the camp (2026-12-22, same thread)
- Run bar (src/ui/run_bar.gd): one bar across the top of every page of a run: champion, Nexus as a bar, gold, deck,
  powers, rerolls, revives, and the road as steps with bosses as diamonds. What changed since the last page counts up
  or down on it. It replaces the title bar's page name and the champion chip at the bottom of the page. Finished runs
  keep their number chips.
- Shop: the wares stand in front of a painted market on one glass counter, cards first, the price right under each
  card and its words under that. Map: stops you can't reach yet keep the colour of their kind, zoom buttons bottom
  left, one line of prompt.
- Camp: a healer stop is one choice of three. Rest (as before), Train (upgrade a card, now with every power setting)
  or Scout (the next boss starts with 20% less Nexus and the map shows the road to it).
- Tests: tests/suites/run_bar.gd, healer_train.gd.

## UI overhaul, part 4: the battle, Ultimates and Chains (2026-12-22, same thread)
- Battle screen: each side has a hero in the left column (src/ui/hero_panel.gd: painting, name plate, Nexus gem; yours
  shows the levelled painting once your champion levels), the menu buttons open the top bar, and the table is one open
  pane of dark glass lit in both sides' colours towards a line of light (battle_table.gd, centre_line.gd). Upright
  phones: the enemy's hero top left, yours bottom left.
- Ultimates (src/engine/heroics.gd): your champion charges one huge move by playing its own way (six playstyles x a
  twist per region); the round button bottom right (key R; on touch the first tap explains, the second lets go). Boss
  stops have one too, shown on their portrait and warned about in the battle bar when it is ready.
- Chains: the third card of a round draws 1, the fifth refills 3 mana and gives allies +1|+1 this round. Marks under
  your mana. Every enemy has chains as well. Thomas knows them as "Momentum", which is a keyword already.
- Setting "Ultimates and Chains" (`heroics`, on; real game only, main.heroics_live for tests and tools). A battle keeps
  what it started with (run.state.combat.heroics).
- Animation: UltimateUI.steps adds the cut-in, the chain call and the "ready" burst to BattleFx.plan; record with
  tools/anim_frames.gd `ultimate`. Shots: scenarios heroics, heroics_ready, heroics_boss.
- Versus page: halves stacked on upright phones, names sized to fit, bigger paintings.
- Enemies answer (Thomas: raise the enemies, never lower the player): with Ultimates and Chains on, the enemy Nexus and
  the enemy's stats and effects grow by AdventureRun.HEROICS_ANSWER (normal roads 20% and 10%, Nightmares 15% and 8%),
  scaled by the powers that count for the run (full from HEROICS_FULL_AT), so a brand-new champion starts against the
  same enemies as before. Sims: `heroics` (+ `heroics_nexus=`, `heroics_power=`); docs/balance/heroics_2026-12-22.md.
- Tests: tests/suites/heroics.gd, poc_battle_layout.gd; tools/battle_fit_check.gd takes `heroics`.

## UI overhaul, part 5: card play (2026-12-22, same thread; Thomas: playing a card "has to feel grand and amazing every time", buffs "unique ones for each champion")
- src/ui/card_entrance.gd (`BattleFx.Entrance`): every played card arrives in its region's element. A ring of it opens on
  the table while the card is in the air, the element bursts from under the card as it hits, its mark glows there for a
  moment and the blow runs through the table (every other unit hops a little, near ones first). FAMILY has sixteen
  elements (keyed by the region's spell sheet in vfx.json). All of it lies in the unit's own slot, behind the card.
- Showcase: your champions and your 7+ mana cards first stand big in the middle of the table in their element's light
  (0.2 s in, up to 0.46 s there), then slam down (CardWeight.SLAM). The enemy's keep their reveal, now in their element.
- What a played unit does (its "When summoned", buffs, bolts) waits until it has landed; it used to go off while the
  card was still in the air. Damage flies as the card's own element (missile, burst there); three or more targets in a
  row also get a sweep of it. Spells are cast in their element.
- src/ui/champion_mark.gd + assets/champion_fx.json (tools/champion_fx.py): every champion's buffs wear its own painted
  emblem, colour and motion (12 motions x aura x pieces, no two champions alike). Whose: the champion that gives it, or
  whose card does, or else the champion that side plays. Three or more units at once: one great emblem over the row
  first, then a light to each. The stat plate shows the emblem.
- Keywords of a new unit show as crests side by side over the card's edge instead of piled on it; the drawn rings and
  rays became painted ones (drawn ones stay for effects without paintings); the speech bubble finds a height where it
  covers no unit and no card in your hand (SpeechBubble.clear_y).
- No new pictures: all of it is painted elements the game already had. Reduced effects keep the plain landings.
- Look at it: tools/play_showcase.gd (film; `timing` for frame times). Tests: tests/suites/card_entrance.gd,
  tests/test_champion_fx.py. A new champion needs its emblem (vfx_art.py) and `python tools/champion_fx.py`.

## UI overhaul, part 6: Break the boss and Growing Ultimates (2026-12-22, same thread; Thomas picked both)
- Break the boss (src/engine/boss_guard.gd; numbers in heroics.json "guard"): every boss stop has a guard bar under its
  name, 6 pips for a mid-boss and 8 for the last boss. A chain of 3 takes 2, a chain of 5 takes 3, a hit of 8% or more
  of its Nexus takes 1, your Ultimate takes 3. At 0 it is BROKEN: no cards, moves, Ultimate or attacks until the round
  ends (it still blocks), and you may attack again. The guard comes back next round, 2 longer.
- Look (src/ui/guard_ui.gd): slanted pips on the enemy hero, pips flying off, GUARD BROKEN across the table, cracks over
  the dimmed painting while it lasts. Record it with tools/anim_frames.gd `guard`; shots: guard, guard_last, guard_broken.
- Growing Ultimates (Heroics.upgrade_offer / grown, heroics.json "upgrades"): after every mid-boss a page offers two
  upgrades, one of the champion's own playstyle and one any Ultimate can have (less charge, a head start, twice a
  battle, more off a guard). They last the adventure (AdventureRun state "ult_ups"), show in the run viewer and in the
  Ultimate's words. The offer comes from the run's seed and can't be rerolled. Shot: ultimate_grows.
- Both follow the setting "Ultimates and Chains" and are frozen with a battle's set-up. The stop preview says GUARD n and
  "Your Ultimate grows". Sims: `heroics` plays both, `guardlog` prints how often bosses break.
- Fixed on the way: an enemy whose only move was its Ultimate passed early instead of using it (main.enemy_can_only_pass).
- Tests: tests/suites/boss_guard.gd.

## Portents: one rule both sides play under (2026-12-22, thread "Add shared battle Omens"; Thomas picked it from the spice proposal)
- About a third of an adventure's battle stops (normal, elite, boss) have a Portent: one battle-wide rule given to you and
  to the enemy alike, such as Crimson Moon (from Round 4 every unit hits harder) or Bog Mist. 30 of them: two for each base
  region, which its roads favour, and twelve for any road. Called Portents because "Omen" is already a keyword.
- Where you see it: a blue badge on the map stop, "PORTENT: BOTH SIDES PLAY UNDER IT" in the stop's details, a line under
  the VS sign, a blue chip on the battle bar (folded into INFO on an upright phone), and the Codex.
- src/adventure/portents.gd rolls it from the run's seed (MD5: hash() gave stops named one after another the same luck);
  AdventureRun.encounter_config puts the power on both sides and the frozen battle keeps it. Runs carry state "portents"
  from the setting (Settings > Gameplay); runs and battles saved before have none and replay unchanged.
- Run codes are version 2: byte 15 holds run switches (RunCode.FLAGS). Codes from older games still work.
- Strength (Ultimates and Chains on, 30 levels, all stars, 48 champions, one run each, wins without -> with):
  Balanced Crown of Ash 41 -> 41, Balanced Nightmare Crown 20 -> 19, Power Fantasy Nightmare Crown 9 -> 10 (this last pair
  ran before the MD5 roll and the new names). 70 wins of 144 both ways. No enemy numbers were changed.
- 30 painted icons (OpenAI, low quality, $0.76). Tests: tests/suites/portents.gd, run_codes.gd, tests/test_portents.py.
  Shots: portent_map, portent_preview, portent_battle; battle_fit_check takes `portent`; sims take `portents`.

## Gilded cards and golden foes (2026-12-22, spice idea 4; Thomas: "Build the top four")
- Gilded cards (src/adventure/gilded.gd): 1 in 40 cards offered as a card reward or a shop ware comes Gilded. Its first
  copy joins the deck in gold foil: a unit with +1|+1, a spell, equipment or landmark for 1 mana less. A Gilded copy is
  the card with item base:item_gilded / base:item_gilded_cost (archetype `gilded`: never offered, takes no item place,
  stays on its one copy), so battles, saves and derived ids needed nothing new.
- The Gilded Collection (src/progression/gilded_book.gd, page src/ui/gilded_screen.gd, Collection > Gilded): every Gilded
  copy you finish a run with, won or lost, is kept under its region, once per card. Eight cards fill a page: 50
  gemstones, and 1, 3 and 6 pages unlock the card backs Gold Leaf, Foil Star and Gilded Folio.
- Golden foes: 1 in 50 normal battle stops, ringed in gold on the map and named in the stop panel. The foe flees at the
  end of Round 3 (Combat config `flee_round`): beat it first for 30 gemstones and 15 Pet Treats, paid at the end of the
  run. If it gets away the battle still counts as won. The round pill counts "ROUND 2 OF 3", its hero panel is gold.
- Every roll is a hash of the run's seed, the stop and the card, so the run's own random stream is untouched. Setting
  "Gilded cards and golden foes" (`gilded`, on; real game only, main.gilded_live for tests and tools); off in guided runs
  and runs from a shared run code.
- No new paid art: the look is drawn in code (src/ui/gilded_look.gd, the card shine shader in gold) and the two item
  pictures come from tools/art/gilded_icons.py.
- Shots: gilded, gilded_empty, gilded_reward, gilded_shop, golden_map, golden_preview, golden_combat, golden_fled (all in
  scroll_check). tools/battle_fit_check.gd takes `golden`. Tests: tests/suites/gilded.gd.

## Grudge foes (2026-12-22, Thomas picked "Build the top four" of the spice ideas)
- The elite or boss that ends a run keeps a grudge (at most three kept) and comes back in a later run of any champion:
  about half of the fitting runs, surely after two without it, never on a road far easier than its own and never before
  a new player's second win. Rules in src/adventure/grudges.gd; no UI there.
- On another road it takes the place of a normal battle as an elite. On its own road its own stop carries the grudge, so
  you never meet it twice; a boss stays a boss there, with its guard, Ultimate and second phase.
- It earns a title ("Bane of Veyra", "Twice Victorious", "the Unbeaten"), takes the rarest power you gained in the run it
  beat (two at most), has 15% more Nexus per win after the first, and speaks lines that name you and the power.
- Beating it pays one of eight trophy relics (content/base/relics/grudge_trophies.json, relic field `trophy`; nothing else
  offers them) and settles the grudge; the champion's Record tab counts them. Their pictures are copies of existing boss
  phase paintings, so this cost no art money.
- Where you see it: red double ring and claw mark on the map (always through fog), stop preview (what it took: TAKEN FROM
  YOU), its title on its painting in battle, the GRUDGE line first on the end page of a lost run.
- Setting "Grudge foes" (Gameplay, on). Runs from a run code, the guided adventure and chained worlds have none.
- Shots: grudge_lost, grudge_map, grudge_preview, grudge_battle, grudge_boss, grudge_settled. Tests:
  tests/suites/grudge_foes.gd. Sims: `grudge=elite|boss|home[:wins]`, docs/balance/grudge_foes_2026-12-22.md.

## The Hunter on the map (2026-12-22, thread "Add a hunter that chases you"; Thomas picked it from the "spice" list)
- On 3-star roads and harder (Nightmares too; not guided runs, the ladder, boss rush or maps under 8 stops) a Hunter
  follows your trail. Battles keep your lead, any other stop costs one stop of it, beating an elite or a boss wins one
  back. At none left it catches you as you enter a quiet stop: you fight it first (one mana gem more for it), then the
  stop opens. Beating it then pays 40 gold and a rare or better power.
- Within 2 stops you can turn on it from the map: 60 gold and a choice of legendary powers. Beaten, it is gone for the
  road (an endless floor or a world chapter starts a new hunt).
- Your lead at the start is worked out per map (MapHunter.start_lead): the smallest at which a walk that picks its stops
  at random is caught at most half the time. See every road with tools/hunter_walks.gd (leads 5 to 11, 22-50% caught).
- Rules src/adventure/map_hunter.gd; screen src/ui/hunter_ui.gd (token, chip, the crimson mark on the run bar's road),
  the Hunter's own stop preview (TURN AND FIGHT) and a warning on each quiet stop's card. All drawn in code, no art.
- The Hunter keeps no grudge when it ends a run, and measures its Nexus by the road's own elites, not by a grudge foe.
- Setting Settings > Gameplay "The Hunter" (on). Run codes carry it (RunCode.FLAGS). Sims: `hunter`, `hunter=fight`; balance_sweep.py adds the catches up.
- Shots: map_hunter, map_hunter_far, map_hunter_near, map_hunter_preview, map_hunter_stop, map_hunter_reward.
- Bot runs (36 champions, engagement settings with `heroics`), adventures won without / with the Hunter / always turning
  on it: The Undercity (3 stars) 86 / 86 / 94%, The Crown of Ash (5 stars) 67 / 67 / 78%, Nightmare Ashen Road
  42 / 42 / 47%. It caught 15, 19 and 2 of the 36. Being caught costs nothing on average; turning on it pays.
- Tests: tests/suites/map_hunter.gd.

## Ten champions for the small regions (2026-12-22, Thomas: "make it 10 and fit it in regions that dont have many champions")
- Nine of the pitched ideas and a tenth of our own, in the eight regions that had one champion each (Expansion 1):
  Dominy Fallstone (Varrow Marches, Dominoes that fall again with the next card), Averil Nightsend (Cinderforge, an Ultimate
  that never burns out), Gudrun Gatefall (Varrow Marches, breaks guards and steals powers), Cosimo Marl (Gallowmere, bribes
  paid with the run's gold), Eirlys Highmere (Veilspire, two thrones to switch between), Osbert Daub (Greywall, rewrites the
  words on cards), Maddoc Oxcall (Oakhallow, beasts that climb the deck), Mudge (Mirelight Fens, a bog that fills the deck),
  Wendell Thornapple (Thornhollow, levels up again and again and calms down each night) and Berengar Keystone (Greywall, the
  tenth: his Nexus itself fights).
- Each has the full kit: three forms, 20-card deck with a champion spell and big units, support cards, six stars, bonus
  stars, signature relic and item, two Marks, a pack keyword, lines, sounds, a puzzle, journey story and general cards for
  its region. The eight regions also have an Ultimate twist of their own now (it keeps the 5 healing they had).
- Rules: src/engine/small_lands.gd and card_rewrite.gd (EFFECT_ENGINE.md "The eight small lands"). On screen
  (src/ui/small_lands_ui.gd): badges on the hero painting for the second throne and the Nexus's Power, chips to change
  thrones, switch bribes off and see the row of Dominoes, words that pop up when a rule does its job, History lines.
- Build: `sh tools/champions63/add_new.sh <names>` builds only the named kits and puts every other champion's files back.
- Art about $9.50 (380 pictures; forms high, relics medium, the rest low). Sheet: art/new_champions/small_regions_ten.jpg.
- Balance: docs/balance/small_regions_2026-12-22.md. Fixed on the way: the champion faces in the level-up tracker turned
  white on an upright phone (champion_tracker.gd holds its picture now).
- Tests: tests/suites/small_lands_engine.gd, small_lands_champions.gd. Shots: land_thrones, land_bribe, land_domino,
  land_keep, land_rewrite, land_climb, land_siege, land_ultimate; `lands` in tools/battle_fit_check.gd.

## Recruit your enemies (2026-12-22, thread "Let players recruit beaten elites"; Thomas picked it from the feature list)
- Beating an elite opens "Loot or loyalty" before its reward page: take what it guarded (its usual power or relic choice),
  or have its captain join your deck. The gold, a trial's pay, a grudge foe's trophy and an Oath offer come either way.
- The captain is the biggest follower of the deck you just beat, as one card named "Elite <unit>": cheaper, bigger (1 less
  and +2|+2, from 4 stars 2 less and +3|+3, from 10 stars 2 less and +4|+4) and carrying the elite's own power while it
  stands on your side ("Round Start: Deal 1 to the weakest enemy" now works for you). A Game Start power happens when it
  is summoned. A grudge foe's captain brings back the power it took from you.
- One recruit answers your call: if none has shown up, you draw one at the start of Round 3. It says a line when played.
- The elite's stop preview names who could join ("or recruit Elite Arena Champion").
- Rules src/adventure/recruits.gd (no UI), AdventureRun.recruit_elite / leave_recruit, page src/ui/recruit_screen.gd,
  Combat._call_recruit. No art was bought: the card and the power keep their own pictures.
- Not on: the guided adventure, the Hunter, event fights, bosses. Setting "Recruit elites" (Gameplay, on).
- The loot is rolled before the choice, so a seed gives the same loot with the setting on or off.
- Shots: recruit_choice, recruit_choice_relic, recruit_choice_grudge, recruit_preview, recruit_battle, recruit_deck. Sims:
  `recruit`. Numbers in docs/balance/recruit_elites_2026-12-22.md. Tests: tests/suites/recruits.gd.

## Giant bosses (2026-12-22, thread "Add giant bosses with breakable parts"; Thomas: "give me those features as well")
- On 2-star roads and harder, in 70% of runs (from the third win on), one mid-boss is a giant: one of twelve, each with
  a painting of its own that fills the enemy's side of the table, and three parts with health and a power each.
- Tap a part (its plate at the top of the table) to aim: your hits on the enemy Nexus land there, and what is left over
  goes on to the giant's core. A broken part loses its power, tears half its health off the core, takes 2 pips off the
  guard and pays 15 gold on a win. One part of some giants is plating: it takes 2 to 4 off each hit on the core while it
  stands. With every part broken the giant is TOPPLED: its guard breaks and you may attack again.
- Rules src/engine/giant.gd (action `aim`, on top of boss_guard.gd), road src/adventure/giants.gd, data
  assets/giants/giants.json from `python tools/giants_batch1.py`, look src/ui/giant_ui.gd (Painting, Plate, Row and the
  steps part_hit, part_break, giant_topple). Sideways the painting is the battle's backdrop (backdrop.frame), so it
  costs no extra layer; the view tilts to show the part you aim at. Upright it is one mesh over the enemy's half.
- Also: a bigger stop in a ring of stones on the map, its parts in the stop's panel, a title card on the versus page, a
  tip in the prompt until you have aimed once, the battle's history, the Codex (each part names its giant), undo.
- Setting Settings > Gameplay "Giant bosses" (on). Run codes carry it (RunCode.FLAGS). The AI aims too (AIPlayer._aim).
- Art: twelve OpenAI paintings ($0.50, Thomas approved "Paint all twelve"), art/giants (1280 wide, 960 on phones); the
  36 part icons are cut from them (tools/art/giant_art.py), no extra cost.
- Sims (`giants`, `giants=sure`): docs/balance/giant_bosses_2026-12-22.md. Runs won with a giant on every road against
  none: The Undercity 83.3 / 84.7%, Nightmare Ashen Road 44.4 / 45.8% (72 champions each): level within noise.
- Shots: giant, giant_aimed, giant_fight, giant_broken, giant_many, giant_map, giant_preview, giant_vs (`giant=<id>`);
  films: anim_frames.gd giant, giant_fall. Tests: tests/suites/giants.gd, tests/test_giants.py.

## Card fusion at the camp (2026-12-22, Thomas: "give me those features as well")
- A healer's camp has a fourth choice, Fuse: merge two cards of your deck into one card with both effects. It takes the
  camp's one action, as resting, training and scouting do.
- The fused card costs as much as the dearer of the two, adds up both stats and has the keywords, effects and items of
  both. A spell inside a unit goes off when it is summoned (inside equipment: when equipped) and
  picks its own target; two spells become one spell that shares its target where it can. A champion stays the champion
  and keeps the fusion through its level-ups.
- Copies pair up: 3 + 2 copies make 2 fused cards and leave 1 plain one. A card fuses with its own copy too ("Twin ...").
  Every copy of a champion becomes the fused one. A card fuses once; the deck keeps at least 10 cards; treasures and
  cards with a rule of their own (snares, hexes, chimes, talismans...) are left out.
- The page shows the finished card before you decide. Fused cards show both paintings, split by a glowing gold seam, in
  the hand, on the board and in lists; no new art was needed.
- Engine: one derived item `fused:<card>` (src/engine/fusion.gd), so saves, frozen battles and copies carry it. The enemy
  AI reads the fused effects and their own targets. EFFECT_ENGINE.md "Card fusion".
- Balance (96 champions, one run each, same seeds, `heroics healer=train spread power=story enemy=weaker`, bots fuse at
  every camp or train at every camp): Crown of Ash level 10 46 wins fusing, 41 training; Nightmare Ashen Road level 30 with
  all stars 31 and 26. About as good as training, a little better, so the enemies did not change. A first version (the
  cheaper card added half its cost, bots fused into dear cards) won 29 and 21: a fused card must stay cheap to play.
- Tests: tests/suites/card_fusion.gd. Shots: fuse_page, fuse_pick, fuse_moment, fused_battle. Sims: `fuse`.

## Perfect timing (2026-12-22, Thomas: "give me those features as well")
- When a fight starts, a ring closes over each pair in the lanes, left to right. A tap anywhere (mouse, finger, Space or
  Enter) as it closes makes your unit hit harder (GOOD +10%, at least 1; PERFECT +25%, at least 2), or takes the same
  share off an enemy's blow while you defend (GUARD, PERFECT GUARD; it still lands for 1). A missed tap costs nothing. A
  tap too early spends that blow, so drumming on the screen does not pay.
- Each blow is shown when it is judged, then the fight goes on with its deaths and effects as before. Three or more, all
  perfect, is called out. Gold rings are your blows, blue ones the enemy's. Code-drawn, two code-made sounds, no art.
- Rules src/engine/timing.gd (EFFECT_ENGINE.md "Perfect timing"), the rings src/ui/timing_ui.gd, hooks in main.gd
  (timed_fight). The taps are saved with the pass that starts the fight, so resume, undo and replays play the same fight.
- Setting Settings > Gameplay "Perfect timing": On, Easier (wider, no early misses), Off. Adventure battles keep what they
  started with; also in Play local against the bot. Not in lessons, the guided adventure or puzzles, nor with battle
  effects off or instant enemy turns. A help line shows until four taps were in time; after five fights without one tap a
  notice says where to switch it off.
- The enemies' answer is AdventureRun.TIMING_ANSWER, Nexus only on Power Fantasy and above, Nexus and strength on
  Balanced (docs/balance/perfect_timing_2026-12-22.md). Sims: `timing`,
  `timing=<perfect>,<good>`.
- Giant bosses: a timed blow flies at the part you aim at and its damage shows there on the beat; the part's break and
  the giant's fall come once the fight is over (scenario `timing_giant`).
- Tests: tests/suites/perfect_timing.gd; real presses in the running game: tools/timing_check.gd (PC, phone sideways and
  upright). Scenarios `timing`, `timing_guard`.

## A rival on the road (2026-12-22, thread "Add a rival who races you"; Thomas: "another champion races you along the map, takes the rewards you skip, and fights you before the boss with everything they collected")
- On half of the 2-star and harder roads (Nightmares too; not guided runs, the ladder, boss rush or maps under 8 stops,
  nor before two adventures are won) another champion runs the same road. Before each of your moves their portrait
  stands on one of your next stops. Go elsewhere and they take that stop whole: a power, card, item, relic, support
  champion or gold, and a little Nexus health. Get there first and you win 10 gold, and they only pick up one thing you
  turn down there.
- In front of the boss that ends the road (a secret one too) they bar the way: a duel against their own deck with all
  of it, two copies of every card they took. Win and one of their powers is yours, with the gold they carried and a
  quarter of your Nexus back. Losing counts as any lost battle (a revive gives another try).
- Never on the same road as the Hunter: that one follows and punishes rest, the rival runs ahead and makes you choose
  what to give away. No portent, trial or guard on the duel, and it leaves no grudge.
- On the map: their portrait in a blue ring, a chip "RIVAL: KAITO, 7 TAKEN", blue pennants on the stops they took, a
  line on every next stop's card saying what going there gives away, a notice after each move, a blue flag on the run
  bar. The chip opens their preview: rules, what they carry, their deck. In battle a RIVAL stamp and their own lines.
  The end page keeps score per champion (profile "rivals").
- Rules src/adventure/road_rival.gd, screen src/ui/rival_ui.gd. All drawn in code from pictures the game has: $0.
- Setting Settings > Gameplay "Road rivals" (on). Run codes carry it (RunCode.FLAGS). An adventure turns it off with
  `"rival": false`.
- Shots: map_rival, map_rival_preview, map_rival_stop, map_rival_gate, map_rival_boss, map_rival_battle,
  map_rival_reward, map_rival_end. Sims `rival`, `rival=all`, `rival=race`: docs/balance/road_rival_2026-12-22.md.
- Tests: tests/suites/road_rival.gd.

## Champion showroom and the constellation remade (2026-12-22, Thomas: "Make all the changes unless it costs me")
- The champion page opens on a new first section, "Champion" (src/ui/champion_showroom.gd): the champion's own painting
  across the whole window in the light of its region (it leans a little with the mouse), its name, line, level and the next
  chapter of its Journey on the left, its six stars on an arc on the right, relics, treasure and Marks on a shelf at its feet.
  Every piece opens its own section. Chips I II III change the painting, name and line to that level form in place.
  The Gameplan section is still there as "Overview". Upright phones: painting and arc on top, the words under them.
- The constellation (src/ui/star_chart.gd): no oval frame any more; the whole painting stands in the sky, asleep in night
  blue and brighter with every star lit. Lit stars shine, light runs along the lines between them, all six set a halo turning
  behind the champion. Stars grow on big windows.
- Unlocking (star_chart.ignite): light runs to the star from the stars it hangs on, motes fall in, then it bursts with its
  power's name across the sky, the other lit stars answer and the next stars open. The sixth lights the whole map.
  Effects off or Reduce motion: the star is simply lit.
- No paid art or audio: the paintings, the painted effects (star_unlock, prestige) and the sounds were in the game already.
- Shots: showroom, showroom_new, showroom_max. Frames: tools/menu_fx_frames.gd only=star / only=star_six.
- Tests: tests/suites/champion_showroom.gd. Not seen on a real phone yet.

## Card frames for every region and rarity (2026-12-22, Thomas: "a fresh frame for each region and rarity, so a legendary looks legendary at a glance")
- Every region, Worlds Beyond set and pack (33) has a frame of its own material and ornament: Crimson Reach lacquer and
  thorns, Gearhaven brass and cogs, Thornwild living wood, Frostmere ice, and so on. The three Void War factions have one each,
  cards of no region wear plain steel ("wayfarer"), Gilded copies a gold one.
- Over it lies the rarity's trim: a small mount with a gem (common), silver and blue enamel (rare), violet spires (epic),
  blazing gold wings (legendary), a crown (champion). Board and lane cards show the same trim and the gem between their stats,
  so rarity can be read in a fight; board units carry their region and rarity now (main._unit_info).
- No paid art: tools/art/card_frames.py makes the pictures in code (relief engine frame_forge.py, shapes in
  card_frame_designs.py) into assets/card_frames (43 small pictures, about 90 kB each in the game). `only=<names>`, `sheet=<png>`,
  `--imports` after Godot has imported new ones, `--check` (in tests, needs no numpy).
- src/ui/card_frame.gd puts the pieces round a card of any size: one draw call for the frame, one for the trim, in place of the
  old rims, gem and ornaments drawn as lines. Pictures load on a thread (the old plain rim stands in for a moment); the store keeps
  24 on PC and 14 on phones.
- Only the parts of a piece that hold any picture are drawn (assets/card_frames/cuts.json, `--cuts`), and a board card no longer
  paints a filled box under its picture. Measured against main on the phone's Mobile renderer (lavapipe, 2400x1080,
  tools/frame_check.gd, median frame): battle 144 / 145 ms and 155 / 158 ms (new / main), card library 113 / 109 ms, 3-12% fewer
  draw calls, 6-8 MB more picture memory. tools/battle_board_perf.gd (OpenGL): PC 109 / 108 ms, phone 170 / 165 ms.
- Shots: tools/card_frames_sheet.gd (`only=`, `w=`, `page=`). Tests: tests/suites/card_frame_regions.gd, tests/test_card_frames.py.

## Living battlefields (2026-12-22, thread "Add living battlefields to lanes"; Thomas: "give me those features as well")
- In about a quarter of adventure battles the table is three lanes and the ground in them is alive: Burning (both sides
  strike half again as hard, whoever stands after the fight burns for 1), Frozen (strikes halved, the fight breaks the
  ice and the lane floods next round) or Flooded (leftover damage flows on to the Nexus). Thirteen patterns, most tied
  to regions; the board always shows what each lane becomes next round.
- You choose the lane: drag an attacker into it, or pick the unit and tap the lane. The AI (yours in sims, the enemy in
  the game) picks lanes and blocks with the ground in its sums.
- Never together with a Portent, in the guided adventure, in event fights, against the Hunter, a rival or a giant boss, or at the bosses of
  1- and 2-star roads. Rules src/engine/battlefield.gd, the roll src/adventure/living_ground.gd, the look
  src/ui/battlefield_view.gd.
- Pictures are crops of paintings the game already had, so no art money was spent. Idle frame time with the ground on
  screen is the same as without it (tools/battle_board_perf.gd, 1920x1080, about 58 ms on the cloud's CPU renderer).
- Setting Settings > Gameplay "Living battlefields" (on). Run codes carry it (RunCode.FLAGS). Sims take `ground`.
- Shots: ground_map, ground_preview, ground_battle, ground_attack, ground_full, ground_block. Tests:
  tests/suites/living_battlefields.gd, tests/test_battlefields.py; battle_fit_check and drag_check take `ground`.

## The run as a story (2026-12-22, thread "Turn the end-of-run page into a story"; Thomas: "Make all the changes unless it costs me")
- The end of a run is one comic page: up to seven painted scenes in the order they happened (setting out, the best turn,
  the toughest foe, how it ended, and the run's biggest other moments), your Nexus along the road with the scenes'
  numbers under the battles they happened in, and the final deck with a star on every card won on the road. A run earns
  a name ("Veyra the Hard to Kill"). Experience and rewards stand beside it; an upright phone stacks them.
- A lost run shows its close call and where it ended ("So close: it had 5 health left in Round 4"), and a run that paid
  no experience has its story too. Battles > Runs opens finished runs with the same page; older runs keep their recap.
- Best turn: the round with the most Nexus damage (and its share of the enemy Nexus), kills, level-ups, Ultimates, guard
  breaks and parts, a little more in elite and boss fights. Toughest foe: a won battle weighed by how low your Nexus
  got, its length and its rank; a foe that beat you once always wins.
- Pieces: src/engine/battle_tale.gd (Combat.tale, round by round notes no rule reads; AI copies have none, a resumed
  battle replays into the same tale), src/progression/run_story.gd (what the story says), src/ui/story_page.gd (how it is
  drawn), src/ui/xp_results.gd (the page). Pictures the game already has; nothing was bought.
- Shots: run_story, run_story_lost, run_story_long, run_story_history. Tests: tests/suites/run_story.gd, run_story_page.gd.

## A last stand before defeat (2026-12-22, thread "Add a last stand before defeat"; Thomas: "go for it as long does not cost")
- Once in every adventure, a battle you would lose gives you one final round instead: your Nexus holds at 1 and nothing
  breaks it, you attack first with full mana, your Ultimate is ready, your champion is back on the board, you draw a card
  more and your allies' Power and your damage are half again as high. Win in that round, or the battle is lost.
- It comes by itself with the first loss of a run, whichever way you lose (Nexus, empty deck, special victory). Fall and
  everything is as before: a revive retries the battle (without another stand), a foe may keep a grudge. Win and no
  revive is spent, and your Nexus is mended to at least half, as a revive would do.
- Not in the guided adventure or in battles outside adventures. Setting "Last stand" (Gameplay, on).
- Rules src/engine/last_stand.gd (EFFECT_ENGINE.md "Last stand"), run side AdventureRun.can_last_stand and
  finish_combat. No enemy number was changed for it. The bots' own final round is AIPlayer._last_stand (everything, then attack).
- On screen (src/ui/last_stand_ui.gd): the blow rings off the Nexus, LAST STAND slams in where the round's banner would
  be, the edges burn gold, FINAL ROUND on the table's middle line, a chip with the rules, the boss's music, a feat on the
  result screen, a line in History, the run's story and the defeat page. Auto pass never ends the round for you.
  All of it is code or art and sound the game had: no cost.
- Fixed on the way: the red glow of a low Nexus stopped at the page's margins and showed as a box; it reaches the
  window's edges now.
- A last stand you win is a scene of its own in the end page's story (RunStory.KINDS "last_stand") and earns "the Unbroken".
- Shots: last_stand, last_stand_falls; film `last_stand` in tools/anim_frames.gd; `laststand` in tools/battle_fit_check.gd,
  simulate_adventure.gd and balance_sweep.py. Numbers in docs/balance/last_stand_2026-12-22.md. Tests: tests/suites/last_stand.gd.

## Heist runs (2026-12-22, thread "Add a heist mode with alarms"; Thomas: "ok do all of them then")
- Two new modes under Play > Modes: Midnight Heist (after 1 adventure won) and Grand Heist (after 3; loot worth 1.8x, an
  alarm that bites harder). A job is a short map (about nine stops) in one of nine places, with a vault near its end.
- After every fight you win you may lift one of three pieces of loot: a silent one, one that adds 1 to the alarm and one
  that adds 2 and pays most. Deeper pieces pay more; the vault pays best. Fights add 1, elites and the vault 2, a fight of seven
  rounds or more 1 on top.
- The alarm makes the enemies ahead stronger: quiet (0-2), suspicious (3-5), searching (6-9: a guard on the board) and
  lockdown (10-15: two guards, two more mana gems), and every point past 2 adds 9% to their Nexus (in the Grand Heist
  their units and effects also get 3% stronger per point).
- From the second win on RUN FOR IT is on the map. While it is quiet you slip out without a fight; later the captain of
  the guard waits at the way out. Out with the bag: all of it is paid. Beaten for good: the bag is gone (experience and
  relics found on the way stay). Using a revive drops the dearest piece.
- Calming them down: Lie low at a camp (alarm -2, takes the stop) and one bribe a shop (40 gold, alarm -1).
- The bell and the sack are on the run bar, the meter on the map and the loot page shows what a piece would do before you
  take it. The mode's card keeps your best haul, and the end-of-run story has scenes for getting out and for what you dropped.
- With the other new features: a fight inside may have a mission or a wild monster and the vault's boss carries materials
  for the Relic Forge (yours even when you are caught, like the experience); a bounty's fresh tracks can lie on the way in. The way
  out is always a straight fight, there is no day and night, and a quick getaway brings the stronghold a share of its stone.
- Balance: docs/balance/heist_2026-12-22.md. Pictures: 14 OpenAI pictures, $0.60 (tools/art/heist_art.py).
- Shots: heist_start, heist_map, heist_map_quiet, heist_map_out, heist_sheet, heist_leave, heist_loot, heist_vault, heist_preview,
  heist_camp, heist_shop, heist_battle (frames=150), heist_out, heist_caught. Tests: tests/suites/heist.gd, tests/test_heists.py.

## Battles with a mission (2026-12-22, thread "Add battles with a mission"; Thomas: "go for it as long does not cost")
- About one battle or elite stop in five has another way to win than the enemy Nexus: Hold the line (last until Round n
  ends), Escort the caravan (it rolls a step each round, two when you hold more units; enemy strikes hit it instead of your
  Nexus), Stop the ritual (every enemy death puts out a candle), Break the gate (every hit on their Nexus breaks a plank, a
  big one two). Doing it wins at once and pays 12 to 25 gold on top. A failed mission never loses the battle: the
  ritual's beast or the gate's reinforcements come, the caravan is gone, and their Nexus is still there to break.
- Their Nexus is thicker in these battles (it stays the slow way), and hold and ritual foes get small reinforcements.
  Nothing of yours changes. All numbers per road difficulty: assets/missions/missions.json.
- Rules src/engine/mission.gd (battle config `mission`, absent = none, so saved battles replay), the road's side
  src/adventure/missions.gd (rolled from the seed; never at bosses, first battles, secret stops, golden, grudge,
  Hunter or rival battles, never with a portent or a living battlefield), what the AI makes of it src/ai/ai_mission.gd: the enemy races against Hold, strikes
  at the caravan while it can still fall, keeps its units home and trades less while candles burn, and chump-blocks for
  the gate; the bots on your side play for the mission as well.
- On screen: src/ui/mission_ui.gd, all drawn in code (a caravan on its road, candles round a circle, a gate losing
  planks, a line of shields), in the top bar or over your hand's room upright; a flag on the map stop, a section with the
  same picture in the battle preview, a line in the VS entrance, "ROUND n OF m", lines in the battle History and the
  result. Sounds are existing ones. No paid art or audio.
- With the last stand: the round it cuts short doesn't count for or against the mission, the final round does. The run's
  story has a scene for a mission done (RunStory kind `mission`, the words are "story" in missions.json).
- Setting Settings > Gameplay "Battles with a mission" (on). Run codes carry it (RunCode.FLAGS missions 32).
- Tests tests/suites/battle_missions.gd. Shots: scenarios mission_map, mission_preview, mission_intro, mission_hold,
  mission_escort, mission_ritual, mission_gate; film: tools/anim_frames.gd `mission_escort` / `mission_gate`; fit:
  tools/battle_fit_check.gd `mission=<kind>`. Sims: `missions` (as in the game) or `missions=mix` / `missions=<kind>` (every
  battle has one). Balance: docs/balance/battle_missions_2026-12-22.md.

## Battle drama: eight game feel effects (2026-12-22, thread "Add eight new game feel effects"; Thomas: "Yep please go head")
- Everything new is in src/ui/drama/, on or off with Settings > Display "Battle drama" (battle_drama: auto = full on a PC,
  light on phones; off with Reduce motion). None of it changes the rules, a save or how long the enemy waits.
- Weight by size: small units land lightly, from cost 5 up the neighbours are thrown up and rock, and the heaviest shake
  the table harder (card_weight.gd and card_entrance.gd had most of this; the wave and the shake grew).
- Units that react (unit_reactions.gd): they brace as a blow comes, flinch when a neighbour dies, the killer roars and its
  allies cheer; a unit at a third of its Health or less slumps and breathes fast.
- Deaths by cause (death_looks.gd): ash, ice, shadow, rot, shock, light or stone, from the region of what killed it, from
  Frostbite, or from a curse. A plain blow in a fight falls as before.
- Marks on the table (board_scars.gd): a big blow, an elemental death or a colossal landing leaves a painted mark in the
  table until the battle ends (14 at most, 7 in light; plain pictures under the cards, nothing redrawn each frame).
- Final blows (finishers.gd): the champion that struck last (else the one that leads the side) ends the battle with a
  blow of its own, built from its emblem, colours, movement (assets/champion_fx.json) and its region's element.
- Music that follows the fight (battle_music.gd): the battle track opens up with your Chain, goes thin and dull when your
  Nexus is nearly gone, and swells when your attack could win. Filters and volume on the music's own bus; no new tracks.
- Vibration patterns (haptics.gd): block, crit, chain, level-up, final blow, win, loss, chest and legendary.
- Rewards: a treasure stop, a boss's treasure and the Weekly Cache come in a chest you hold to crack open (reward_chest.gd,
  main.chest_on(), real game or main.chest_live); won gold pours into the purse (gold_pour.gd); the first legendary of a
  page holds its breath before it turns (reward_reveal.gd HOLD).
- Art: ten small OpenAI pictures ($0.44): eight table marks and the chest, assets/vfx/drama, from tools/art/drama_art.py
  (`--check` in tests/test_vfx_art.py).
- Film any of it with tools/drama_showcase.gd (`acts=die:<region>,fight,low,nexus,chest,finish:<champion>`, `drama=light`).
  Tests: tests/suites/game_drama.gd. Vibration and the music's filters have not been tried on a real phone.

## Battle drama, second set: nine more game feel effects (2026-12-22, same thread; Thomas: "Is more game feels yoy can add", then "Have all those excepted voices")
- All in src/ui/drama/ and all follow Settings > Display "Battle drama" (full on a PC, light on phones, off = as before). Nothing painted, $0: code, existing paintings and sounds made in code. No voices (Thomas).
- Camera (camera.gd): the page grows about the Nexus as the last blow falls, about the hero at an Ultimate, a nudge when a champion or a heavy unit dies, a slow push while a legendary stands. Off with "Screen shake". It only ever zooms in from the whole picture, so no edge shows; a redraw hands the zoom to the new page (on_page).
- Living hand (living_hand.gd, src/content/partners.gd): cards you can play stand a little higher and hop up when they become playable; picking one up lights the cards in hand and on the table that work with it (read from triggers, counters and what cards make; fit() is symmetric).
- Portraits (portraits.gd, drawn by hero_panel.gd): wince, gloat, relief, fall, triumph, and the picture cracks and darkens as its Nexus falls.
- Weather (weather.gd): sixteen kinds, one per element family, so a new region has one through its vfx.json "regions" row. It rises when a Nexus is under 60% and storms under 30%, a heavy blow blows it about, and it lies along the table's edges. On the adventure map too (full only), rising towards the boss.
- Mood light (mood_light.gd): warm gold when you lead, dark red when you trail, from Nexus and board; a band of light crosses when the lead changes hands.
- Journey (journey.gd, ground_sounds.gd): the token walks the road's own curve in steps, with the ground's sound (eight grounds) sinking in pitch towards the boss, dust in the land's colour, and footprints left on every road walked.
- Menus with weight (menu_weight.gd): a relic drops and locks into its slot, champion tabs and hub sections turn like a page (forwards or back), the six stars ring up a scale.
- Signature entrances (signature.gd): every legendary card (167 today) arrives in its own way the first time it is played in a battle. Sixteen ways in the region's element; choose() deals them out so that no two legendaries of a region share one (tested over every pack). A new legendary needs nothing. Yours replaces the showcase, the enemy's shortens its reveal: about half a second more.
- Instant replay (instant_replay.gd): after a win the battle's best move plays again at half speed between black bars; any tap, click, key or the back gesture skips it. By itself only for a great moment (score of 10, never two battles in a row unless a boss) and before the rewards; WATCH AGAIN on the victory screen for any good one; Settings > Gameplay "Instant replay" (great moments / only when I ask / off). It shows a copy rebuilt from the seed and moves; the real battle, its History, saves and records are never touched (KEPT). Real game only (main.replay_live for tools).
- With perfect timing on, its rings show a fight's blows one by one (timing_ui.gd _land): those blows now make units brace, flinch and slump, heroes wince and the table crack too, and the redraw after the fight still knows who struck whom (BattleFx.plan passes the whole fight to Deaths, Finishers and Reactions). InstantReplay.ringed carries what the rings took off the Nexus.
- Fixed on the way: the names on the VS picture could turn into white boxes, when a new battle emptied the letter sheets after the picture was drawn (main._clear_screen now redraws what stays on the screen).
- Films: tools/drama_showcase.gd acts land:<region>, turn, ult, partners, hurt, any legendary card id, foe:<card id> (the enemy plays it). Tests: tests/suites/game_drama2.gd.
- Not tried on a real phone: how strong the weather and the camera feel there, and the sounds on phone speakers.

## Champions that react (2026-12-25)
Thomas (from the list of game feel ideas): portraits that cheer, wince or look worried as the battle changes, with painted faces; he chose a face for every look, level-ups too.
- Every champion card (918: the card you play and everything it levels into) has three painted faces, happy, hurt and worried: art/faces/<card>_<mood>.webp, 320x440, 79 MB in all. The two hero panels of a battle turn to them: a wince when the Nexus is hit, a grin for a good hit or a level-up, relief, dread when the other side levels up, uses its Ultimate or brings out a colossus, and a face that stays for as long as the battle is nearly won or nearly lost.
- The portraits breathe, tremble when worried and glow when winning; on phones the face stands beside the Nexus gem instead of under it. Bosses and your champion wear the face that fits in their speech bubbles.
- Follows Settings > Display "Battle drama" (full, light, off = the old still portrait). A champion made in the studio has no faces and keeps its picture.
- Code: src/ui/drama/faces.gd (which face, how long), portraits.gd (the reactions), src/ui/hero_panel.gd (drawing). A hero panel costs about 0.5 ms a draw on the build machine, at most 30 draws a second while worried.
- Pictures: tools/art/champion_faces.py, one OpenAI edit of the champion's own painting per look with all three faces side by side ($39.50 for 942 sheets, 24 of them painted again because the sheet showed the rider and not the dragon: the WHO table names who to paint). Every face was looked at beside its card. Sheets: /mnt/project-files/art/faces/sheets.
- Tests: tests/suites/champion_faces.gd, tests/test_champion_faces.py; screenshot scenarios hero_faces, hero_faces_danger.

## The Encroaching Dark (2026-12-22, Thomas: "ya i go with encroaching dark as well")
- A slow campaign on the painted world map. After 5 adventures won the Dark wakes and takes two places; every third run it
  takes one more (at most 6), creeping to a place near those it holds. The first two lands (Iron Dominion, Thornwild) are
  never taken. A win at the place it reaches for turns it away for 9 runs.
- A place it holds gets darker every second spread: Dusk, Night, Midnight. Its roads give every enemy a Dark curse (two at
  Midnight; eight in all) and more Nexus, and pay more: +25/40/60% XP and rewards, +20/30/40% gold and one more choice in
  every reward. Three wins there (a Nightmare counts as two) free it. A win on a dark road also holds the spread back.
- A freed place gives gemstones, stardust and wild fragments, a story line, 24 runs of safety, and a dawn perk: a power
  its champions have in every adventure from then on (28 of them, one per place; the three places without champions of
  their own serve everyone or their neighbours). Freed again later, the perk goes to rank II.
- Five places freed open the road to the Heart of the Dark (mode kind `dark_heart`): lost bosses of the lands you freed,
  then the Unlit King. Breaking the Heart frees every place at once; the Dark sleeps for 8 runs and wakes a little
  stronger (+5% enemy Nexus a chapter, at most +20%).
- What it looks like: drifting smoke over held places, a trail of violet lights to the place it reaches for, sunlight on
  freed ones, wins as small suns under the crest; a banner with the lamps left; a panel with all of it; story moments over
  the map (a freed land's painting goes from night to day). On a dark road the map and battles stand in the land's own dark
  painting, battles play its boss music, and all music sounds lower and far away (filter, echo and pitch, no new files).
- Rules src/progression/encroaching_dark.gd (profile["dark"], hashed rolls), look and hooks src/ui/dark_ui.gd, numbers,
  curses, perks and stories from `python tools/encroaching_dark.py`. Runs carry state["dark"] and state["lasting"]; both
  work like the season's powers (never held). Shared run codes never carry either.
- Setting Settings > Gameplay "The Encroaching Dark" (on; not on the testing profile). Perks stay when it is off.
- Art: 28 dark paintings and the Heart (art/dark), 10 power icons ($1.27, OpenAI); the 28 perk icons are made from the
  region crests (tools/art/dark_art.py --perks), no cost.
- Balance: docs/balance/encroaching_dark_2026-12-22.md. Sims: `dark=0|1|2`, `dawn=1|2`.
- Shots: dark_map, dark_place, dark_next, dark_freed_place, dark_all, dark_heart, dark_story, dark_dawn, dark_run,
  dark_battle, dark_end. Tests: tests/suites/encroaching_dark.gd, tests/test_encroaching_dark.py.

## Expeditions (2026-12-22, Thomas: "send champions you aren't playing on missions, and they come back later with loot and stories")
- Play > EXPEDITIONS (also a tile on the world map): a board of five missions, each in a place of its own. Every mission
  takes 2, 6 or 12 real hours and up to 1, 2 or 3 champions, and looks for something (a playstyle, a theme, someone who
  knows the place). The right party moves the odds between a hard road, a good one and a great one; BEST PARTY picks one.
- Every adventure you finish brings everyone who is out 3 hours nearer. The board changes every 12 hours. One expedition at
  a time at first, two after 3 finished, three after 12.
- They come back with gemstones, stardust, fragments of their own, XP, now and then a relic or star crystal, and a story
  put together from the mission, how it went, their playstyle, the place and who they went with. Nobody ever gets hurt and
  a hard road still pays half. Playing a champion who is out calls them home; the others carry on.
- 84 keepsakes, three hidden in every place, painted; all three of a place pay a bonus. A bonus too when 5, 10, 25 ...
  different champions have been out: the point is that everybody gets to do something.
- Tied to the Encroaching Dark: a place it holds offers "carry a lamp", which counts as one win towards freeing it (never
  the last one, that has to be yours).
- Rules src/progression/expeditions.gd (profile["expeditions"], hashed rolls, nothing needs the internet), page
  src/ui/expeditions_screen.gd, missions, stories, keepsakes and numbers from `python tools/expeditions.py`. The story
  window is src/ui/story_panel.gd, shared with the Dark.
- Art: 10 sheets cut into 28 strips (tools/art/keepsake_art.py), $0.45.
- Shots: trips, trips_mission, trips_pick, trips_story, trips_stories, trips_keepsakes, trips_new. Tests:
  tests/suites/expeditions.gd, tests/test_expeditions.py.

## Your stronghold (2026-12-22, Thomas: "a home base you build up between runs, with a forge, a library and a war room that each unlock perks")
- Play > STRONGHOLD (a tile on the world map; the Stronghold, Missions, Stories and Keepsakes are one hub). A ruined keep
  above the clouds with three rooms of five levels. Every level unlocks a lasting perk for all champions:
  - Forge: 1 more item to choose from, shops 10% cheaper, relic levels 20% cheaper, supports bring 1 more item, and the
    champion starts every adventure with a random rare item;
  - Library: 1 more reroll, 10% and then 25% more champion XP, 1 more card and 1 more power to choose from;
  - War Room: see 2 more steps of the map, expeditions 2 hours nearer with every adventure, one more expedition, heal 2
    after every battle won with the Dark one adventure slower, and 1 more revive.
- Stone builds it (10, 20, 35, 55, 80 a level, 600 for everything): a won adventure brings 10, a lost one 4, a Nightmare 5
  more, a place freed from the Dark 25, an expedition 1 to 4. It has no other use. The end page says what a run brought.
- The painting shows what is built: three paintings of the same keep (ruin, rebuilt, grand) lie on each other and every
  room shows the one of its own level; building fades the room over in warm light. By the fire two champions who are at
  home are up to something, another line after every adventure.
- Never in trials with fixed progress (their start bonuses leave it out).
- Rules src/progression/stronghold.gd (profile["stronghold"]), page src/ui/stronghold_screen.gd, numbers, perks and words
  from `python tools/stronghold.py`. Art: 6 paintings (tools/art/stronghold_art.py), $0.27.
- Balance: docs/balance/stronghold_2026-12-22.md. Sims: `keep=1..5`.
- Shots: keep, keep_new, keep_built, keep_grand, keep_story. Tests: tests/suites/stronghold.gd, tests/test_stronghold.py.

## Enemies after the overhaul (2026-12-22, thread "Balance enemies after the overhaul")
- The enemy increase for Ultimates and Chains (AdventureRun.HEROICS_ANSWER) was tuned on Balanced only. On Power Fantasy,
  the default, max-star Nightmare runs fell from 76% to 51% won. It now has a row of its own there: 35% more enemy
  Nexus, no extra strength, on every road. Balanced went the other way: with
  giants, recruits, fusion, perfect timing and the last stand its Nightmare 8 (89%) and 5-star road (94%) were too easy, so
  enemies there get more strength (+48% and +24%). The player's side is untouched.
- `python tools/balance_recheck.py` measures both settings with every live feature on (simulate_adventure.gd `live`; a
  new feature adds its flag to LIVE there). Numbers and how to repeat: docs/balance/after_overhaul_2026-12-22.md.

## Day and night on the road (2026-12-22, thread "Add day and night to adventures"; Thomas: "ok do all of them then" to "the road moves from day to night. Nights are harder, pay better and bring out different foes")
- Every road of 8 or more stops goes from day to night and back: night falls after 4 to 6 stops, lasts 3, and dawn always
  breaks before the last boss. At night the enemy has a bigger Nexus and one more effect, night foes come out (20 of them
  with 12 powers of their own, 9 night effects), and a win pays 15 to 40 more gold and one more reward to choose from.
- A camp at night offers sleep until dawn, which moves every later night too; training, fusing or scouting there means
  walking on in the dark for the better pay. That is the choice the feature adds.
- On screen: nights lie over the map as a starry sky with a dusk and a dawn edge (src/ui/night_ui.gd), a chip counts down
  to the next change, the run bar's road has its nights in blue, paintings turn moonlit at night (Backdrop.set_night,
  a shader grade; scenes and the VS entrance are tinted), and the preview, battle bar and VS entrance name the effect.
  The run's story can have a scene "Won in the dark". The Encroaching Dark is another thing: lands on the world map.
- Rules src/adventure/day_night.gd; content tools/night_batch1.py (`--check` in tests/test_night_batch1.py), looks
  tools/art/night_looks.json (21 pictures, $0.53). Setting Settings > Gameplay "Day and night" (on), run codes flag 64
  (all eight of that byte are taken now), sims `night`. New players get it after their first win.
- Balance (bot runs, all features on): Power Fantasy loses 1 to 4 points of wins on normal roads and about 7 in Nightmares,
  Balanced nothing; all inside their targets but the hardest Balanced Nightmare, which was under it before
  (docs/balance/day_and_night_2026-12-22.md).
- Shots: day_map, night_map, night_preview, night_battle, night_camp; with the Encroaching Dark dark_night_map, dark_night_battle. Tests: tests/suites/day_night.gd; battle_fit_check
  takes `night`.

## The Relic Forge (2026-12-22, thread "Add relic crafting from boss materials"; Thomas: "ok do all of them then")
- Bosses drop materials and you design your own relic. Collection > Relic Forge: choose when it works (14 moments), what
  it does (15 runes) and how it is bound (9 bindings, stronger at a cost); a Crown Shard adds a second rune and makes it
  Legendary. More than 900 single designs, many thousands crowned. You name it, wear it like any relic, level it like
  any relic, and can melt it for half its materials.
- Six materials, one per group of regions, plus the Crown Shard (giants, secret bosses, the last boss of a Nightmare).
  The stop preview says what a boss drops, a notice says it after the win, and the end page pays it, also when the run
  is lost later. Two of one material trade for one of another.
- Rules src/progression/relic_forge.gd: a relic is only its id (`forge:<moment>.<rune>.<binding>[.<second>]`), built from
  tables, so nothing new is saved but the names (profile["forged"]). Page src/ui/forge_screen.gd, pictures
  src/ui/forge_art.gd: 45 painted pieces (tools/art/forge_art.py, 17 pictures, $0.74) put together for every design.
- Strength (tools/forge_sim.gd, bots at 1.3 enemy strength, 120 battles without a relic: 30% won, about 80 battles per
  relic): ordinary epics 35% on average, the best 46%; forged ones by moment 45% (35 to 52), by rune 38%,
  by binding 49%. So a forged relic is about as good as the best epics.
- Shots: forge, forge_crown, forge_yours, forge_yours_edit, forge_poor, forge_boss, forge_end; the forging moment:
  tools/menu_fx_frames.gd only=forge. Tests: tests/suites/relic_forge.gd, tests/test_relic_forge.py.

## Monster bounties (2026-12-22, thread "Add monster bounties across runs"; Thomas: "ok do all of them then")
- Quests > Bounties is a board with three posters. You track one monster, and every new adventure, with any champion, has its
  fresh tracks at two stops (three in its own land; a paw on the map, seen through the fog). Finish such a stop and you find
  a clue: it rules out wrong hunting tools and shows one of the monster's powers.
- From two clues on you can set out with the tool you think it fears. The hunt is a short road of its own: you meet the monster
  half way and again in its lair. The right tool takes its hide power away and puts cards in your hand that wound it deeply.
  A wrong one is crossed out for good, and you choose another for the lair. Fewer clues pay more.
- Slaying it pays fragments, gemstones, stardust and more, plus its trophy relic, and it comes back to the board later, stronger and worth more.
  A lost hunt keeps every clue. Ten monsters, six tools, ten trophies.
- How it differs: a giant is a mid-boss you happen to meet, a grudge foe is one that beat you, the Hunter chases you within a run.
  A bounty runs over several adventures and is about finding something out.
- Rules src/progression/bounties.gd, content tools/bounties_batch1.py, pictures tools/art/bounty_art.py (27 paid pictures,
  $0.86), pages src/ui/bounty_board.gd and src/ui/bounty_ui.gd. Setting Settings > Gameplay "Monster bounties" (on). New
  players get the board with their fourth win (intro_features.gd). Balance: docs/balance/monster_bounties_2026-12-22.md.
- The dark behind a panel that opens with its page now covers the whole window while the page slides in (confirm_panel.gd).
- Shots: bounty, bounty_gate, bounty_new, bounty_ready, bounty_champion, bounty_tracks, bounty_travel, bounty_clue, bounty_hunt,
  bounty_tool, bounty_preview, bounty_vs, bounty_battle, bounty_lair, bounty_end (`monster=<id>`). Tests:
  tests/suites/bounties.gd, tests/test_bounties.py.

## Wild monsters: three-way battles (2026-12-22, thread "Add three-way battles with monsters"; Thomas: "If you think of anything else to add in all areas please make the change")
- About one in ten battle stops has a third fighter: one of sixteen monsters that belongs to nobody, arrives in Round 2,
  attacks both sides at every Round Start and pays its own power (and 15 gold) to whoever lands the last hit. A tap on it
  sends your Nexus hits at it instead; the enemy hunts it too. It is angriest at whoever hurt it most.
- Only on battle and elite stops with no other special rule: never with a Portent, living ground, a giant, a grudge, golden
  or road rival's foe, the Hunter, in event fights, guided runs, a road's opening battles, at bosses, or before the third win.
- Rules src/engine/monster.gd (combat.monster, {} = none; free action `hunt`), the AI's hunt src/ai/ai_monster.gd, the roll
  src/adventure/monsters.gd, the data and the sixteen powers tools/monsters_batch1.py, the look src/ui/monster_ui.gd: a plate
  at the end of the centre line (upright: a strip over the table) with its painting, health, next attack and who hunts it;
  the lanes keep clear of it.
- The monsters wear paintings the game already had, and their power icons are cut from the same paintings: nothing was bought.
- Setting Settings > Gameplay "Wild monsters" (on). Run codes carry it (the last bit of the switches byte: the next switch
  needs a second byte). Sims take `monsters` and `monsters_chance=<percent>`. Balance: docs/balance/wild_monsters_2026-12-22.md.
- Fixed on the way: a unit hit at a Round Start while it still glided back from the lane stayed standing in the lane until
  the next redraw (BattleFx._home_of); a giant's plates could follow the last redraw's controls for a moment.
- Shots: monster_map, monster_preview, monster_coming, monster_battle, monster_hunt, monster_attack, monster_six,
  monster_taken, monster_vs (`monster=<id>`); film: tools/anim_frames.gd `monster`. Tests: tests/suites/wild_monsters.gd,
  tests/test_monsters.py; battle_fit_check takes `monster`.

## Living adventure map (2026-12-23)
Thomas: make the UI changes as long as they cost nothing. The adventure map is a landscape now instead of icons on a road; no art was bought.
- The land (src/ui/map_land.gd): each of the 25 painted regions has a horizon that moves slower than the road, its own ground and about ten things cut out of its own paintings (towers, ruins, trees, tents, lanterns, dragons), all made by tools/art/map_land.py from art/regions. Regions without paintings borrow the land with the same weather; generated roads pick one each run.
- Stops are places: you set out from a house, shops stand by a building, healers have a camp fire, treasure a chest, elites a ruin, the last boss the region's fortress. Roads are worn into the ground; the ones you walked and can take shine gold, so the route reads as before. Names, stops, taps and keyboard are unchanged.
- Who walks on it (src/ui/map_movers.gd, drawn in code): the Hunter with its hound comes along your road, the rival walks under their portrait with a pennant and a sack, foes with a grudge, hunted and wild monsters, golden foes and night foes pace behind their stops. Rules and taps are the old ones.
- Night, weather, footprints, fog and the Encroaching Dark lie over the land: the night covers the whole page, fires and lamps shine through it, fogged stops hide their place too.
- Settings > Display > "Living map" turns it off (the plain map). Phones without the art pack keep the plain map. Reduce motion and effects off stop everything that moves.
- Speed, phone renderer at 2400x1080 on the cloud's CPU (tools/frame_check.gd, render time): map 44 ms (plain map 27), with the Hunter 50 (31), at night 52 (35); a battle takes 50-52, the shop 53. The painting behind the page is not drawn while the land covers it.
- Tests: tests/suites/living_map.gd, tests/test_map_land.py. Pictures of any land: tools/map_shot.gd.

## Newer features one at a time, and goals for them (2026-12-23)
- Every feature of 22-23 December opens at its own moment on the new-player ladder: Ultimates and perfect timing inside the first adventure, the rest over the first eight wins, never more than four at once (assets/intro/features.json). Two defeats count as one win. "Open everything now" (Settings > Guide) skips the wait. Saves from before the ladder, the sandbox and shared run codes keep everything.
- The first time a feature is in front of you a card explains it: picture, name, two sentences. One per visit; on the map the nearest one first, and what can wait leaves two stops after the last card. Old saves see the cards too. Settings > Gameplay "Explain new features" or NO MORE TIPS turns them off; Settings > Guide keeps them all.
- Some 80 quests and achievements (daily, weekly, monthly and one-time) for every one of them, in their own Features list on the Quests page, and a dozen looks to earn (seven card backs, two tables, three Nexus gems). Hidden until their feature is open.
- Tests: tests/suites/intro_features.gd, feature_cards.gd, feature_goals.gd, tests/test_feature_goals.py. Scenarios: field_guide, field_guide_new, feature_card, feature_card_battle, feature_card_camp, feature_card_forge, quests_features.

## Bug and speed sweep before the release (2026-12-23)
Every feature of 22-23 December was on at once, and bots played whole adventures and every mode through the real pages (PC, sideways phone, upright phone, new and maxed players), closing and reopening the game on the way.
- New tools: tools/adventure_bot.gd (plays runs to their end by pressing what a player would; finds dead ends, battles that do not rebuild the same, runs that come back different, pages too big), tools/live_features.gd (switches on everything the real game has), tools/monkey.gd `live` / `live=new`. tools/tutorial_check.gd runs headless in half a minute now.
- Fixed: the enemy AI used up the battle's own dice while thinking, so a battle resumed from its save (or undone, or watched again) could come out differently; the automatic "go on" after a win pressed on during an instant replay; a replay kept running after its battle was left; a tap or a drag on a unit that had just left the board; the card that explains a new feature and the Encroaching Dark's story touching pages already gone; the champion tracker and the Ultimate button not fitting a small phone's battle columns; the legendary entrance's dark layer keeping the wrong size; the map stopping short of your next stop when the page took its size while it was still gliding (upright, the tutorial's ring had nothing to ring); the tutorial's coach box hanging over the lower edge on a sideways phone.
- Memory: one small class inherited from a class inside another script, which makes Godot keep the parsed source of everything that script uses (15 MB); the letter sheets had their limit per face since the interface font came (now one limit for all, about half on phones). A walk through every page and a battle on the phone layout peaks at 1,205 MB (2.6.7: 1,164; before these two: 1,390).
- Saves of 2.6.7 load and play on, runs in progress too. A battle left half way in 2.6.7 can go on a little differently: that version kept no copy of the card numbers with the battle, and it had the dice fault above.
- Speed on the cloud's phone renderer against 2.6.7: battles the same (67 and 64 ms; on the PC layout 52 and 53), pages open as fast (49 pages in 8.4 and 8.3 s), the living map about 10 ms slower than the plain one was, still cheaper than a battle.
- Tests start from clean shared saves now (run_tests.gd SHARED_SAVES), so none depends on what an earlier one left. Tests: tests/suites/sweep_fixes.gd, memory_caps.gd.

## Clean-up pass over every screen (2026-12-23)
Every screen (238 set-ups) was photographed on PC, phone sideways and phone upright with everything switched on, and what crowded was joined, moved or left out. No feature was removed: what left a bar is in a hover, a tap or a long press.
- Battle: rules that hold for the whole battle (enemy effect, night, trial, Portent, ground, a quiet alarm) share one BATTLE RULES pill with a gem each; upright it folds further into INFO. Warnings (the enemy's next move, a golden foe's last round, a loud heist) keep their own chip. The round pill hides where the table already says the round; bubbles, pets and guard bars keep clear of each other.
- Map: one row of notes (Hunter, night, tracks, secret stops), a stop shows its most important badge and the rest in its card, notices sit over the run bar's road, the upright run bar fits its numbers. The TRAVEL card is placed from its real size (tools/stop_popup_check.gd 0 failures at 1920x1080).
- Stop preview: name on the picture, stakes in one row of chips, night gold added into the gold chip, one line for the deck.
- Rewards: SYNERGY, BOND UP and GILDED stand between a card's Power and Health, one above the other; item names never break inside a word.
- World map: curses fold behind one button (the ones you chose stay visible); STRONGHOLD says what is ready in its own line.
- Hubs: tabs that wrap share the lines evenly upright; Relic Forge materials, Gilded page, constellation currencies and the tournament table fit upright; at most two notices at a time.
- Tests: tests/suites/clutter_cleanup.gd. Pictures with everything on: scenarios busy_* (src/dev/busy_scenarios.gd), `tools/scroll_check.gd -- <w> <h> [touch phone] look shots=<dir> busy_map busy_battle ...`.

## Last balance check before the release (2026-12-23)
- Every road was played again with everything in main switched on (docs/balance/final_recheck_2026-12-23.md). All hard roads and Nightmares are in their range on both settings.
- Enemies answer a finished stronghold with more Nexus (AdventureRun.KEEP_ANSWER, up to +60% on Power Fantasy, +70% on Balanced, by how much of it stands). Without it four roads became too easy or nearly so.
- Balanced roads of 1 and 2 stars: enemies +48% strength (was +24%) for champions with star powers.
- A freeze fixed: Hive drones with Brood doubled their stacks with every death until a Round End never finished; keyword stacks stop at 999.
- tools/balance_recheck.py plays a new player's roads with only the features open by then; keep_nexus= and keep_power= try other numbers.

## Last pass on the final version (2026-12-23)
- With the clean-up and the balance changes in: 13 more bot runs in the three layouts, the eight saves of 2.6.7, the battle layout, the tutorial and random presses. No dead ends, no freezes.
- Fixed: WATCH on a recorded battle whose content pack was switched off or deleted since opened a battle page without players (main.missing_in_battle; it now says why); the timer of a feature card asked for a run that had just been left; the relic picker looked up the name of a champion that is not loaded. Tests: tests/suites/sweep_fixes.gd.

## Release 3.0 (2026-12-23)
- main.VERSION and project.godot config/version 3.0, notes in docs/releases/3.0.md (with the system requirements block). Holds everything merged since 2.6.7: the UX, game feel, AI and refactor rounds of 18-19 December (PRs 451-477), the UI overhaul (478-483), the new features of 22-23 December (484-510), the clean-up and the bug sweep (511, 512) and the last balance check. Thomas (22 Dec): "once all these are done then push the deployment".
- Sizes of the trial build: APK 78 MB (2.6.7: 67), phone art pack 91 MB (81; new pictures, so phones download it once more), phone music pack 41 MB (the same music id as in 2.6.7, so nobody downloads it again).
- Checked: four battles left half way in 2.6.7 (rounds 3 to 7) resumed in 3.0 with the same boards, hands and dice, and their runs were played to the end by tools/adventure_bot.gd; so was a run saved on the map. 2.6.7's own menu offers 3.0 with its buttons on the screen, on PC and phone.
- Fixed on the way: a tap on a card that had just left the hand raised a script error (battle_board.use_hand_card; tests/suites/sweep_fixes.gd).

## Sharp pictures on phones, 3.0.1 (2026-12-23)
- Thomas, on his phone: "Why is the art quality bad". The paintings are fine (704 px and more in git); the phone download held cards 184 px wide at quality 50, and the champion page of 3.0 draws one across the whole screen, seven times bigger than its file.
- He chose "Sharpen everything": champions 704 px, other cards 352, relics 320, powers and items 256, whole-screen paintings 960-2048 (tools/android/stage_project.py). The phone art download grows from 91 to about 291 MB; the APK stays at 78 MB. No new paintings, no art cost.
- Phones now pick their card copies by real screen pixels (WindowFit.phone_art_scale), as PCs do.
- The big download comes in 16 MB pieces: it heals a broken connection by itself and goes on where it was after a stop or after closing the game.
- Memory of the phone walk (tools/memory_walk.gd, before and after): 1,175 to 1,301 MB at the highest. Not seen on a real phone yet.
- PC pictures are unchanged (cards 528 px in the zip); its champion page stretches them about 2.4 times at 1080p.

## The 3.0 features on a phone (2026-12-24)
- Thomas asked to polish 3.0 from his phone. Looked at the living map, Ultimates, tap timing and the stronghold at 2400x1080 and 1080x2400 with the phone layout, and fixed what was confusing. No paid art.
- Ultimates: on every sideways phone the button had shrunk to a small unlabelled portrait, because the deck pile's row was counted three times too tall before the page was laid out (BattleScreen.pile_height). It is full size with its word again. On touch the first tap opens a card (UltimateUI.Card: what it does, how it charges, UNLEASH IT), the enemy's too. "ULTIMATE READY" in the top bar was the enemy's and now says so.
- Tips on a tap: rule chips, the boss's guard, the mission strip, your chain and the stone you hold did nothing when tapped (their words waited for a long press). They answer a plain tap now (meta "tap_tip", TouchInput.tap_tip).
- Tap timing: a phone shows the ring and hears the finger late, so taps on touch are judged 45 ms kinder, and after 6 taps by how late this device really is (timing_taps in the profile, TimingUI.lag_of, never over 0.1 s). Until four taps were in time everything runs 1.5 times slower. One ring is bright at a time; the skulls, damage numbers and crossed blades under the rings are gone while they close, the turn button steps back, and a tap just after a missed blow says TOO LATE.
- Stronghold: sideways the room's name stays above the list, built levels take one line (their story on a tap, or right after building), so the next level and its price are in view. A notice says what a new level gives.
- Living map: grounds are lit up to a set lightness (MapLand.lift_of; most were nearly black), and the map goes on behind its notes up to the run bar, so no stop is cut in half on open land (MapPan.show_over). The notes' chips are solid.
- Cost on the phone renderer in the cloud (median ms, before and after): map 56.0 and 54.9, with the Hunter 62.9 and 60.2, stronghold 47.2 and 44.1, battle with Ultimates 66.4 and 56.0: no slower. Not seen on a real phone yet.
- tools/timing_check.gd knows the device's delay and has a "too late" play; 1200x540 phone is the same layout as 2400x1080 at a quarter of the drawing. Tests tests/suites/phone_polish.gd and perfect_timing.gd.

## Attack controls (2026-12-24)
- Thomas, on 3.0.1: a buff spell cast while an attack was lined up sent everyone home again. True for every spell, unit and equipment (main._do threw the line-up away after each move). Now the attack, its challenges, its lanes and lined-up blocks stay; only what can no longer happen drops out (a recalled or stunned unit, a challenged enemy that left, a new round). CANCEL on a picked spell and taking a move back keep it too.
- Everyone at once: swipe up on the empty table around your units and all of them go into the lane, or sweep one unit sideways over the others to pick them up. The empty lane dragged down brings them home. "Attack with all" stays.
- Then the enemies: drag one onto your Challenger (or a Vulnerable enemy onto any attacker). Enemies that can be chosen glow after the attack is lined up; dragging across changes them over, dragging back up lets go. Tapping works as before.
- Code: src/ui/attack_plan.gd; tests/suites/attack_plan.gd; tools/drag_check.gd does all of it with real mouse and finger events.
- Not yet tried on a real phone.

## Echoes: your winning decks come back (2026-12-24, Thomas: "decks you've won with come back as elite enemies")
- Every adventure you win leaves an Echo: the deck as it stood at the end with the items at least half of a card's copies wore, the relic, and the best universal powers of the run. At most twelve are kept, one per champion (the newest win, unless the old one came from a harder road). Won runs the run history still remembers (3.0 on) become Echoes too, once. Rules in src/adventure/echoes.gd; no UI there.
- In about four of ten later runs (surely after two without) an Echo that fits the road takes one of its later elite stops, with any champion. It plays your deck with your champion's Ultimate; on 1-2 star roads it also carries your relic, up to 5 stars your relic and best power, beyond that two powers. No other twist (Portent, mission, monster, trial, ground) joins that battle. Because a finished deck beats an elite card for card, it gets only 80% of the strength the road gives an elite (65% above 3 stars; Echoes.STRENGTH).
- Beat it: the elite's own reward, then one of the powers that run was won with, and the Echo fades for good. Lose to it: it stays and remembers, and no grudge foe comes of it.
- Its look: cyan half rings and a shade on the map ("YOUR ECHO"), its own line in the stop preview, "WON <ROAD>" on its painting, lines of its own, a scene in the run's story, a line on the end page, a tile on the Record tab. No new art.
- Opens after five adventures won (wins count and leave Echoes before that). Setting "Echoes" (Gameplay, on). None in run codes, the guided adventure, heists, bounty hunts and chained worlds.
- Goals: two achievements and a weekly quest (tools/feature_goals.py).
- Shots: echo_map, echo_preview, echo_battle, echo_reward, echo_settled. Tests: tests/suites/echoes.gd. Sims: `echo`, `echo=sure`, `echo=off`, decks in tools/echo_decks.json (tools/echo_decks.py), docs/balance/echoes_2026-12-24.md.

## Four small bugs from the test bots (2026-12-24)
- Sideways phone, an enemy attack with a three-line prompt: the battle page was 617 px tall in 600. BattleScreen.pile_height left out the room round a deck's stack (DeckStack.ROOM), so your Ultimate did not shrink enough. tools/battle_fit_check.gd has the state "the enemy attacks" (run it with `heroics`).
- MenuFx.pop asked a freed control what it is; GoldPour.pour and MenuFx.page_turns asked a page that was gone for its tree between two frames. Keep the tree in a variable before the first `await`, and check is_instance_valid before `is`.
- The Codex index is built on a worker thread. A battle started meanwhile adds derived cards to db.cards, and walking that table on the other thread ended the whole game. Anything that reads the card database on a thread takes `db.snapshot()` first.

## One extra a battle (2026-12-25, Thomas agreed to "bring them into an adventure one at a time")
- Chains (Momentum), Portents, living battlefields, missions, wild monsters and talking champions could all meet in one battle. Now a battle has at most one of them.
- The battle columns of a road are cut into stretches of two or more: the first is plain (champions and bosses talk, nothing else), then Chains, Portents and living ground take a stretch each, in an order the run's seed shuffles. Short roads fit fewer of them, long ones all. Inside its stretch a Portent or a ground is in every battle that has room for it, so a player gets to know it; elsewhere there is none.
- Missions (as often as before), wild monsters and golden foes can still take over single battles after the first stretch, and are alone there. Bosses, giants, grudge foes, Echoes, the rival and the Hunter have no extra beside their own rules; only they and the plain battles have speech bubbles.
- A boss's guard is thinner where nobody chains (5 plays for a boss, 4 for a mid-boss, instead of 8 and 6), because Chains were what broke it quickly.
- The stop preview says when a battle has Chains and what they pay. Ultimates, the last stand, trials, stop effects and day and night are unchanged. No feature is gone and there is no new setting; runs saved before this keep what they had.
- Rules src/adventure/spotlight.gd (state["spotlight"], main.spotlight_on()); tests tests/suites/spotlight.gd; shots chains_preview, chains_battle; sims `spotlight`, and `no_<feature>` leaves a feature out of `live`. Win rates: docs/balance/one_extra_a_battle_2026-12-25.md.

## Written banter and boss taunts (2026-12-24, Thomas: "Can you try written one first")
- Champions talk to each other. When a champion is played and another stands on the table, friends hail each other and enemies challenge: 238 exchanges between 226 pairs who know each other, and five lines for each of the 297 champions for everyone else. A line or a pair's words are heard once an adventure; after that the champion's own play line comes as before.
- Your champion answers a boss when the battle opens. The boss that ends the road gets its challenge; a boss that is a champion yours knows shares words with it instead.
- Bosses taunt: when one blow takes a fifth of your Nexus or more, when a champion of yours falls (by name) and when their guard breaks. Each once a battle, at most one a round, never over other talk. All 179 boss stops have lines of their own now (60 before).
- Bosses remember: one that beat you greets you with it, one you beat does too (every other meeting, so their own opening line is heard as well). Profile key boss_meets, part of save transfer.
- Bubbles show the speaker's face, are as wide as their words, stay on their own side of the table and step round units, cards, mana, dials and each other. The setting "Speech bubbles" turns all of it off.
- Written only: no sound, no paid art. Lines sit in assets/dialogue/banter.json and boss_lines.json by champion and moment, so voices could be added to them later.
- Code: src/ui/battle_talk.gd (moved out of battle_screen.gd), src/content/banter.gd; tests/suites/banter.gd, tests/test_banter_lines.py. Shots: banter_foes, banter_allies, banter_boss, banter_taunt.

## Stronger, more unique star powers and bonus stars (2026-12-24)
Thomas: "have a look at all the star powers for champions and make them more powerful and unique with dynamic effects and gameplay styles that fit the theme", then "All star powers and bonus stars get buffs".
- All 1,782 star powers of the 297 champions are stronger. tools/star_boost.py raises the numbers a star prints (never what it costs you); tools/star_dynamic/<pack>.py holds a design for each champion: "every 5th equip is a masterwork", thresholds that open a new rule, effects that read the board, and stars that let you choose. Signature items give +1|+1 more.
- New effect `choose_one`: 75 star powers offer two or three named options during the battle (panel with the star's picture, AI, prestige and puzzles know it).
- Meters: a star that counts shows how far it is under your deck pile ("Masterwork 3/5"), and any champion can find such a star as a guest star.
- Bonus stars (tools/bonus_stars_pass.py): Blessing puts an item on two key cards instead of one, Bounty gives 2 rerolls and two run perks instead of 1 and one, and every Discovery, Wonder and Legend number went up.
- Found on the way: a redesign that forgot to raise its own counter (Veyra's 6-star) would have read 0 for ever; tests/test_star_dynamic.py now looks for that on every star.
- No new pictures were needed. Tests: tests/suites/star_dynamic.gd, tests/test_star_dynamic.py; screenshot scenario star_choice.
- Enemies answer the stars (AdventureRun.STARS_ANSWER, enemy rules 18): up to +60% Nexus on Power Fantasy and +50 to +100% on Balanced with six stars lit, none without stars; the hardest Balanced Nightmares also get 5% strength. Max-star runs had gone up by 3 to 13 in 100; every max-star road is back in its range (docs/balance/dynamic_stars_2026-12-24.md).

## Release 3.1 (2026-12-24)
- main.VERSION and project.godot config/version 3.1, notes in docs/releases/3.1.md. Holds everything merged since 3.0.1: Echoes (PR 517), stronger star powers and bonus stars (518), the 3.0 features on phones (519), attack controls (520), four small bugs (521) and written banter with boss taunts (522). Thomas, asked whether to release all of it as one update: "Yes please do".
- No picture, sound or phone size changed since 3.0.1, so phones keep the card art and music they have.
- Found by resuming saves of 3.0.1: half-played battles against an enemy with a deck of the content (not a card list of its own) started again after any update. The battle keeps a copy of that deck, a save file sorts the keys of what it holds, and a deck is shuffled from its key order. BattleFreeze.battle_db now lays over only the entries that changed, so an unchanged deck stays the database's own. Still open: a deck that itself changes in an update deals in another order (KNOWN_ISSUES.md). Test: tests/suites/battle_freeze.gd.
- Found by the bots: on an upright phone with three champions in the deck the battle page was up to 83 px too wide. The deck's words reported 1 px (wrapping just turned off), so the champion tracker beside them got too much room (BattleScreen._deck_pile). `tools/battle_fit_check.gd -- 1080 2400 touch phone heroics champions` failed before and passes now.

## Champion ratings (2026-12-24)
Thomas: "Can you put rating of power levels of each champion and their overall powers and rating of their difficulty of play as well".
- Every champion has three ratings: overall power (0-10 and a letter, S to D), the strength of its star powers (0-10 and a letter, kept per star set) and how hard it is to play (1-10: beginner 1-3, intermediate 4-7, expert 8-10).
- They stand on the champion's page (a press opens the Overview, which says what each was measured from), as a letter on every portrait and in the words of the adventure's champion choice. The champion list can be sorted: strongest, best star powers, easiest, hardest.
- They are measured, not opinions: tools/champion_ratings.py plays 48 runs per champion with the game's own settings (Nightmare: The Ashen Road with every star, without stars and with a careless player; Nightmare: Crown of Ash with every star), scores each run by how far it came and how healthy its Nexus stayed, takes out what is only luck and marks everybody by their place in the whole roster (the middle champion is a 6). Star powers are marked by what a champion reaches with them, less three quarters of what it manages alone. Difficulty is the champion's skill level, placed inside its band by what its cards ask you to know and decide and by how much careless play costs it.
- The runs play on GitHub (.github/workflows/champion-ratings.yml, started by pushing a changed tools/champion_ratings_plan.json); raw results are in tools/champion_ratings_runs.json.
- Found on the way: on a phone held sideways the words of the showroom were never really shortened when the column was too tall (a wrapping label keeps its old height until its text is laid out again), and the champion filters took four rows.
- Broken battles the runs found, fixed here: (1) a move that set off more than 500 effects stopped the battle for good (Combat.error; the turn button went dead). Now what is left after 2,500 fades away and the battle goes on (`chains_cut`). (2) Celandine's Chimes grew into the thousands with six stars: a deck holds at most 200 (Combat.CHIME_ROOM, rules 8). (3) Feaster of Names offered and revived itself, or another Feaster, without end: new target `weakest_other_follower`. (4) Osbert's signature relic drew into a full hand and burned his deck by round 3: it draws only when there is room. The rating runs now report every cut or stalled battle.
- Star sets 2 and 3 are rated too (2026-12-25), on the same scale as every champion's own set. The star set page compares the sets (RatingParts.sets), and the champion's page, portraits and sorted lists show the rating of the set in play. On average the spare sets come out a little above a champion's own (6.6 against 6.0). Broken battle found on the way: with Anselm or Drystan the AI cast a free unit and a free recall for each other without end; after 100 cards in one round it now attacks or passes (AIPlayer.MAX_PLAYS, tests/suites/ai_endless_plays.gd).
- Tests: tests/suites/champion_ratings.gd, tests/test_champion_ratings.py; screenshot scenarios champion_ratings, roster_ratings.

## Three star sets for every champion (2026-12-24)
Thomas: spare star powers and bonus stars that fit how each champion plays, "three for all champions", with the cards changing to match, and "watch power level".
- Every one of the 297 champions has three star sets now: the stars it had (set 1) and two spare sets, each with a play style of its own (a removal set for a spell champion, a wall for a brawler...), six star powers, five bonus stars, two to six changed cards in the starting deck, a signature card and a painted battle effect. 3,564 new star powers, 594 new cards.
- A star lit once is lit in all three sets, so trying another set costs nothing. Sets are chosen outside an adventure: STAR SET on the constellation page and on the champion's page opens them side by side (how it plays, cards in and out, all stars); a run in progress keeps its own.
- Rewards and shops lean to the plan of the set in play, the deck page, gameplan and picture of the level-up follow it.
- Star powers wear the champion's own star pictures; the cards and battle effects are new paintings ($35.80).
- Every star was checked for having really happened in bot adventures (`starfires` in tools/simulate_adventure.gd). Found that way: "when a Knight kills" asked the fallen unit instead of the killer (also in two older texts: Arena Roar, Champion of the Sands), "when an equipped ally dies" never knew about the equipment, "when a Vulnerable enemy dies" listened to the wrong side.
- Designs tools/star_set_designs/, grammar tools/star_text.py, writer tools/star_sets.py; rules src/progression/star_sets.gd; page src/ui/star_set_picker.gd; tests tests/suites/star_sets.gd, tests/test_star_sets.py. Balance: docs/balance/star_sets_2026-12-24.md.

## One or two extras an adventure (2026-12-25, Thomas)
Thomas said yes to "a rival, a hunter, a grudge foe and an Echo can all turn up; I'd limit it to one or two per adventure, so each feels special".
- Before: every road of 3 stars and more had a rival or a Hunter, and a grudge foe and an Echo could join it (three at once at most). Now they are dealt together at the start of an adventure (src/adventure/road_extras.gd).
- A road has one of them. Roads of 20 stops and more (5 stars and up, Nightmares) have a second one about half the time, and then one of them travels (rival, Hunter) and the other stands at a stop (grudge foe, Echo).
- Whoever came on the last road stays away on the next one; the longer one has stayed away, the likelier it is. A feature that has just opened is likely to be next. With only a grudge waiting, it comes every other road, as before.
- The four switches in Settings stay as they were; one that is off is never dealt. Run codes carry the sharer's rival or Hunter in the same two flags, so codes keep their version and old ones still start.
- An endless run or a world keeps its chaser on every floor or chapter.
- Monthly quests for rivals and Hunters ask for two instead of four and three, because each comes less often.
- Tests: tests/suites/road_extras.gd.

## Favourites and "Surprise me" (2026-12-25)
Thomas said yes to four small extras; these are two of them.
- Favourite champions: a heart on every portrait of the champion list (on PC it shows while the mouse is over the portrait) and on the champion's page. Favourites stand first in every list a champion is chosen from: the champion list (with headings of their own), the champion choice of adventures and modes, duo partners and the arrows from champion to champion. Search, filters and sorting work as before inside both parts. They travel with an exported save.
- "Surprise me": a button beside PLAY on the home and in the world map's title bar (not upright, where the title needs the room). Three cards turn over: a champion you own, one of its three star sets and an adventure that suits its stars (Nightmares only with six stars and level 30). PICK AGAIN is free; SET OUT starts it with 50 extra gold and 25% more champion XP at the end, won or lost. The star set counts for that run only.
- It shows once a first adventure has been started and there are at least three champions and three roads to pick from, and not while an adventure is going.
- Rules src/progression/favourites.gd and surprise.gd (no UI), the heart src/ui/fav_heart.gd, the panel src/ui/surprise_panel.gd, main.start_surprise; the bonus is the reward profile's `surprise` {gold, xp_percent}. Tests: tests/suites/favourites_surprise.gd; screenshot scenarios favourites, surprise, surprise_home, surprise_map.

## Short settings pages (2026-12-25, Thomas)
- Settings > Gameplay, Power, Display and Controls show their everyday settings; the rest waits under an ADVANCED bar at the end of the page (`SettingsScreen._advanced`), which says what is in it and how many of those settings you changed. It stays open until you close it or the game. Nothing was removed and no key changed, so every saved value counts as before.
- `SettingsModel.EVERYDAY` names what stays in sight; any other key of `TAB_KEYS` is an advanced one. Controls splits by device: a phone sees touch options first, a mouse-only PC the keyboard. Sound, Accessibility, Updates and Saves were short already and show everything.
- The season tile on the world map opens Gameplay with ADVANCED open (`open_advanced`). Restore defaults still puts the whole page back, hidden settings too.
- Fixed on the way: the chosen power preset was gold letters on solid gold.
- Tests tests/suites/settings_advanced.gd (every setting has exactly one row); shots `tools/scroll_check.gd ... settings_<tab>_advanced`.

## Help for the weakest champions (2026-12-25)
Thomas agreed to "help for the weakest champions": the ones whose own star set rated lowest get stronger, nobody gets weaker.
- The 30 champions rated D (own star set below 4.0; Ulla, Durga and Garrow at the bottom) have more to one to three of their stars: tools/star_dynamic/lifts.py, applied last by star_rewrite.py. Pure additions, each in the champion's own words and with its own kind of unit.
- Why they lost: an empty or outnumbered board by Round 2 to 6, while their stars made units bigger that were not there. Most lifts bring one of the champion's own units each round or whenever its mechanic works.
- Four drew their own deck empty while winning (Madame Zell in every run she lost, Quenna in nearly every one, the Unburdened and Livia): their decks refill when they run low. Zell's Fortune "The Empty Chair" chained and burned her deck while her hand was full; it draws only when there is room now.
- Ratings are marked on a kept scale (tools/champion_ratings_scale.json, the roster as measured on 24 December), so a champion that gets better climbs and nobody else moves. Before, somebody always had to be last. `build <files> rescale` marks everybody afresh after a balance change of the whole game.
- Tests: tests/suites/weak_champion_lifts.gd, tests/test_star_dynamic.py, tests/test_champion_ratings.py. Report docs/balance/weakest_champions_2026-12-25.md.

## Enemy plans (2026-12-25)
Thomas: "How would enemy plans work", then "Ok" to the description.
- Every few rounds a boss or mid-boss announces a big move that lands next round. A strip beside its portrait shows the picture, "NEXT ROUND: FIRESTORM", what it does, what stops it and how far you are; a tap tells the whole plan. A unit it hunts is marked on the table.
- Stop it and nothing happens, and the boss is Vulnerable: its Nexus takes 50% more damage until the end of the next round. Get half way and the move lands at half strength. A move never takes your last point of Nexus health.
- 40 plans (three for each of ten groups of regions, ten for any boss; tools/enemy_plans.py), ten moves and six answers, stronger and harder to stop on harder roads. Every boss uses three, two of them from its region, dealt from the run's seed. Pictures are powers' pictures the game already had.
- One thing at a time: a boss with a Portent, living ground or a wild monster, a giant, an Echo, the rival and the Hunter have no plans. The chip about the enemy's next power steps aside while a plan is coming and is told with it.
- The computer player reads plans too, so the bots answer them. Setting Enemy plans (Gameplay), opens after 2 wins, an explanation card, two achievements and a weekly quest, a scene in the run's story.
- Balance, with and without plans (bots, every ninth champion, 26 to 34 runs a road): Power Fantasy 1-, 2- and 5-star roads and Nightmare 8 unchanged, 3-star 88 -> 85%; Balanced 88 -> 91%, 85 -> 88%, Nightmare 8 85 -> 82%, hardest Nightmare 65 -> 59%. Each change is one run or two, both ways, so bosses get no extra Nexus (Plans.ANSWER 0). The bots stop about 55% of the plans; a person who stops more has it easier.
- Rules src/engine/enemy_plans.gd, who has them src/adventure/plans.gd, look src/ui/plan_ui.gd. Tests tests/suites/enemy_plans.gd, tests/test_enemy_plans.py; screenshot scenarios boss_plan, boss_plan_half, boss_plan_mark, boss_plan_stopped; `plan` in tools/battle_fit_check.gd.

## Lethal and winning-attack warnings (2026-12-25)
Thomas: yes to "clear warnings: show when the enemy could defeat you next turn, or when you have a winning attack".
- What there was: an attack you had already lined up said "LETHAL if unblocked". Nothing warned about the enemy's next attack, and nothing said that you could win.
- A ribbon on your hero: red LETHAL NEXT ROUND (or THIS ROUND) when the enemy's attack defeats you even behind your best blocks, amber BLOCK NEXT ROUND when only blocking saves you, red DEFEAT NEXT ROUND when you fall before anyone attacks (an empty deck, a burning power). A hover or tap gives the numbers and what helps.
- Your attack: a gold YOU CAN WIN ribbon on the enemy's hero when an attack of yours wins whatever the enemy blocks, a Challenger's pulls included, and the words by the dial say what is left to do (swipe up, drag this one onto that one) until it is lined up. There is no button for it: Thomas had the attack-all button taken out. Lined up, it reads LETHAL without "if unblocked".
- While you block, the prompt and your Nexus say DEFEAT as long as what still gets through would finish you.
- Only the table counts. The sums run on a copy with blank cards for the enemy's hand and both decks, no enemy Snares, and Masks and Veiled cards read as what they look like, so a warning tells nothing hidden (the outcome preview had shown Snares and Masks through; fixed too). A card from the enemy's hand can therefore still beat a warning.
- A boss's announced plan (Enemy plans) is counted too, because it lands before the next attack; the ribbon's explanation names it and says whether stopping it would save you.
- Off in lessons, puzzles, replays and battles between two people.
- Checked over 56 bot battles of base starting decks: each of the 21 battles lost to an attack had shown the ribbon at the last decision, and all 14 winning attacks won when the enemy could not answer with a card. Red shows in about 1 round in 10, amber in 1 in 5. The sums take about 4 ms a move (one in twenty over 10 to 30), done after the redraw.
- Rules src/ui/lethal_watch.gd, screen src/ui/lethal_ui.gd; tests tests/suites/lethal_watch.gd; screenshot scenarios lethal_sure, lethal_block, lethal_win, lethal_line, lethal_pull, lethal_boss, lethal_plan, lethal_plan_win, lethal_defend.

## Bigger cards and one badge per unit on phones (2026-12-25)
Thomas agreed to seven ideas for clearer battles; these are "bigger cards on phones: more space for your units and hand, with less around the edges" and "group small icons on a unit into one badge you can tap to read".
- The phone boards give their height to what is on them (src/ui/phone_table.gd, pure sums). With no fight on, the empty lanes fold to strips and the units and hand cards grow; when units line up, the row they left folds and the lanes grow. Sideways on a 20:9 phone units are about 150 x 110 (were 126 x 92), attackers about 230 x 142 (were 156 x 96), hand cards 135 wide (were 120); upright, units use their whole width and are nearly twice as tall. The PC table is unchanged.
- On phones a unit wears one round badge (src/ui/effect_badge.gd) in place of the strip of icons: the thing that matters most, "+2" for the rest, a red rim when something on it is bad for it. A tap opens a list of all of it with names and rules words; the next tap closes it. It works while the enemy thinks and is never a move.
- The badge compares a unit with what its card comes into play with, not with the printed numbers: the enemy strength setting made every enemy look weakened.
- A swipe up in your empty lane takes all units along as well as one from your row, which units now fill on an upright phone.
- Beside the ribbons and boss plans merged the same day: the enemy's hero keeps the height its Ultimate's dial needs, names keep off the thicker frames of tall units, and the "Enemy attacks" note stands in the enemy's empty back row (upright) or your lane (sideways) instead of over an attacker.
- Checked with real touches: tools/touch_check.gd -- <out dir> phone (badge taps), tools/drag_check.gd, tools/battle_fit_check.gd in all four phone shapes (0 failures); redraw time and memory are level with before. Not seen on a real phone.
- Tests: tests/suites/phone_table.gd, effect_badge.gd. Shots: phone_crowd, phone_quiet, phone_effects.

## Blows by weight, small moments together, a final boss's own ending (2026-12-25)
Thomas picked these from a list of feel ideas: stronger hits for big units, faster small moments, a bigger boss finish.
- Checked first: weight by size, vibration and final blows existed, but a blow counted as heavy from 6 Power on. In real Power Fantasy runs the usual attacker has 17 to 21 Power (up to 90), so every blow was the same. src/ui/blow_weight.gd weighs a blow against the usual Power on the table: tap, solid, heavy, giant (about 24 / 48 / 20 / 8% of blows). Each has its own wind-up, reach, shake, frozen moment, stone, sound (a tap sounds light), knock-back and vibration. A whole attack takes about as long as before: taps are quicker, giants slower.
- src/ui/small_moments.gd: small effects of one kind (buffs, lights, keyword pops, draws) all start within 0.36 s however many there are, and the next move waits only until each has been read. Big moments (level-ups, casts, Ultimates, phases, heavy landings) keep their time. Measured with tools/feel_probe.gd at 1x, three seeds, two set-ups: the wait between your moves fell from a median 2.19 to 1.77 s and 2.24 to 1.76 s, a round from 8.0 to 7.1 s and 9.4 to 8.4 s, with no animation cut and no sound early.
- src/ui/drama/boss_fall.gd: the boss that ends a road (AdventureRun.is_final_boss) goes down in an ending of its own after your champion's last blow. Its painting rises over the darkened table, cracks three times, breaks into pieces of itself in its land's element, what is left of its army crumbles, and its name HAS FALLEN; then the usual victory. 3.7 s, a tap skips it, the boss's music plays on until it breaks. Not in replays, with reduced effects or with Battle drama off; fewer pieces on "light".
- No new pictures or sound files (the crack and the collapse are made in code). Tests tests/suites/blow_weight.gd, boss_fall.gd; film it with tools/anim_frames.gd `boss_falls`.
- Not yet felt on a real phone: the four strengths of vibration and the boss's.

## Simpler battle controls (2026-12-25, Thomas)
Thomas: remove perfect timing ("remove both, don't think it is needed") and "redo the health of enemies to match", no attack-all button "since I should be able to select all my units", and no challenge section "since I pull the enemy unit into battle".
- Fights play by themselves: no rings, no taps on blows or blocks, no setting, card, quests or achievements for them. src/engine/timing.gd stays only so battles saved or recorded with taps replay the same.
- No attack-all button in the lane and no Select all beside the ring. A swipe up on the empty table or the empty lane sends everyone, and the lane says so. Key A does it on PC.
- The place across from a Challenger is a plain open one. Dragging the enemy onto your unit, or tapping both, is how you pick its opponent.
- Enemy Nexus is 10 to 30% lower for a champion with all its stars (less with fewer), so runs won are back where they were with the taps: docs/balance/no_taps_2026-12-25.md.
- Checked: tests/suites/old_taps.gd, attack_plan.gd; tools/drag_check.gd (touch in both phone layouts, mouse), battle_fit_check, tutorial_check, adventure_bot; not on a real phone.

## Quick length for every adventure (2026-12-25)
Thomas approved the idea of "a quick version with fewer stops, for when you only have a few minutes on your phone".
- Every adventure (base, Expansion 1, Worlds Beyond, Astralab, Nightmares) can be taken at its full length, which is unchanged, or quick: 7 stops with 3 battles on 1- and 2-star roads, 8 stops with 4 battles (one a mid-boss) from 3 stars on, instead of 13 to 28 stops.
- A quick road is made of the adventure's own stops: its opening, a column to gear up, a battle or an elite, a mid-boss, a camp and its own final boss. The run seed picks which, so it differs from run to run. The Hunter, the rival, giants, nightfall and hidden trails need the longer road.
- FULL / QUICK stands above START on the world map's panel and in the footer of the setup and picture pages, with the stops of each and what a quick run pays. The choice is remembered.
- It pays its part of the finish XP and rewards, by its length (55% on the shortest roads, 30% on the longest). A win counts for unlocks, quests and Journeys. First-win rewards, reward slots, win marks, run records, Ascent levels, Echoes and a Nightmare's legendary relic need the full length, and a quick win never uses up the first-win reward.
- Run codes keep the length (version 3, written only for quick runs; older codes still read).
- Code: src/adventure/short_road.gd, src/ui/length_choice.gd; tests/suites/short_road.gd; screenshot scenarios quick_panel, quick_setup, quick_setup_prestige, quick_pictures, quick_map; sims take `short`, the adventure bot `quick`.

## The star set to start with (2026-12-25)
Thomas said yes to: "with three sets each for 297 champions, I'd mark one as 'best to start with' and say in one line how each set plays".
- The star set page opens with its sets side by side as cards: name, power and one plain line on how it plays ("Block with thorns; attackers hurt themselves on you."). One of them carries the mark "Best to start with"; its page says how often it won the test runs beside the other two. The table that compared the sets before is gone, its numbers stand on the cards.
- A champion with fewer than three stars lit whose best set isn't the one in play says so on the champion page: the set button reads "Start with set 2" and opens that set. The Gameplan uses the same plain line, and so does the "Surprise me" panel. On an upright phone the favourite's heart stands beside the champion's name: over it, it made the page 18 px taller than the screen.
- The mark is measured: every set of every champion plays 24 runs the way a newcomer would (Power Fantasy, a careless player; The Undercity at level 8 with one star, the Blood Pits at level 14 with three). 70% of the choice is how those went, 30% how good the set is in the end; the champion's own set wins a draw. tools/champion_ratings.py (START_TESTS, starts), in the ratings file as `start`.
- The 891 lines are written by hand: assets/star_sets/how_they_play.json. Reader src/content/star_set_guide.gd, page src/ui/star_set_picker.gd. Tests tests/suites/star_set_guide.gd, tests/test_star_sets.py, tests/test_champion_ratings.py; screenshot scenarios star_set, star_set_new, star_set_start.

## Keyword icons on the cards themselves (2026-12-25)
Thomas: "Can you display keyword icons on cards when played and in hand".
- In your hand (src/ui/keyword_row.gd, CardWidget.hand_row): the keywords were a word or icons about 10 px wide in the small row under the name, mostly under the next card or below the screen. They are now a row of pictures as big as an item's, over the name, in the middle of what the next card leaves open; one keyword alone has its name beside it. In a crowded upright hand, where only a narrow strip of each card shows, they go down its left edge under the cost, before the items. While a PC hand lies mostly below the screen they stand under the name ribbon. A lifted card shows them in the middle again. The opening hand has them too. Cards anywhere else (collection, shops, rewards) are unchanged.
- On the board, phones: a unit's keywords left the one badge and are a row of icons on the edge away from its Power and Health, what decides a fight first, a red ring round a harmful one, "+2" when they don't fit. The badge keeps statuses, items and a loss of Power or Health, so most units have none. A tap on either opens the list of it all.
- On the board, PC: the strip shows up to six icons (it was three, then "+n"), a little smaller when there are many.
- Checked: battle_fit_check, touch_check, drag_check and hand_drag_check in the three layouts (0 failures), idle frame, redraw time and memory level with before (battle_board_perf, PC and phone). Not seen on a real phone. No new art.
- Tests: tests/suites/keyword_row.gd, effect_badge.gd. Shots: keyword_cards, keyword_hand (eight cards), keyword_opening.
- With it: a battle page could be a few pixels too wide with six fighting pairs in the lanes, because the lines beside your deck (seeded cards, champions' counters, in the phone's bigger letters) made the left column wider than the table allowed for, and so did the sandbox's drawer. The lanes and the hand now give that width (main.left_extra, set in BattleScreen._build_columns). Check: battle_fit_check `seeded pairs`.
- Also from the adventure bot (`seed=3 runs=3 quick phone`, now 0 problems): on a sideways phone extra lines beside your deck could make the page 15 px too tall (the enemy's hero gives way now), and closing the game while the lethal watch was thinking gave an error. A hand card redraws its name ribbon and keyword row when they come onto or leave the screen as the hand glides (HandPeek._notification).

## What's new after updates (2026-12-25)
Asked by Thomas: "a quick picture tour after each update, so you can see what changed and try it".
- The first time the home screen shows after an update, a panel opens with one page per change: a picture of the real game, a title, a sentence or two and a button that goes straight to the thing (CHOOSE A SET opens your champion's star sets). NEXT, a swipe, the mouse wheel or the keyboard turn the pages.
- After trying something, the home screen has a small notice to go on with the pages left. Closing the tour ends it; Settings > Guide keeps the tours of the last three versions, Settings > Updates has a button for the newest.
- A player who skipped a version gets both tours, the newest first. A new player gets none, and a page about a feature that opens with wins says when it opens. With the feature tips turned off only the notice shows.
- Pages are small files in assets/whats_new (tools/whats_new.py): the next release (3.2) has eight: star sets, boss plans, win and lethal warnings, keyword icons, simpler battles, ratings, Surprise me, quick length; version 3.1 has four pages to read in the Guide.
- Seen working: the real game started as a copy that last ran 3.0 opened the tour, and a restart kept it on its page; real clicks, taps, swipes and keys on PC, sideways and upright phone layouts.
- Tests: tests/suites/whats_new.gd, tests/test_whats_new.py; screenshot scenarios whats_new, whats_new_last, whats_new_long, whats_new_notice, whats_new_guide.

## Everybody rated again (2026-12-25)
All 297 champions with all three star sets, 12 runs a test, after the battle changes of 25 December and the lifts for the weakest: 49,896 runs on GitHub.
- The letters and numbers are new, and the scale (tools/champion_ratings_scale.json) is this roster now. A champion can read lower than before without having changed: the letter says how it stands among the others, and the 30 lifted ones went past it. Nobody was made weaker.
- Of the 30 champions rated D before the lifts, 28 are out of it (Madame Zell S, Gilda, Ixa, Quenna and Hadda A; Ulla and Durga C); Garrow (2.2 to 3.7) and Hulda (3.0 to 3.5) climbed but are still D. Lowest now: Sol, Mae, Ostrag, Mirabel, Sythrix.
- The "Best to start with" marks are in (`start`): the champion's own set for 75 champions, set 2 for 113, set 3 for 109.
- The workflow plays 80 parts, 12 at a time: a part takes 27 to 60 minutes, everybody with three sets about four hours.
- Seen in the runs, not changed: 24 battles in 49,896 runs had a chain of more than 2,500 effects cut short (Celandine and Vaelkor most often); the battle goes on.

## Release 3.2 (2026-12-25)
- main.VERSION and project.godot config/version 3.2, notes in docs/releases/3.2.md, the tour's eight pages in assets/whats_new/3.2. Holds everything merged since 3.1: ratings (PRs 525, 526), three star sets (524, 540), one or two extras an adventure (527), one extra a battle (532, 541), short settings pages (528), favourites and Surprise me (529), simpler battle controls (530), bigger cards on phones (531), lethal warnings (534), enemy plans (536), blows by weight and the boss's ending (537), stronger stars for the weakest (538), quick length (539), keyword icons (542) and the picture tour (533). Thomas, asked whether to release everything as one update: "Yep".
- Checked on saves of 3.1: 172 of them, 152 with a battle half way (72 at elites, mid-bosses and bosses, 7 with taps of the old perfect timing in their moves): every one resumed where it was left, no battle restarted.
- Found by the bots: coins still in the air when the run bar was made anew logged "Lambda capture at index 1 was freed" (GoldPour keeps the purse through a weakref now). A line of banter heard just before the game is closed can be heard once more; the bot no longer counts that as a changed run.
- Found by the page checks: on a rich save the Cards page was up to 6 px too wide on a sideways phone; the purse now leaves the title bar a little earlier (`PURSE_SLACK` in menu_screens.gd). `simulation_all` in scroll_check plays the whole roster and never ends in the cloud: leave it out.

## Turn the tide (2026-12-25)
Thomas said yes to: "when you're badly behind, a small goal appears, such as 'defeat 2 units this round', and doing it draws a card and gives mana back".
- When a round starts and you are badly behind (a low Nexus while theirs is fuller, or a hurt one facing a much stronger board), a goal can appear for that round: defeat enemy units, damage the enemy Nexus, block, or play cards. It only asks for what you could do this round. Done: a card and 3 mana at once. Missed: nothing happens.
- At most two a battle, three rounds apart, never the same kind twice running, and only where nothing else is going on: no mission, monster, golden foe, Portent, living ground, Chains or giant, not in a last stand, not while a boss's plan is coming. Champions and bosses don't talk while a goal is up.
- It opens after the first win (its own explanation card and Guide entry), has a switch in Settings > Gameplay, two achievements, a weekly quest and a scene in the end-of-run story.
- How often: about one goal every other run on Power Fantasy at full stars, two or three a run on a Balanced Nightmare; bots do a bit more than half of them. Win rates with and without it are the same within luck (docs/balance/turn_the_tide_2026-12-25.md), so no enemy number changed.
- Rules src/engine/turn_tide.gd, where src/adventure/tides.gd, look src/ui/tide_ui.gd, numbers assets/heroics/heroics.json "tide". Tests tests/suites/turn_tide.gd; shots tide_goal, tide_half, tide_strike, tide_turned; clip tools/anim_frames.gd `tide`. No new art or sound files. Not seen on a real phone.

## Rare rewards you can feel coming (2026-12-25)
Thomas said yes to "exciting rewards: rare cards glow before the flip".
- What there was: every reward arrived face down and turned over left to right; powers, relics and items had a burst of light after the turn, the first legendary trembled before it. A rare or epic card did nothing at all, because card rewards counted every card as common.
- Now the plain choices turn first and the best one last. The backs of rare and better ones glow blue from the start; then the glow swells and climbs, blue for a rare, violet for an epic, gold for a legendary (it trembles, the others go dark), a bell a note higher at each colour, and the card turns at its height. A gold-foil (Gilded) card glows gold. Cards count by the rarity printed on them, also for "Pick for me".
- The wait: none for three plain cards, up to 0.4 s more for a rare, 0.65 for an epic, 1 s for a legendary; choices of one rarity swell together. A press or Enter runs the rest six times as fast and picks nothing, so a choice can't be taken before it has turned.
- Nothing gives it away any more: an item's name and words, a unit's item line and the coloured ring of a power's back wait for the turn.
- The relics of an opened Weekly Cache turn over the same way. The ring of bent air of a legendary's burst showed black when three went off at once (support champions, boss loot): only the first has it now.
- Part of Battle drama (Settings > Display): shorter with fewer sparks on light (phones), the old plain flips when off; reduced effects fade as before. Existing pictures and sounds made in code: no art or sound was bought.
- Code: src/ui/reward_reveal.gd (plan, Glow, Show). Tests tests/suites/reward_reveal.gd, game_drama.gd. Look: screenshot scenarios reveal_card, reveal_power, reveal_relic, reveal_item, reveal_upgrade, reveal_champion, reveal_loot, reveal_common, reveal_cache with `frames=N`. Not yet felt on a real phone.

## Music that follows the fight (2026-12-25)
Asked by Thomas (one of ten additions he said yes to): the battle music builds as you near a win and drops to a heartbeat when you are nearly beaten.
- There already was a quiet version of it in Battle drama: the volume and brightness of the track moved a little. Now drums join the track on its own beat, in three steps, as the enemy falls: a low drum, a march, then every drum with a swell and a crash when you can win (the same check as the YOU CAN WIN ribbon). A long chain of effects drives them too.
- Nearly beaten (your Nexus low, or the enemy's next attack sure to end you), the track sinks back behind a heartbeat that gets faster the less you have left, and the red edges of the screen beat with it. Both sides nearly down: heart and drums together.
- The drums know the beat of every battle and boss track (assets/music/beats.json, 83 tracks, worked out by tools/music/beats.py). The Final Revelation's boss music has no steady beat, so it gets the heartbeat and no drums.
- Drums and heart are made in code (tools/sfx/fight_layers.py, about 150 KB): nothing was bought.
- Settings > Sound > "Music follows the fight" (on). Off, the music plays as recorded.
- Measured on recordings of four tracks, with hitches of up to 120 ms thrown in: drums land within about 10 ms of the beat. Loudness from an even fight to a winning one rises about 9 dB, with no clipping. Never heard by a person on a phone's speaker yet.
- A clip of one battle from an even fight to the win: tools/fight_music_film.gd; single moods on any track: tools/fight_music_demo.gd.
- Tests: tests/suites/fight_music.gd, tests/test_fight_music.py, game_drama.gd.

## Combo finish (2026-12-25)
Asked by Thomas (his yes to the ten additions, "Combo finish"): when one move sets off a long chain, each hit looks and sounds bigger than the last, ending in one big hit with the total shown.
- Before: a chain's bolts were squeezed into a third of a second, a Nexus or unit hit five times showed one summed number, and the board's big words were a kill callout or the count of cards played.
- Now (src/ui/combo_finish.gd): five or more damage effects one after another in one move, 8 damage or more in all, land one by one, each a little sooner. A number beside the middle of the table counts the damage and the hits; every hit is bigger, louder and a note higher than the last and buzzes harder on a phone. Then a short breath, and the last hit slams into the middle: "31 DAMAGE, 12 HITS - TRIPLE KILL". Units that die fall when the hit that kills them lands. A combo that wins the battle hands over to the finishing blow, and the result page keeps "40 DAMAGE, 12 hits in one go".
- One spell that burns six units is one effect, not a combo; ordinary blows of a fight are none either, a Volley's blades are. Damage to your own side and hits a Barrier eats are not counted. The enemy's combos on you play the same way in red.
- How often: measured over 4,800 moves of played runs, 1 move in 50 with a combo champion, 1 in 300 to 1,600 with others. The whole of it takes 0.8 to 1.7 s up to the last hit, less at 2x and 3x; more than twelve effects share twelve beats.
- Settings: it belongs to Battle drama; off, or with Effects reduced or off, chains play as before. Phones show it too, with fewer sparks.
- No new art, sounds or voices were bought: the two sounds are made in code, the burst is the game's own.
- Tests: tests/suites/combo_finish.gd. Film: tools/drama_showcase.gd acts=chain,chain:kill,chain:foe,chain:end (new `frames=<dir>` for phone shapes, which the movie writer cuts). Not tried on a real phone.

## Cards pulled to their target, a landing for every region (2026-12-25)
Thomas approved "Better card play": the card pulls towards its target, then lands with a sound that suits its region.
- The pull (src/ui/card_pull.gd, aim_layer.gd): drag a unit or landmark over the table and your row makes room, its own place lights up in its region's colour, and the card is drawn in the harder the nearer it comes (a soft tick and a short buzz as it takes hold). It lands exactly there (battle_board.landing_place). The rest of a raised hand sinks out of the way meanwhile. A spell without a target is drawn to the middle of the table.
- A card that needs a target leans out of the hand and strains towards the target it has found; the arrow jumps the last bit. Letting go up to 34 px beside a target still hits it, which helps a finger that hides it; right on something that is no target, or over the hand, it never does. With reduced motion nothing pulls, the place still lights up.
- Landing sounds (src/ui/land_sounds.gd), made in code, nothing bought: 33 regions and sets, each with a mix of its own out of 19 materials (ice cracks, embers, gears that ratchet home, a splash, a music box...), in four weights: the dearer the card, the deeper, longer and louder. They play on top of the thud as the card hits the table. The region's recorded accent, which used to play as the card left your hand, now starts so that its loudest moment falls on the landing (assets/sfx/land_peaks.json).
- Landmarks now land with a thud, their region's sound and its element; they had none. A spell with a target throws itself: the card leans back and lunges, its bolt is made of its region's element, and the region is heard where it hits. Enemy cards do all of it too.
- Checked with real mouse and touch input in the three layouts: tools/card_pull_check.gd (0 failures). The sounds were checked by measurement (loudness, clipping, how far apart they are), not by ear, and nothing was tried on a real phone.
- Tests: tests/suites/card_pull.gd, land_sounds.gd, tests/test_land_peaks.py.

## Team Ultimates (2026-12-25)
One of the ten additions Thomas approved: "when two of your champions are on the board and both are charged, they combine for one huge move, which gives players a reason to try new pairs".
- The game already had one Ultimate a side (by playstyle and region) and duo bonuses (a passive for a pair chosen at the start). Team Ultimates build on both: any second champion in your deck counts (a support champion, a duo partner), and a named duo calls its move by its own name.
- 21 moves, one for each pairing of the six playstyles, plus each region's twist, so 297 champions make many thousands of pairs without a hand-made list (assets/heroics/team_ultimates.json, rules src/engine/team_ult.gd). It takes the place of the Ultimate: once a battle, free, and 3 more pips off a boss's guard.
- On screen: partners hang as small rings on your Ultimate (src/ui/team_ui.gd), its card offers UNLEASH TOGETHER or the Ultimate alone, and the two champions meet in a cut-in drawn from their own paintings. No new art, sounds or voices ($0).
- Where a second champion is chosen the pair's move is named (support offers, duo partners, run viewer). Collection > Team Moves (src/ui/team_screen.gd) lists all 21, who used them, and two of your own champions who could make the missing ones. Four achievements, a weekly quest and a card back; a scene in the run's story.
- Opens with 2 adventures won (assets/intro/features.json `team_ults`), after Ultimates. Setting "Team Ultimates". Frozen with each battle, so a battle saved half way goes on as it was.
- The AI waits a little for a partner that is nearly there and picks the better of the two (src/ai/ai_player.gd). Enemies in adventures have none.
- Balance: five roads played with and without it, none moved by more than luck (docs/balance/team_ultimates_2026-12-25.md), so the enemies got no answer.
- Tests: tests/suites/team_ultimates.gd. Shots: team, team_ready, team_card, team_three, team_foe, team_moves, team_support; film `tools/anim_frames.gd -- <dir> full team`; `battle_fit_check` and sims take `team` (`teamlog` prints every battle with a partner, `team_need=N` tries another charge).

## Risk it for more (2026-12-25)
- Thomas said yes to a double-or-nothing battle: "after a win, take your reward or fight a harder battle to double it". The reward page of a won battle or elite has a RISK IT button. It opens one page: who steps up (an elite of the road's own strength, with its powers) and what is at stake. FIGHT FOR IT starts the battle at once, KEEP MY REWARD goes back to the choice.
- Won: the reward stays open, a second one of the same kind follows it (without what the first one showed), and the first win's gold is paid again. Lost: the reward and its gold are gone and the Nexus drops to half of what it was, but the road goes on and no revive is used. Never the last stand, never the end of a run.
- How often: once on a short road, twice from 10 stops, three times from 18. Not at bosses, chased stops, heists or hunts, and not at the last stop of a road. An adventure can say `"risk": false`. The foe is one the road can deal anyway, picked by the run's seed, without any extra (portent, plan, living ground, mission).
- Both sides start the battle with 2 mana gems more (new side setting `more_gems`), so it is over sooner than an elite.
- It opens after three wins like the other newer features (card, Guide, settings switch "Risk it for more"), has a scene in the run's story, two achievements and a daily quest. No new art, sounds or voices.
- Rules src/adventure/risk_it.gd, page src/ui/risk_ui.gd, tests tests/suites/risk_it.gd, balance docs/balance/risk_it_2026-12-25.md.

## A choice of final boss (2026-12-25)
Thomas said yes to "Boss choices: near the end of an adventure, pick one of two final bosses, each with a different prize".
- Two bosses hold the last stop of a normal adventure: its own, and a challenger who ends another road about as hard (at most one star apart, Nightmares among themselves). The stop on the map shows both faces; a tap opens a page with the two side by side: picture, powers, second phase, deck, prize, DETAILS and FACE. You can compare them from the first stop on and choose when you get there.
- The challenger brings its own deck, powers, second phase, plans, lines and battle music. The stop keeps its place and its enemy Nexus, and pays what the end of the road always pays (its materials for the forge are those of the boss you beat).
- On top each boss has a prize of its own. One is something to keep: one more treasure to choose, one more relic (epic or better), or forge materials with a Crown Shard. The other makes the whole adventure pay 50% more champion XP, or 50% more of every currency. Quick runs have the two that pay by length.
- Opens with the fourth win. Setting "Choice of final boss" (Settings > Gameplay, Advanced). Shared run codes carry it. A scene in the run's story, one line on the results page, two achievements, a weekly quest.
- Not in: secret bosses (they stay secret and are never offered), generated roads and modes, hunts, the guided adventure, adventures made in the studio. No new art, sound or voice: every picture and boss was already in the game.
- Neither boss is the hard one: 34 champions in ten settings, each once against the road's own boss and once against the challenger (680 runs). Power Fantasy 95.9 against 96.5% won, Balanced with maxed champions 75.7 against 75.7% (the largest gap on one road, 6 points, is within chance). Bots played eight adventures through the real pages without a problem.
- Rules src/adventure/boss_choice.gd, page src/ui/boss_choice_ui.gd. Tests tests/suites/boss_choice.gd; screenshot scenarios boss_choice, boss_choice_map, boss_choice_far, boss_choice_details, boss_choice_duel, boss_choice_long, boss_choice_end.


## Personal goals (2026-12-25)
Thomas said yes to: "each champion offers a challenge for the run, such as 'win with 6 Beasts', with a reward made for them".
- On the first page of every road your champion offers two goals of its own, in its own words: a steady one that adds up over the battles you win (what its level-up counts, or its tribe summoned), and a feat for a single battle (that much in one fight, that many of the tribe on the board at once, the champion grown that big, or an elite or boss beaten by a certain round). You take one or none; missing it costs nothing.
- Reaching it earns the gift only this champion gives, a power for the rest of the road; a feat gives its stronger "II" version. 297 goals, quotes and gifts were written by hand (tools/personal_goals/*.txt); a champion made in the studio uses the line `*`.
- How many of something a goal asks for comes from bot runs of every champion with every star set (one star on a 3-star road, all six on a Nightmare), in between by the stars you hold and by how many battles the road has. Champions grow less below Power Fantasy, so that feat asks for less there. On Nightmares below Power Fantasy enemies have 20% more Nexus once you have the gift (50% on 9 and 10), because it won too many runs there; elsewhere it moved little (docs/balance/personal_goals_2026-12-25.md).
- Where you see it: the star note over the map, a chip in battle (it turns gold and says so the moment the goal is met), the run panel, the gift page after the battle, the run's story, a line on the results page and a number on the champion's Record tab. The first time a champion's goal is ever reached pays 10 fragments and 30 stardust.
- It opens with the seventh win for new players (feature card, Guide; the wins before it were full), has two achievements and a weekly quest, and a switch in Settings > Gameplay > ADVANCED. Not in heists, hunts, the ladder, boss rush, endless or the guided adventure, nor on maps with fewer than three battles.
- Rules src/adventure/personal_goals.gd, counting src/engine/goal_watch.gd, pages src/ui/goal_ui.gd. Tests tests/suites/personal_goals.gd, tests/test_personal_goals.py; screenshot scenarios goal_offer, goal_map, goal_battle, goal_gift (`champ=`, `goal=1`). No new art: gifts wear the champion's Mark.

## Victory picture (2026-12-25)
Thomas picked it from the list of ideas: "after a big win, save a picture of your champion, deck and best hit to share."
- A won run's end page has SHARE THIS WIN where COPY RUN CODE stood (the code is in the panel now, so no button more); so does every won run in Battles > Runs. Lost runs keep the code button.
- The picture (src/ui/victory_picture.gd) shows the champion in the form the run reached, the name the run earned, the road with its stars (or Nightmare, Ascent, prestige), the best hit with the card that dealt it, four numbers, the whole final deck, the run code and the date. Two shapes: Tall 1080x1350 (the first choice on phones) and Wide 1920x1080 (on PC). It is drawn from the run history, so past wins have one too.
- What dealt the best hit is new: a battle notes the unit, spell, landmark or power behind its biggest single hit (src/engine/battle_tale.gd `best`), the run history keeps the run's biggest (`best_hit`), the form and the difficulty. Runs from before today show the number alone.
- Saving and sending (src/ui/share_win.gd, src/save/picture_share.gd): a PC writes a JPG to Pictures/Realmsworn and offers SHOW IN FOLDER; Android puts it in the gallery (album Realmsworn, no permission needed) and SHARE opens the phone's own share menu with the picture, a line about the run and its code. The game itself sends nothing.
- A champion whose name starts with a title is called by it and the name now ("Marshal Ottavia the Swift", it was "Marshal the Swift"), here and in the run's story.
- Nothing was bought: no art, sounds or voices ($0).
- Tests: tests/suites/victory_picture.gd; the Android part runs for real on Android 10 and 14 emulators (.github/workflows/android-picture.yml, only when that code changes). Pictures: tools/victory_picture.gd; shots share_win, share_win_other.

## Reward helper (2026-12-25)
Thomas picked it from five ideas: "each card you're offered says in one line why it suits your deck, or why it doesn't".
- Before: an offer could carry a SYNERGY or BOND UP ribbon, which said that something fits but never what with.
- Now a line with a mark (green tick, gold dot, red cross) stands under every card, power, relic, item, upgrade and support champion, on reward, shop and draft pages: "Helps Tamsin level up", "Rewards your 7 spells", "Turns on Tough Bond I", "Fits your plan: Assault", "Needs healing, you have none", "Nothing in your deck builds on it". Hovering or tapping the line lists every reason found. It takes the ribbons' place, so nothing is said twice.
- How it knows (src/adventure/reward_reasons.gd): it reads the rules of the cards, never their words. Each entry gives and wants things (a kind of unit, a keyword, spells, healing, forging...); a reason is something one side gives and the other wants, between the offer and your deck, champions, stars, powers and relics. Then come Deck Bonds, the plan (synergy buckets) and plain facts such as how many copies get an item. The strongest reason speaks. Relics and treasures are for later runs, so they are judged by your champion and its starting deck. New cards need nothing written for them.
- Limits: it judges what works together, not raw strength: a big plain unit can carry a red cross and still be a fine pick. It doesn't pick for you and the odds of what is offered are unchanged.
- Checked over offers for every champion (`tools/reward_reasons_report.gd`): under 1 ms an offer, longest line about 55 letters. A face-down reward hides its line until it turns.
- Setting "Reward helper" (Gameplay > Advanced, on); off, the two ribbons are back. The guided adventure keeps its own guide.
- Tests: tests/suites/reward_helper.gd. Shots: helper_cards, helper_powers, helper_items, helper_allies. No new art or sounds ($0). Not tried on a real phone.

## A better version of the design, part 1 (2026-12-25)
Thomas asked for an overhaul of the design in all areas, then made it clear: "I want even better in current design in every way possible". So the look stays what it is and every screen gets a better version of it, in several small parts.
- Buttons and panels: cut corners with a fine metal rim, drawn by src/ui/plate.gd (a StyleBox; one saved mesh per size, no pictures). UITheme.button_plate, gold_plate, panel_box, plate and glass hand them out, so every page that used the theme has them.
- The end of a battle (src/ui/result_screen.gd): your champion's painting fills the window in its region's light, with VICTORY or DEFEAT in metal letters (src/ui/gold_word.gd), who fell, the feats, four numbers that count up, and SEE THE BOARD. Two champions are shown when the run has two. The table under it is not drawn once it is covered, so the page costs a phone a third less than before (43 against 66 ms on the software renderer, four runs in turn; the battle itself is level).
- Home: the champion you play stands in the painting with a name plate that opens their page; the loose fan of cards is gone. src/ui/champion_stage.gd is the stage the champion page, the home screen and the result share.
- Menu pages that had only the night sky stand before one of the painted backgrounds (main.PAGE_PAINTINGS), dimmed for reading.
- The deck pile's tracker line no longer widens a sideways phone's battle page.
- No new art, sound or voice. Tests tests/suites/design_overhaul.gd; screenshot scenarios victory, defeat, menu.

## Two champions on one adventure (2026-12-25)
Thomas asked for a way to take two champions with both star powers and both decks, half the adventure's XP each and no support champions on the road; then for the victory screen and other pages to suit it, every adventure to choose from as normal, Team Ultimates and fusions to work well with it, a synergy rating and recommended partners. One champion stays the main way to play.
- How it starts: "+ Partner" beside your champion on the world map (also on the setup page and in Twin Banners). Any adventure works. The choice is remembered per champion; nothing changes for a run with one champion. It opens with the seventh win for a new player; older saves have it at once.
- Rules (src/adventure/pair_run.gd): both starting decks with each one's star set, both sets of star powers, Marks, relics and starting items; of Nexus, gold, healing and rerolls the better of the two. One of the two is always in the opening hand. XP is split in half. A support champion stop is a Sworn Bond instead (an item for one of the two). A code shared by a pair starts a pair; runs saved before this keep the lighter duo they had.
- Partner page (src/ui/pair_ui.gd): the two side by side, a synergy rating from 0 to 10 with a letter from S to D and its reasons in words, the named duo bonus, the pair's Team Ultimate, the six best partners on top, and "Best match first" for everyone else.
- Synergy (src/content/pair_synergy.gd): what one of them makes that the other pays off, shared playstyle buckets, how many cards of each deck suit the other, playstyles and mana curve. No hand-made list, so new champions are rated by themselves. It rates how well the decks fit; bots win about as often with the worst matches as with the best.
- In a battle your hero panel is split between the two faces, and each reacts for itself; the entrance names both. Their Team Ultimate needs 30 points instead of 45. Rewards and shop cards say whom they suit (VEYRA, GRASK or BOTH). The camp's fusion page sorts the deck by whose card it is. The map token, run bar, run story and Battles > Runs show both.
- Victory page: both with a level bar each, "1,400 XP, half each", and what each of them did (damage, kills, level-ups, Ultimates), the better number in gold. The painted happy and hurt faces are now on the page of a single champion too. "Share this win" shows both, side by side, with both names.
- Two achievements (win 1 and 25 adventures with two champions), and no quest that asks for it: one champion stays the main way to play.
- Enemies have more Nexus against a pair (PairRun.ANSWER), measured in docs/balance/two_champions_2026-12-25.md. The player's side was never weakened.
- Fixed on the way: a champion travelling as the second one could be left out of the Encroaching Dark's thanks (dark_ui.gd read a key that does not exist).
- No art, sounds or voices were bought. Not tried on a real phone.
- Tests: tests/suites/pair_run.gd. Shots: pair_partner, pair_world_map, pair_setup, pair_run_map, pair_battle, pair_battle_hurt, pair_reward, pair_shop, pair_fuse, pair_deck, pair_won. `battle_fit_check` takes `duo`; sims take `pair=<champion>|next|random|best|worst`, `pair_nexus=`, `pair_power=`, `pairlog`.

## A better version of the design, part 2: shop and rewards (2026-12-25)
- Shop: a sideways phone's shelf holds whole cards up to 1.3x the size, every ware has a price tag as wide as itself (tap the card or the tag), an item's words stand beside its card there and under it elsewhere, both versions of an upgrade share one tag, and the stop's name stands over the shelf with one line on what to do. A price you can't pay is grey and says so on the card's details.
- Item rewards: the item's picture, rarity, name and words on a plate, beside the card on phones and under it on PC (and on a sideways phone with four choices, whose cards had shrunk to stamps).
- Upgrade rewards: the upgraded cards themselves are the choice, grown to the page, with the upgrade's name and words under each. The loose icon over each card is gone (the card's own hexagon shows it).
- Support champions: a painting cut so the face shows, wide over the column on PC, down its side on phones; a long card name takes smaller letters before it is cut.
- A choice under the mouse gets a gold ring instead of a blue glow (CardWidget mark "offer"), and the reward pages' background is a little brighter.
- No new art, sound or voice. Tests tests/suites/design_shop_rewards.gd; scroll_check over 18 shop and reward scenarios in PC, sideways and upright, and 10 on 16:9 phones: 0 problems (a heist's shop upright still widens to 611 for its two extra numbers, as before).

## Play as the bosses (2026-12-25)
Thomas said yes to bosses you can play, with "op powers and star sets", in a section of their own beside the champions. The first ten are in, with pictures the game already had (no new art, sound or voice).
- Champions > BOSSES lists them. Each joins you once you have beaten it on its road; the page of one you don't have says where. The testing profile has all ten.
- What a boss has that no champion gets: a signature power far over the top (the Iron Warden: no hit deals more than 1 damage to your units), a second phase at half health that wakes a new body and a stronger power, four schemes, and three star sets of six stars (brute force, an army, dirty tricks). Stars are bought with Dread, earned only by playing that boss.
- A run is six fights in your lair. Your health carries over. Each hero is sent because of how you beat the one before (too many bodies: somebody who clears boards), with more stars, more Nexus and, late, an Ultimate. The sixth is a champion with all six stars and a second phase of their own.
- Schemes: as your first move of a round you announce one; the hero sees it, has a round to stop it, and it lands at the start of the next. For 2 mana you can bluff once and swap it. A stopped scheme leaves your Nexus open for a round.
- Between fights: corrupt the beaten hero (they fight for you from then on, two copies, drawn by themselves) or feast on the victory (health back), then take one of three changes to the lair.
- The score is heroes beaten. Holding the lair opens the next siege (five), which sends stronger heroes. The first win with a boss pays 500 stardust and 100 gemstones.
- Opens with eight wins for new players (feature card, Guide); three achievements, a weekly and a monthly quest, a card back.
- None of the other twists join in (Portents, Ultimates of your own, Chains, plans, last stand, comeback goals, power dials): a lair always plays by the same rules, whatever the settings.
- Balance: about 800 bot runs (docs/balance/lair_bosses_2026-12-25.md). `tools/adventure_bot.gd -- plan=lairs` plays them through the real pages.
- Files: src/adventure/lairs.gd, lair_run.gd, src/ui/lair_ui.gd, scheme_ui.gd; designs tools/lair_designs/*.txt written by tools/lair_bosses.py. Tests tests/suites/lair_bosses.gd, tests/test_lair_bosses.py; screenshot scenarios lair_* (src/dev/lair_scenarios.gd, `@<boss>` picks one).

## A better version of the design, part 4: the battle table, small buttons, libraries and modes (2026-12-26)
- Battle table (src/ui/battle_table.gd): an arena with cut corners, a metal rim with brackets and small diamonds, card places cut like the plates, and a ring with an eight-point star carved in the floor round the crest of the land you fight in. All of it is a few saved meshes a table size (`_kept`), built once and sent as they are on every redraw; a giant's battle leaves them out.
- Hero panels and speech bubbles have the same cut corners; "Passed" stands on the painting where the panel is high enough, so it never pushes the name; bubbles keep off the opening hand's heading and SWAP buttons.
- Small buttons: filters, tabs in pages, chips and Back are plates (UITheme.chip, back), and the round boxes of about 40 small panels, notices and tags are cut at the corners (StyleBoxFlat.corner_detail = 1).
- Picture tiles (src/ui/art_tile.gd: adventures, Journey legs, Surprise me): the painting itself is cut to the plate's shape, with a rim that is brightest at its corners. `crown` makes one the head of a bigger plate.
- Game modes: the painting is the head of the tile, edge to edge, with the name and stars on it, three tiles a row on PC. A press on the painting is a press on Choose champion.
- Phones: library cards grow until the row is full; power and relic rewards on a sideways phone are wide plates beside each other, with letters to read (they were 9 px).
- No new art, sound or voice. Tests tests/suites/design_battle.gd.

## A better version of the design, part 3: world map, Get ready, end of a run (2026-12-25)
- World map: the painting fills its room as far as every place stays in view and melts into the dark at its edges; the places wear cut name plates; the champion on the side has their face in a frame.
- Get ready: the champion's painting stands behind the page with name, level, bonuses and the adventure's picture on it; Champion, Adventure, Relics and Options are tabs in the title bar over one glass panel, and the champion list fills it.
- End of a run: the champion's painting with VICTORY or DEFEAT in metal under their face (cold after a defeat), every reward on a plate with its icon, the story's tags on dark plates so they read over any picture. A sideways phone scrolls what the run paid under the verdict; upright the painting tops the page and scrolls away with it.
- A chosen adventure tile no longer lies under a gold wash (ArtTile).
- Two champions: both stand on the Get ready page and on the end page (upright the two melt into each other at the top), each with a card of their own under the verdict; the small pictures of a pair are cut at the face.
- Fixed: on a sideways phone the champion's box with its new Partner button reached over the map, so Hollowfen and Neon Verge could not be tapped. Its buttons now stand under the face and it keeps to the side column (world_map_start_check, sideways, failed on main).
- No new art, sound or voice. Tests tests/suites/design_map_setup_end.gd; real taps with adventure_start_check and world_map_start_check: 0 failures.

## A better version of the design: the pages of the playable bosses (2026-12-26)
- The boss tiles (Champions > BOSSES) are cut like the other picture tiles, with a rim in the boss's colour.
- What becomes of a beaten hero and the three changes to the lair are plates with a painting for a head, its name on it (lair_ui._choice), like the game modes; TRAP, GUARD and POWER are tags on the painting.
- Upright phones: the painting gets the room that was empty below the buttons, and the buttons stand nearer the thumb.
- art_tile.gd hands out its drawing (paint, shade, metal) for other pictures cut to a plate's shape. Tests tests/suites/design_lairs.gd.

## A better version of the design, part 5: the pages that were left (2026-12-26)
Thomas: "I want even better in current design in every way possable". The pages that had only the shared buttons and panels so far.
- Medals (src/ui/stop_medal.gd): map stops, stars, the signs on camp and event choices, keywords in the Codex and the studio, keepsakes, lesson and stronghold numbers are cast metal medals with solid signs. One small mesh a size and colour, kept, so a map of thirty stops costs a handful.
- Map stops and stars have their words on one cut plate; a boss has a second ring, an elite a crown on its rim.
- Camp, events and trader: each choice leads with a medal of what it is about (OptionIcons.dress). Cards in rows fill the width (src/ui/card_grid.gd).
- Keepsakes: each place is its painting with three medals on it. Settings: name and explanation at the left, what you press at the right, a switch in place of a tick box, a line between two settings; `_arrange_rows` does it after a tab is built, so a new setting only calls `_choices`, `_toggle` or `_slider` and then `_hint`.
- Codex: names over quiet captions, keyword signs, "where to find it" as lines with what they say in gold. History and Runs: both champions in one plate (src/ui/row_parts.gd).
- Studio: the form has a plate of its own, a tab with nothing open says what to do and has one button. More of the list shows on a phone.
- Saves and Updates have panels like the other settings; the power dials stand at the right end of their rows.
- Speed: a medal and its sign are one kept mesh each (stop_medal.gd Pen), so the map draws with a fifth fewer calls than before (frame_check phone: map 39.7 ms against 40.4).
- UITheme.pick is a plate with a gold rim. A page's own words (a notice of kind "message") close when you go to another screen.
- No new art, sound or voice. Tests tests/suites/design_part5.gd.

## Design overhaul, part 6: Quests, the Collection pages and the sandbox (2026-12-26, thread "Overhaul the design of every screen")
- Chosen, reached and claimable plates are dark gold everywhere (UITheme.glass(true), choice_box, CHOSEN_FILL): gold
  mixed into navy gave a muddy grey-brown. Selected tabs and section strips use the same gold.
- Quests: every ring is a cast medal whose band fills with gold (QuestParts.Ring), Legend levels are medals on a groove.
- src/ui/row_parts.gd: gauge() a cut-corner bar with its count, goal(b, done, target) turns a locked button into one,
  worn(b) the button of what you wear, place() an empty place for a card, stand() the pedestal pets stand on.
- Cosmetics.unlock_progress(id) / unlock_name(id): how far you are on the way to a locked look (Cosmetics, Pets, Gilded).
- Pets: the pet you wear, its perk, treats and filters on one plate; perk names apart from their rules. Relic Forge:
  relics in a medal (gold = crowned, violet = the others), materials and part tiles fill their room. Treasures: one plate
  with the gauge, filters and an Owned only switch. Gilded: numbers, the card backs with their gauges, card-shaped empty
  places. Team moves: medal faces, who could do it at the foot. Weekly Cache: tier medals. Sandbox: Play beside the
  set-up, six places in a row, no playable glow behind the card list.
- Notices (toasts.gd) come back into view when the page behind them gets another size (upright, after a wide tool page).
- Tests: tests/suites/design_part6.gd. No art, no cost.

## Unpacking a Windows update in seconds (2026-12-26, after 3.3)

The in-game update of the Windows version downloaded 3.3 in half a minute and then unpacked for more than half an hour
in the cloud: Godot's ZIPReader looks for every file from the start of the zip's list, so the time grows with the
square of the number of files (27,400 in 3.2, 32,900 in 3.3). `src/update/zip_index.gd` reads the list once: 3.7
seconds for the 3.3 zip, all 32,910 files byte for byte the same as `unzip` gives. ZIPReader is still used for a zip it
can't read. The installed version does the unpacking, so this helps from the next release on.

## Release 3.3 (prepared 2026-12-26)
- main.VERSION and project.godot config/version 3.3, notes in docs/releases/3.3.md, the tour's eight pages in assets/whats_new/3.3 (sixteen new things: Risk it stands on the boss choice page, Turn the tide on the goals page, the glow on the reward helper's, the picture to share on the new look's, music and combo and card play on the faces'). Holds everything merged since 3.2: champion faces (PR 535), Turn the tide (547), rare reward glow (548), music that follows the fight (546), combo finish (553), better card play (554), Team Ultimates (549), Risk it for more (550), boss choice (551), personal goals (552), victory picture (555), reward helper (556), two champions (559), ten playable bosses (561) and the design overhaul (557, 560, 562, 563, 564).
- New tools for the next release: `adventure_bot.gd keep=<folder>` (run it in the old version's worktree) keeps hundreds of saves while it plays, `olds=<folder> part=i/n` resumes, compares and plays on every one of them in the new version. `balance_recheck.py share=i/n` and the workflow "Balance re-check" (push a changed tools/balance_recheck_plan.json on a branch) play the whole roster on GitHub; `fetch=<run id>` brings the results home.
- Quicker layout checks: `tools/scroll_check.gd`, `tools/battle_fit_check.gd` (phone sizes; the PC's wide window needs xvfb) and `tools/tutorial_check.gd` run with `godot --headless --fixed-fps 60` in a fraction of the time, all 328 pages of a layout in about ten minutes (no pictures that way). `tools/shop_check.gd` and `tools/relic_pick_check.gd` know the phone layouts; never give hand_drag_check, drag_check, card_pull_check or rider_track `--fixed-fps`.
- Found and fixed on the way: the victory page's rewards after a rich run and the two-boss page's height; the battle's zoom that stayed after leaving it; upright phones: the run bar with two champions, in heists and with many numbers, the lair's bar, relic cards half as wide as the page, PLAY off centre on the home page, pet cards' achievement names. Enemies on Nightmares 9 and 10 answer a personal goal's gift with 25% more Nexus instead of 50% (docs/balance/release_3.3_2026-12-26.md).
- A champion of the day with a long name wrote it past the home window's edge (all layouts); it wraps now.
- Against 3.2, phone size on the Mobile renderer through lavapipe, side by side (tools/frame_check.gd, ms a frame, 3.3 / 3.2): battle 172 / 168, adventure battle 158 / 161, map 160 / 160 (521 draw calls, was 635), home 217 / 228, champions 145 / 184, shop 175 / 182, reward 105 / 111, Get ready 148 / 142. Memory over the same phone walk (tools/memory_walk.gd phone): 1,377 MB at the end, 3.2 1,508 MB.
- tools/hand_drag_check.gd reports "the 8-mana card trails behind" as failed on a slow cloud machine, in 3.2 as well (14 and 16 px of 25): it draws too few frames for the trail to build up.

## Every champion above 7 (2026-12-27, thread "Strengthen the weakest champions")
- Thomas: champions with a low rating get stronger until they rate above 7. 215 rated below 7 with their own star set and six stood at exactly 7.0; all 221 gained clauses on their stars (tools/star_dynamic/raise_a.py, raise_b.py, raise_c.py, written in the words of raise_core.py), nothing was taken from anybody. Measured in five rounds of rating runs on GitHub, on the scale kept since 25 December. Report docs/balance/above_seven_2026-12-27.md.
- What did it: a unit of the champion's own kind each Round Start and Round End, a healed Nexus, a use for the bodies, and a refill of the deck for the 33 who ran out of cards.
- Balanced (AdventureRun.OWN_SET_ANSWER): with all six of its own stars lit a champion meets enemies with 24% more Power and Health, because Balanced's roads had become too easy. Power Fantasy is as it was and its Nightmares are now nearly always won. Sims: `own_power=`.
- "Best to start with" moved with the ratings: the own star set for most champions now.
- tools/simulate_adventure.gd `rate` prints DRY for battles lost by an empty deck, and the rating runs warn about them.
- tools/everywhere_pass.py no longer drops Everywhere from a star whose text grows past the card limit when a clause is added (its docstring always said stars were exempt); 16 older stars with room for it gained the word that way.
- Not touched: the two spare star sets, most of which still rate below 7.

## Missing pictures on PC (2026-12-27, after 3.3)
- Thomas's freshly unpacked 3.3 showed no pictures but the low-quality ones of Malachar, Aurelian and Eternus. That is what the game looks like without its `art` folder (those three come from the .pck). The published zip is whole: Windows' own "Extract All" gives all 32,910 files on a real Windows machine and the game finds them. The .exe comes out of the zip first and the card pictures last, and the game looked for pictures only once, at its start.
- The home screen now says "PICTURES ARE MISSING" with how many, counts again every three seconds and takes them in when they arrive (PcArt.short_of, MenuOffers._art_missing). The build tells it how many there should be (res://art_count.json, tools/windows/pc_art_count.py).
- Half the files in the zip were useless: Godot's export imported the pictures in build/ and left an .import file beside each (16,449). build_windows.sh puts a .gdignore there first, and the build fails on .import files or more than 30,000 files. The build is also many minutes quicker.
- HOW TO RUN.txt still spoke of a separate card art download; it no longer does.

## Your deck never runs out in adventures (2026-12-27, Thomas: boss fights outlast decks that can't refill; "keep the players decks topped up at all times", "i want the enemays still run out of cards")
- Combat rules 9: a side with `top_up` n gets n cards of its starting deck back whenever its deck is empty, as soon as the last card is gone, as often as it takes. Every adventure battle gives your side 10 (AdventureRun.TOP_UP), and so does a boss you play. The old spare deck did this once a battle; the second time an empty deck lost. Enemies get nothing and still lose to an empty deck.
- At most three refills a round (TOP_UPS_A_ROUND), so a chain of draws still ends; a draw that finds nothing costs nothing. Ten cards and not the whole deck, because Deep, Sigrun and other cards that count a thin deck must keep working.
- On screen: "DECK REFILLED: 10 CARDS" with cards flying into your pile (after the round banner, and nobody waits for it), a line in the deck view and in the deck's tooltip, a page for What's new.
- The AI knows it: your deck counts as endless (AIPlayer.cards_left), so the enemy no longer stalls against a thin deck and your bots no longer fear drawing.
- Tests tests/suites/deck_top_up.gd. Numbers in docs/balance/deck_top_up_2026-12-27.md.

## Every star set above 8 (2026-12-28, thread "Strengthen the weakest champions")
- Thomas: "Thay should at least be over 8 every one of them". All 297 champions, each with its three star sets, on the scale kept since 25 December; nothing was taken from anybody. Report docs/balance/above_eight_2026-12-28.md, with every set before and after.
- The second and third sets first got what the own sets got on 27 December (units that join each round, healing; raise_sets_1.py to raise_sets_4.py), then every set at 8 or lower a clause that heals in the fight and a Nexus that takes less from each hit (tools/star_dynamic/raise_eight).
- Eleven sets lost one road in 24, always to the Long Night, which Frostbites every unit each Round Start: their units get Titanic now. Four that were run over in the first rounds get a guard and a Stun.
- The rating runs count Eirlys' healthier throne, as the road does, and can play other champions per star set (`only_sets` in tools/champion_ratings_plan.json).
- Balanced answers with stronger enemy units on Nightmares only (48% for the own set, 44% for the spare sets), never with more boss health. That does not bring its goals back: bots now win about 90% of Nightmare 8 (goal 55 to 75) and 86% of the Crown (goal 50 to 60).

## The ten weakest champions reworked (2026-12-28, thread "Explain the ten weakest champions")
- Thomas: "Ok rework these champions", about Hulda, Bridget, Thorvaxis, Ul-Shen, Cyrene, Ysmeine, Orla, Draxon, Pascal and Dreadmaw: strong with all six stars, but the worst with none to three. Each has a new rule on its own card from the first form on (tools/champion_rework_list.py) and nine a stronger first star (tools/star_dynamic/rework_ten.py); costs, stats, counters and level-up goals stay.
- Bots, one star: 43 of 160 roads won before, 132 after; an ordinary champion wins about half. Three stars: 119 and 154. Report docs/balance/rework_ten_2026-12-28.md.
- tools/champion_buffs.py lets two lists rework the same field: the later list patches what the earlier one leaves, and the earlier patch counts as done once the later one is in.
- Bridget's puzzle was made afresh (her old one needed a gun that now goes to an ally by itself). Tests tests/suites/rework_ten.gd.

## Release 3.4 (prepared 2026-12-28)
- main.VERSION and project.godot config/version 3.4, notes in docs/releases/3.4.md, the tour's three pages in assets/whats_new/3.4 (the tour of 3.1 left the Guide, which keeps three). Holds everything merged since 3.3: the fast unpacking of Windows updates (PR 566), every champion above 7 and then every star set above 8 (567, 570), the notice about missing PC pictures and half the files in the zip (568), decks that never run out (569) and the ten reworked champions (571).
- No picture, sound or music file changed since 3.3, so phones keep the card art and music they have.
