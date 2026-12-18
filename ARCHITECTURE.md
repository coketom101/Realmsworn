# Architecture
```
content/<pack>/*.json -> CardDB -> Combat <- actions <- UI / AIPlayer / tests
                                     |-> Effects (data-driven ops)
                                     |-> Rng (seeded)
SaveSystem (user://profiles)
```
## Folders (2.6.7)
| Folder | Holds | Main files |
|---|---|---|
| src/engine | The battle rules: one Combat object per battle, changed only through `Combat.apply(action)` | combat.gd, effects.gd (data-driven ops), card_db.gd (all loaded content), rng.gd, power_fantasy.gd, power_dials.gd, item_rarity.gd |
| src/ai | The enemy: decisions, trade maths, goals, personalities | ai_player.gd, ai_combat_math.gd, ai_goals.gd, ai_personality.gd |
| src/adventure | Runs (one JSON-safe state per run), maps, foes, modes and run rules | adventure_run.gd, map_generator.gd, modes.gd, foes.gd, wayfarers.gd, run_extras.gd, ascent.gd, ladder.gd, stories.gd, seasons.gd, run_code.gd, oaths.gd |
| src/progression | The profile: champion levels, stars, relics, treasures, prestige, quests, pets | progression.gd, goals.gd, prestige.gd, marks.gd, journeys.gd, pets.gd, match_history.gd, run_history.gd |
| src/content | Reading and checking content: vocabulary, validator, rules text, library, codex, art and music lookups | vocabulary.gd, validator*.gd, describe.gd, card_library.gd, codex.gd, art_folder.gd, content_cache.gd |
| src/packs | The mod manager and Astralab import | pack_manager.gd, astralab_import.gd |
| src/studio | Studio models without UI | studio_model.gd, champion_kit.gd, rule_fit.gd |
| src/save | Saves, backups, migration, PC/phone transfer | save_system.gd, save_transfer.gd |
| src/sim | Bot-vs-bot simulation and tournaments | batch_sim.gd, tournament.gd |
| src/update | The in-game updater | updater.gd, update_service.gd |
| src/tutorial, src/build, src/dev | Tutorial lessons, the build smoke test, screenshot scenarios for tools | tutorial.gd, smoke_test.gd, screen_scenarios.gd |
| src/ui | Every screen, widget, animation and sound (139 scripts); main.gd is the game's root Node | main.gd, battle_screen.gd, battle_board.gd, battle_fx.gd, menu_screens.gd, adventure_screens.gd, card_widget.gd, studio_screen.gd, settings_screen.gd, ui_theme.gd |
| content/, assets/, art/ | Game data (JSON, base and packs), sounds, music, fonts, pictures | content/base, content/packs/<id> |
| tests/, tools/ | Godot suites (tests/suites/*.gd, found by tests/run_tests.gd) and pytest; tools, sims and content batch scripts | |

CLAUDE.md lists where every system lives in more detail, and the rules for changing it.

## Decisions
- Units and landmarks are Dictionaries, so state can be serialised and compared. Landmarks are kept in their own list; equipment is a card id on the wearing unit.
- The UI asks the engine why a card cannot be played (`why_not_playable`) instead of repeating rules.
- Determinism: seed + action history reproduces a game (same content version).
- Champions, powers and spells are data. Champion-specific code is not allowed in the engine.
- Triggers go through one FIFO queue with a configurable step budget (`max_effect_steps`) against loops.
- Relics, star powers, adventure powers, Marks, pets and enemy effects are all "powers": ability lists attached to a player.
- Content is never executed as code.
- Python is a development tool only. The game checks imported content with its own validator (src/content/validator*.gd).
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
  pages), reward_screens.gd (reward choice, support champions, draft) and map_screen.gd (the map page, stop details,
  TRAVEL card, stop preview, token walk; 2026-12-18). A part holds `ui` (main.gd, a Node) and reaches its host as `host.<member>` (a getter:
  ui.menus for menu parts, ui.adventure_ui for adventure parts, a weakref to the StudioScreen for studio parts), so no RefCounted cycle keeps either alive.
  Host constants and inner classes are `Host.<NAME>`. Never name a local or lambda parameter `host` in a part.
- The battle screen in main.gd is split the same way: src/ui/battle_screen.gd holds the redraw (_refresh) and the
  layout (columns, battle bar and its chips, side plates, Nexus orbs, table, right column, overlays, choice panel,
  sandbox tools drawer, hover card panel with its keyword and item boxes, the prompt, the primary button and the
  controls, and the animation run after each redraw: _plan_fx, _run_fx, hover restore); src/ui/battle_board.gd holds the units on the board and in
  the lanes, the hand, dragging units into the lane, drag to play, highlighting and the battle's taps and clicks. Their
  state (game, widgets, fight_lane, hand peek, spot tiles ...) stays in main.gd; each part reaches it as `ui.<member>` and main's
  constants as `Main.<NAME>`. Add new battle layout, board, hand and input code there, not in main.gd.
- main.gd's window code is a part the same way (2026-12-18): src/ui/window_fit.gd holds the screen edge margins, the PC
  window mode and size, the layout fit for any window shape, the phone canvas (phone pages, phone board, upright),
  Android screen turning and the redraw after a turn. Its vars (edge_margins, layout_size ...) stay in main.gd.
- main.gd's teaching battles are a part too (2026-12-18): src/ui/tutorial_flow.gd holds the lessons and their coach
  panel, the guided adventure's start, skip and end tour, and Battles > Puzzles (start, next unsolved, hints).
- Engine-side scripts that are one object (no `ui`/`host`) are split as a chain of `extends "res://..."` layers instead,
  so every check stays a plain method call: src/content/validator.gd (entry point: validate(), cards, items, powers,
  champions, constellations, economy, quests) extends validator_adventure.gd (adventures, stops, encounters, foes,
  events, traders, rewards, music, curses, duos), which extends validator_rules.gd (state, errors, ids and references,
  and the rule language: abilities, effects, conditions, parameters, values). A lower layer may never call a function of
  a higher one. Callers keep preloading validator.gd; its statics (valid_id, valid_image_path ...) are inherited.
  Every validator layer is in ContentCache.LOADER_SCRIPTS, so a change there rebuilds the content cache.
- Progression in three layers the same way (2026-12-18): src/progression/progression.gd (adventure results, reward
  slots, champion test bench) extends progression_rewards.gd (champion XP and level rewards, Mastery, start bonuses,
  relics and relic ranks, Treasure Vault, signature slot, saved relic builds), which extends progression_core.gd
  (profile, champion records, currencies, constellations, prestige, unlocks, duplicates). Callers keep preloading
  progression.gd; MASTERY and the other constants are inherited.
