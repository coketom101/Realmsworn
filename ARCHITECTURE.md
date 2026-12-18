# Architecture
```
content/<pack>/*.json -> CardDB -> Combat <- actions <- UI / AIPlayer / tests
                                     |-> Effects (data-driven ops)
                                     |-> Rng (seeded)
SaveSystem (user://profiles)
```
## Built
| Module | Path |
|---|---|
| Combat engine | src/engine/combat.gd |
| Effect engine | src/engine/effects.gd |
| Card database | src/engine/card_db.gd |
| AI | src/ai/ai_player.gd |
| Save system | src/save/save_system.gd |
| UI screens and input | src/ui/main.gd |
| Card faces, details, styles | src/ui/card_view.gd |
| Adventure run engine | src/adventure/adventure_run.gd |
| Adventure screens, map drawing | src/ui/adventure_screens.gd, src/ui/map_view.gd |
| Champion progression, relic loadouts | src/progression/progression.gd |
| Menus, champion and constellation screens | src/ui/menu_screens.gd |
| Theme and background | src/ui/ui_theme.gd, src/ui/starfield.gd |
| Card drawing, HUD (Nexus orb, mana, damage numbers) | src/ui/card_widget.gd, src/ui/hud_widgets.gd |
| Vocabulary, in-game validator, rules text | src/content/vocabulary.gd, validator.gd, describe.gd |
| Content packs (mod manager) | src/packs/pack_manager.gd, src/ui/packs_screen.gd |
| Graph editor canvas (constellations, maps) | src/ui/graph_canvas.gd |
| Sandbox lab and profile | src/ui/sandbox_screen.gd (+ Combat sandbox actions) |
| Card library (rules / screen) (0.24) | src/content/card_library.gd, src/ui/cards_screen.gd |
| Play local setup (0.24) | src/ui/local_screen.gd |
| Sound effects: CC0 files with generated fallbacks | src/ui/sound.gd, assets/sfx, tools/sfx/build_sfx.py |
| Music: track choice (no UI, tested) and crossfading player | src/content/music_library.gd, src/ui/music_player.gd, content/base/music.json, assets/music |
| Tournaments: round robin and brackets (rules / screen) (0.28) | src/sim/tournament.gd, src/ui/tournament_screen.gd |
| Battle animations: plans from what changed between renders (0.27) | src/ui/battle_fx.gd (Combat.fx records plays, casts, strikes) |
| Drop-in art folder; art list and batch generator (0.26.1) | src/content/art_folder.gd, tools/art/ |
| Match history and replays (rules / screen) (0.26) | src/progression/match_history.gd, src/ui/history_screen.gd |
| Tutorial lessons (0.25) | src/tutorial/tutorial.gd, content/base/tutorials.json |
| Bot vs bot simulation (rules / screen) (0.25) | src/sim/batch_sim.gd, src/ui/sim_screen.gd |
| Deckbuilder (rules / screen) (0.25) | src/content/deck_rules.gd, src/ui/deckbuilder_screen.gd |
| Validator (dev, Python) | tools/validate_content.py |
| Simulation, screenshots | tools/simulate_adventure.gd, tools/screenshot.gd |

## Planned modules
champion, constellation, relic, item, encounter (phases/special rules), reward, progression, studio, mods. Each gets its own folder under src/ and its own JSON kind and schema.

## Decisions
- Units and landmarks are Dictionaries, so state can be serialised and compared. Landmarks are kept in their own list; equipment is a card id on the wearing unit.
- The UI asks the engine why a card cannot be played (`why_not_playable`) instead of repeating rules.
- Determinism: seed + action history reproduces a game (same content version).
- Champions, powers and spells are data. Champion-specific code is not allowed in the engine.
- Triggers go through one FIFO queue with a configurable step budget (`max_effect_steps`) against loops.
- Relics, star powers and adventure powers will all be "powers": ability lists attached to a player.
- Content is never executed as code.
- Python is a development tool only. The game will need its own in-engine validator before pack import ships.
- Adventure runs are one JSON-safe Dictionary with their own seeded RNG state, so a run can be saved after any step. AdventureRun builds the Combat config for each battle; Combat knows nothing about adventures.
- Mid-battle saves store the battle seed and action history, not the board. Resuming replays the actions (the engine is deterministic), which keeps saves small and avoids a second serialisation format.
- Enemy mechanics such as "summon a Wisp every round" are ordinary powers on the enemy, not engine code.

