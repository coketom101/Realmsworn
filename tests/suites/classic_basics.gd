extends "res://tests/suite.gd"
# B. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.asics
const SaveSystem = preload("res://src/save/save_system.gd")

func test_all_scripts_compile():
	for path in ["res://src/engine/rng.gd", "res://src/engine/card_db.gd", "res://src/engine/effects.gd",
			"res://src/engine/combat.gd", "res://src/ai/ai_player.gd", "res://src/save/save_system.gd",
			"res://src/ui/main.gd", "res://src/ui/card_view.gd", "res://src/adventure/adventure_run.gd",
			"res://src/ui/adventure_screens.gd", "res://src/ui/map_view.gd",
			"res://src/progression/progression.gd", "res://src/ui/menu_screens.gd", "res://src/ui/ui_theme.gd", "res://src/ui/starfield.gd",
			"res://src/content/vocabulary.gd", "res://src/content/validator.gd", "res://src/content/describe.gd",
			"res://src/ui/card_widget.gd", "res://src/ui/hud_widgets.gd", "res://src/studio/studio_model.gd", "res://src/ui/studio_screen.gd", "res://src/ui/pass_ring.gd", "res://src/ui/battle_fx.gd", "res://src/sim/tournament.gd", "res://src/ui/tournament_screen.gd", "res://src/ui/node_button.gd", "res://src/ui/sandbox_screen.gd", "res://src/packs/pack_manager.gd", "res://src/ui/packs_screen.gd", "res://src/ui/graph_canvas.gd", "res://src/ui/art_motifs.gd",
			"res://src/progression/goals.gd", "res://src/adventure/map_generator.gd", "res://src/adventure/modes.gd",
			"res://tools/simulate_adventure.gd", "res://tools/screenshot.gd", "res://src/packs/astralab_import.gd", "res://tools/import_astralab.gd",
			"res://src/content/card_library.gd", "res://src/ui/cards_screen.gd", "res://src/ui/local_screen.gd", "res://src/ui/sound.gd", "res://src/tutorial/tutorial.gd", "res://src/sim/batch_sim.gd", "res://src/ui/sim_screen.gd", "res://src/content/deck_rules.gd", "res://src/ui/deckbuilder_screen.gd", "res://src/progression/match_history.gd", "res://src/ui/history_screen.gd", "res://src/content/art_folder.gd", "res://src/content/music_library.gd", "res://src/ui/music_player.gd"]:
		var script = load(path)
		check(script != null and script.can_instantiate(), "compiles: " + path)
	completed = true

func test_round_one_and_spell_mana():
	var g = make_game()
	check(g.round_num == 1 and g.priority == 0 and g.players[0]["attack_token"], "round one state")
	g.players[0]["mana"] = 5
	g.apply({"type": "pass", "player": 0})
	g.apply({"type": "pass", "player": 1})
	check(g.round_num == 2 and g.priority == 1, "token alternates")
	check(g.players[0]["spell_mana"] == 3, "spell mana capped at 3")
	check(g.players[0]["mana"] == g.players[0]["gems"], "mana refilled")
	completed = true

func test_illegal_actions_rejected():
	var g = make_game()
	check(not g.apply({"type": "pass", "player": 1}), "no priority")
	check(not g.apply({"type": "play", "player": 0, "index": 5}), "bad index")
	g.players[0]["hand"] = ["base:spark"]
	var own = runner.put(g, 0, "base:recruit")
	check(not g.apply({"type": "play", "player": 0, "index": 0, "target": 999}), "bad target")
	check(g.players[0]["mana"] == 10 and g.health_of(own) == 1, "nothing changed")
	completed = true

func test_unblocked_attack():
	var g = make_game()
	runner.fight(g, runner.put(g, 0, "base:brute"))
	check(g.players[1]["nexus"] == 16, "nexus damaged")
	check(not g.players[0]["attack_token"], "token consumed")
	completed = true

func test_overwhelm_and_tough():
	var g = make_game()
	runner.fight(g, runner.put(g, 0, "base:colossus"), runner.put(g, 1, "base:recruit"))
	check(g.players[1]["nexus"] == 14, "excess goes to nexus")
	g = make_game()
	var s = runner.put(g, 1, "base:shieldbearer")
	runner.fight(g, runner.put(g, 0, "base:recruit"), s)
	check(g.health_of(s) == 3, "tough reduces damage")
	completed = true

func test_quick_attack():
	var g = make_game()
	var a = runner.put(g, 0, "base:skirmisher")
	runner.fight(g, a, runner.put(g, 1, "base:moth"))
	check(g.find_unit(a["uid"]) != null and g.players[1]["board"].is_empty(), "no retaliation")
	completed = true

func test_elusive_and_fearsome():
	var g = make_game()
	var r = runner.put(g, 1, "base:recruit")
	check(not g.can_block(r, runner.put(g, 0, "base:moth")), "elusive")
	check(not g.can_block(r, runner.put(g, 0, "base:horror")), "fearsome")
	completed = true

func test_challenger_and_levelup():
	var g = make_game()
	var k = runner.put(g, 0, "base:kael")
	k["kills"] = 1
	runner.fight(g, k, runner.put(g, 1, "base:recruit"), true)
	# Kael branches (level_paths): both paths finish together, so the player picks one.
	check(not g.choices.is_empty() and g.choices[0]["kind"] == "path", "level-up path choice offered")
	check(g.apply({"type": "choose", "player": 0, "index": 0}), "choose the first path")
	check(k["card"] == "base:kael_2", "levelled after second kill")
	completed = true

func test_barrier_and_lifesteal():
	var g = make_game()
	var leech = runner.put(g, 0, "base:leech")
	var d = runner.put(g, 1, "base:recruit")
	d["keywords"].append("barrier")
	g.players[0]["nexus"] = 10
	runner.fight(g, leech, d)
	check(g.health_of(d) == 1 and g.players[0]["nexus"] == 10, "barrier blocks, nothing drained")
	completed = true

func test_ephemeral_trade():
	var g = make_game()
	runner.fight(g, runner.put(g, 0, "base:wisp"), runner.put(g, 1, "base:brute"))
	check(g.players[0]["board"].is_empty(), "ephemeral dies")
	check(g.health_of(g.players[1]["board"][0]) == 2, "its strike landed")
	completed = true

func test_last_breath():
	var g = make_game()
	runner.fight(g, runner.put(g, 0, "base:mourner"), runner.put(g, 1, "base:brute"))
	check(g.players[0]["board"].size() == 1 and g.players[0]["board"][0]["card"] == "base:wisp", "wisp summoned")
	completed = true

func test_scout_keeps_token_once():
	var g = make_game()
	runner.fight(g, runner.put(g, 0, "base:ranger"))
	check(g.players[0]["attack_token"], "scout keeps token")
	completed = true

func test_fast_spell_uses_stack():
	var g = make_game()
	var t = runner.put(g, 1, "base:brute")
	g.players[0]["hand"] = ["base:bolt"]
	g.apply({"type": "play", "player": 0, "index": 0, "target": t["uid"]})
	check(g.stack.size() == 1 and g.health_of(t) == 4 and g.priority == 1, "waits for response")
	g.apply({"type": "pass", "player": 1})
	check(g.stack.is_empty() and g.health_of(t) == 1 and g.priority == 1, "resolves")
	completed = true

func test_red_harvest_once_per_round():
	var g = make_game(["base:power_red_harvest"])
	var u = runner.put(g, 0, "base:troll")
	g.players[0]["hand"] = ["base:spark", "base:spark"]
	for i in range(2):
		g.apply({"type": "play", "player": 0, "index": 0, "target": u["uid"]})
	check(g.power_of(u) == 6 and g.players[1]["nexus"] == 16, "buff and drain exactly once")
	completed = true

func test_effect_loop_is_stopped():
	db.cards["test:looper"] = {"id": "test:looper", "name": "Looper", "type": "unit", "cost": 1,
		"power": 1, "health": 999999, "abilities": [{"trigger": "on_survive_damage",
		"effects": [{"op": "damage", "target": "self", "amount": 1}]}]}
	var g = make_game()
	var u = runner.put(g, 0, "test:looper")
	g.players[0]["hand"] = ["base:spark"]
	g.apply({"type": "play", "player": 0, "index": 0, "target": u["uid"]})
	check(g.chains_cut == 1 and g.events.is_empty(), "a chain that never ends is cut off")
	check(g.error == "" and g.phase != "over", "and the battle goes on")
	check(g.apply({"type": "pass", "player": 0}), "the next move works")
	db.cards.erase("test:looper")
	completed = true

# Feaster of Names used to offer itself (or a second Feaster) and revive it, without end (2026-12-24).
func test_feasters_of_names_stop_eating():
	var d = runner.bundled_db()
	var g = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	for p in range(2):
		g.apply({"type": "mulligan", "player": p, "indices": []})
	for id in ["base:troll", "astra_torment:feaster_of_names", "astra_torment:feaster_of_names"]:
		g.players[0]["hand"] = [id]
		g.players[0]["mana"] = 10
		g.priority = 0
		check(g.apply({"type": "play", "player": 0, "index": 0, "target": -1}), "%s is played: %s" % [id, g.error])
	check(g.chains_cut == 0 and g.error == "", "the feast ends by itself")
	check(int(g.players[0]["counters"].get("offerings", 0)) == 2, "one Offering each: %d" % int(g.players[0]["counters"].get("offerings", 0)))
	check(g.players[0]["board"].size() == 3, "and the troll is back: %d units" % g.players[0]["board"].size())
	completed = true

func test_deck_out_loses():
	var g = make_game()
	g.players[1]["deck"] = []
	g.apply({"type": "pass", "player": 0})
	g.apply({"type": "pass", "player": 1})
	check(g.phase == "over" and g.winner == 0, "empty deck loses")
	completed = true

func test_ai_games_finish():
	for s in range(1, 51):
		var g = runner.simulate(s)
		check(g.phase == "over" and g.error == "", "seed %d finishes" % s)
	completed = true

func test_determinism():
	var a = runner.simulate(99)
	var b = runner.simulate(99)
	check(str(a.history) == str(b.history) and str(a.players) == str(b.players), "same seed, same game")
	completed = true

func test_save_backup_recovery():
	var s = SaveSystem.new("user://test_profiles")
	var d = s.new_profile("t")
	check(s.save("t", d), "first save")
	d["wins"] = 3
	check(s.save("t", d), "second save")
	check(s.load_profile("t")["wins"] == 3, "reload")
	var f = FileAccess.open("user://test_profiles/t.json", FileAccess.WRITE)
	f.store_string("{broken")
	f.close()
	check(s.load_profile("t")["wins"] == 0, "falls back to backup")
	completed = true