## Studio and presentation (0.8)
- src/studio/studio_model.gd: the player's pack (kind -> id -> entry) with undo/redo snapshots, create/duplicate/update/delete, search, validation (content/validator.gd), save to user://packs/custom, import/export bundles. No UI.
- src/ui/studio_screen.gd: list, forms and the rule builder; every edit calls StudioModel.update (one undo step). Save and Playtest call main.reload_content(), which rebuilds the game database as base content + the user pack (CardDB.load_user_pack drops invalid entries and reports them).
- UI look lives in src/ui/ui_theme.gd (colours, Cinzel display font, style helpers), starfield.gd (nebula shader), card_widget.gd (drawn cards, backs, art-only panels), hud_widgets.gd (Nexus planets, mana, tokens), pass_ring.gd (round action button), node_button.gd (map and constellation nodes). Screens only read state and call engine/model methods.

## Packs and sandbox (0.9)
- main.reload_content(): base content -> PackManager.load_into(db): enabled packs in load order (dependencies first) via CardDB.load_user_pack(dir, "<id>:"), then overrides.json patches, each validated; conflicts recorded with the later pack winning. The studio's base_db stays base-only.
- Version backups are plain folder copies under user://packs/_backups/<id>/; restore and update always back up first, so every change can be undone.
- Saves never store loaded-content state. Screens hide what is not loaded (relics show as empty slots) and refuse to resume a run with missing content instead of rewriting it.
- Sandbox battles set config.sandbox; only then does Combat.apply accept sandbox actions, so they go through the same action history and replay. Sandbox battles do not touch profile records.

## Refactor pass (2026-12-11)
Behaviour stays the same in every step: same gameplay, saves and content/pack compatibility.
- No dead code: tests/test_dead_code.py fails when a function, inner class or constant in src/ is named nowhere
  else (scripts, tests, tools, scenes, content). Delete such code, or list a kept data vocabulary in its KEEP with a reason.
- Tool output never lands in the project root: .gitignore drops stray `1920x1080`-style and `-flag` files.
- Dev-tool scenarios live in src/dev/screen_scenarios.gd (named UI states for tools/screenshot.gd and the shot/check
  tools, and the scripted demo moves of tools/anim_frames.gd). main.screenshot_setup() and main.fx_demo_step() load it
  on first use and forward to it, so the game never parses it and every tool keeps calling main as before. Add new
  scenarios there; it reaches main through `ui.<member>` and main's constants through `Main.<NAME>`.
- Large screens are split into parts that load on first use, with the host keeping one-line forwarders for the
  functions other code calls: menu_screens.gd -> relics_tab.gd (champion Relics tab, relic picker, builds) and
  constellation_screen.gd (star map, star details, prestige), modes_screen.gd (modes list, high scores, adventure
  champion choice, curses and duo), quests_screen.gd (quests and achievements) and menu_offers.gd (art/music download
  offers, update box); studio_screen.gd -> studio_rule_builder.gd (the
  TRIGGER/CONDITION/TARGET/EFFECT block editor, value forms) and studio_map_editor.gd (graph canvas, constellation and
  adventure map editors); adventure_screens.gd -> stop_screens.gd (shop, healer, card removal, event and trader
  pages) and reward_screens.gd (reward choice, support champions, draft). A part holds `ui` (main.gd, a Node) and reaches its host as `host.<member>` (a getter:
  ui.menus for menu parts, ui.adventure_ui for adventure parts, a weakref to the StudioScreen for studio parts), so no RefCounted cycle keeps either alive.
  Host constants and inner classes are `Host.<NAME>`. Never name a local or lambda parameter `host` in a part.
- The battle screen in main.gd is split the same way: src/ui/battle_screen.gd holds the redraw (_refresh) and the
  layout (columns, battle bar and its chips, side plates, Nexus orbs, table, right column, overlays, choice panel,
  sandbox tools drawer, hover card panel with its keyword and item boxes, the prompt, the primary button and the
  controls, and the animation run after each redraw: _plan_fx, _run_fx, hover restore); src/ui/battle_board.gd holds the units on the board and in
  the lanes, the hand, dragging units into the lane, drag to play, highlighting and the battle's taps and clicks. Their
  state (game, widgets, fight_lane, hand peek, spot tiles ...) stays in main.gd; each part reaches it as `ui.<member>` and main's
  constants as `Main.<NAME>`. Add new battle layout, board, hand and input code there, not in main.gd.
- Engine-side scripts that are one object (no `ui`/`host`) are split as a chain of `extends "res://..."` layers instead,
  so every check stays a plain method call: src/content/validator.gd (entry point: validate(), cards, items, powers,
  champions, constellations, economy, quests) extends validator_adventure.gd (adventures, stops, encounters, foes,
  events, traders, rewards, music, curses, duos), which extends validator_rules.gd (state, errors, ids and references,
  and the rule language: abilities, effects, conditions, parameters, values). A lower layer may never call a function of
  a higher one. Callers keep preloading validator.gd; its statics (valid_id, valid_image_path ...) are inherited.
  Every validator layer is in ContentCache.LOADER_SCRIPTS, so a change there rebuilds the content cache.
