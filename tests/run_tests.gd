extends SceneTree
# Run: godot --headless --path . -s tests/run_tests.gd
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

var db
var failures = 0
var checks = 0
var current = ""

func _initialize():
	db = CardDB.new()
	check(db.load_pack("res://content/base"), "content loads: " + str(db.errors))
	# Every test lives in tests/suites/*.gd. The runner's older tests moved there as classic_*.gd (refactor,
	# 2026-12-18), so branches no longer append to this file; it keeps the runner and the shared helpers.
	for m in get_method_list():
		if m["name"].begins_with("test_"):
			current = m["name"]
			check(false, "tests go in tests/suites/<topic>.gd, not in tests/run_tests.gd")
	for id in Node.get_orphan_node_ids():
		_kept_nodes[id] = true
	var ran = _run_suites()
	print("peak memory: %d MB" % int(OS.get_static_memory_peak_usage() / 1048576.0))
	print("%d checks, %d failures, %d tests%s" % [checks, failures, ran, "" if shard_count() == 1 else " (part %s)" % OS.get_environment("TEST_SHARD")])
	quit(1 if failures > 0 else 0)

# TEST_SHARD=<i>/<n> runs one of n parts of the whole run (i from 1). The suite files are dealt out one file at a
# time, in name order, so every part gets a fair share and the parts together run every test exactly once. GitHub runs the parts side by side on separate machines: the whole run in
# one process needs more memory than one machine has (the job was killed with exit 143, 2026-12-06).
func shard_count() -> int:
	var parts = OS.get_environment("TEST_SHARD").split("/")
	return max(1, int(parts[1])) if parts.size() == 2 else 1

func in_shard(index) -> bool:
	return shard_has(index, int(OS.get_environment("TEST_SHARD").split("/")[0]), shard_count())

# Is entry `index` (from 0) in part `part` (from 1) of `parts`? Pure, tested in tests/suites/test_shards.gd.
func shard_has(index, part, parts) -> bool:
	if parts <= 1:
		return true
	return index % parts == clamp(part, 1, parts) - 1

# The saves of the helpers' games (make_ui, make_adventure_ui, make_studio_ui). They go before every test, so none
# starts with the settings, wins or half-played run of another one: which tests passed used to depend on their order
# and on what an earlier run of the tests had left on the disk (2026-12-23).
const SHARED_SAVES = ["user://test_profiles", "user://test_adv_profiles", "user://test_studio_profiles"]

func clear_shared_saves():
	for root in SHARED_SAVES:
		rm_tree(root)

# Every tests/suites/*.gd file (extends res://tests/suite.gd) is found and run in name order, so a new
# batch of tests goes in its own file and branches never edit the same lines. Returns how many ran.
const SUITES_DIR = "res://tests/suites"

func _run_suites() -> int:
	var files = []
	for f in DirAccess.get_files_at(SUITES_DIR):
		if f.ends_with(".gd"):
			files.append(f)
	files.sort()
	var filter = OS.get_environment("TEST_FILTER")
	var ran = 0
	for i in range(files.size()):
		var f = files[i]
		if not in_shard(i):
			continue
		var script = load(SUITES_DIR + "/" + f)
		if script == null:
			current = f
			check(false, "suite loads (parse error?)")
			continue
		for m in script.get_script_method_list():
			var n = m["name"]
			if not n.begins_with("test_") or (filter != "" and not n.contains(filter) and not f.contains(filter)):
				continue
			var suite = script.new()
			suite.runner = self
			suite.db = db
			current = f.get_basename() + "." + n
			clear_shared_saves()
			suite.call(n)
			check(suite.completed, "test reached its end")
			ran += 1
			suite = null
			free_leftovers()
	return ran

# Tests run outside the scene tree and never see a frame, so every page a test's UI redrew (queue_free waits for a
# frame) and every UI a test left behind stayed in memory until the end of the run: a third of the suite held 7 GB.
# After each test every node that hangs on nothing is freed (the ones from before the first test are kept).
var _kept_nodes = {}
func free_leftovers():
	for id in Node.get_orphan_node_ids():
		if _kept_nodes.has(id):
			continue
		var n = instance_from_id(id)
		if is_instance_valid(n) and n is Node and n.get_parent() == null:
			n.free()

func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL %s: %s" % [current, label])

# A game in round 1 with empty hands and boards; player 0 holds priority and the token.
func make_game(powers = []):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func put(g, p, id) -> Variant:
	var u = g.summon(p, id)
	g.events.clear()
	return u

func fight(g, a, b = null, challenge = false):
	var entry = {"attacker": a["uid"]}
	if challenge:
		entry["challenge"] = b["uid"]
	check(g.apply({"type": "attack", "player": 0, "attackers": [entry]}), "attack accepted")
	var blocks = {}
	if b != null and not challenge:
		blocks[a["uid"]] = b["uid"]
	check(g.apply({"type": "block", "player": 1, "blocks": blocks}), "block accepted")
	check(g.apply({"type": "pass", "player": 0}), "combat resolves")

func simulate(seed_value, encounter = "base:enc_pit"):
	var g = Combat.new(db, seed_value)
	g.setup(db.encounters[encounter])
	var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
	var steps = 0
	while g.phase != "over" and steps < 2000 and g.error == "":
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		var action = bots[p].choose(g, p)
		if not g.apply(action):
			check(false, "seed %d illegal AI action %s in %s" % [seed_value, str(action), g.phase])
			break
	return g

func give(g, id, mana = 10):
	g.players[0]["hand"] = [id]
	g.players[0]["mana"] = mana

func play_on(g, target = -1):
	return g.apply({"type": "play", "player": 0, "index": 0, "target": target})

func end_round(g):
	var first = g.priority
	g.apply({"type": "pass", "player": first})
	g.apply({"type": "pass", "player": 1 - first})

func make_ui(seed_value):
	var ui_script = load("res://src/ui/main.gd")
	var ui = ui_script.new()
	ui.save_root = "user://test_profiles"
	ui._ready()
	ui.profile["intro"] = {"all": true}   # every newer feature open, whatever earlier tests won (src/progression/intro_features.gd)
	check(ui.screen == "menu" and ui.render_count >= 1, "menu draws")
	var drawn = ui.render_count
	ui.start_game("base:enc_hours", seed_value)
	check(ui.screen == "combat" and ui.render_count == drawn + 1, "board draws")
	return ui

const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"

# Adventures open with a power stop (boon0), one battle (a1) and a support champion stop (ally0).
# new_run skips the opening power so tests start with the first battle open; opening = true keeps it.
func new_run(seed_value = 99, deck = "base:starter_veyra", opening = false):
	var run = AdventureRun.new(db)
	run.start(ADV, deck, seed_value)
	if not opening:
		skip_stop(run, "boon0")
	return run

# Enters a reward stop and skips its choice.
func skip_stop(run, id):
	run.enter(id)
	if run.state["status"] == "reward":
		run.choose_reward(-1)

# Walks the first open stops (skipping their rewards) until a battle starts.
func to_first_battle(run):
	var guard = 0
	while run.state["status"] != "combat" and guard < 10 and not run.available_nodes().is_empty():
		guard += 1
		skip_stop(run, run.available_nodes()[0])

# Plays the current battle node with the AI on both sides. Returns the finished Combat.
func play_run_battle(run, player_bot = null) -> Variant:
	var g = Combat.new(db, run.state["combat"]["seed"])
	var cfg = run.encounter_config()
	g.setup(cfg)
	var bots = [player_bot if player_bot != null else AIPlayer.new("midrange"), AIPlayer.new(cfg["enemy"]["personality"])]
	var steps = 0
	while g.phase != "over" and g.error == "" and steps < 3000:
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.apply(bots[p].choose(g, p)):
			break
	check(g.error == "" and g.phase == "over", "run battle finishes: " + g.error)
	return g

# The battle bar tells a rule of the battle: by its own chip, or in the pill that joins two or more of them.
func battle_rule(ui, chip: String, words: String) -> bool:
	if ui.screen_root.find_child(chip, true, false) != null:
		return true
	var pill = ui.screen_root.find_child("RulesPill", true, false)
	return pill != null and pill.tooltip_text.to_lower().contains(words.to_lower())

func make_adventure_ui():
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_adv_profiles"
	ui._ready()
	return ui

const Progression = preload("res://src/progression/progression.gd")

func fresh_profile():
	return SaveSystem.new("user://unused").new_profile("t")

func run_effect(g, effect, extra = {}):
	var ctx = {"player": 0, "source": -1}
	ctx.merge(extra, true)
	Effects.run(g, effect, ctx)
	g._check_deaths()
	g._resolve_events()

const Effects = preload("res://src/engine/effects.gd")

const Validator = preload("res://src/content/validator.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const Describe = preload("res://src/content/describe.gd")

const StudioModel = preload("res://src/studio/studio_model.gd")

func fresh_studio(name):
	var root = "user://test_studio_" + name
	var d = DirAccess.open("user://")
	if d != null and d.dir_exists(root.replace("user://", "")):
		for f in DirAccess.get_files_at(root + "/custom"):
			DirAccess.remove_absolute(root + "/custom/" + f)
	return StudioModel.new(db, root)

func make_studio_ui(name):
	var root = "user://test_studio_ui_" + name
	if DirAccess.dir_exists_absolute(root + "/custom"):
		for f in DirAccess.get_files_at(root + "/custom"):
			DirAccess.remove_absolute(root + "/custom/" + f)
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_studio_profiles"
	ui.packs_root = root
	ui._ready()
	return ui

func rm_tree(path):
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		rm_tree(path + "/" + d)
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path + "/" + f)
	DirAccess.remove_absolute(path)

func write_json(path, data):
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

func pack_card(id, name):
	var c = db.cards["base:recruit"].duplicate(true)
	c["id"] = id
	c["name"] = name
	return c

func make_pack(root, id, cards = [], deps = ["base"], overrides = null, extra = {}):
	var dir = root + "/" + id
	write_json(dir + "/pack.json", {"schema_version": 1, "id": id, "name": id.capitalize(), "version": "1.0.0", "dependencies": deps})
	write_json(dir + "/cards.json", {"schema_version": 1, "cards": cards})
	for kind in extra:
		write_json(dir + "/%s.json" % kind, {"schema_version": 1, kind: extra[kind]})
	if overrides != null:
		write_json(dir + "/overrides.json", overrides)

func fresh_db(pm):
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var problems = pm.load_into(d)
	return [d, problems]

func click(canvas, pos, button = MOUSE_BUTTON_LEFT, double = false):
	var e = InputEventMouseButton.new()
	e.button_index = button
	e.position = pos
	e.pressed = true
	e.double_click = double
	canvas._gui_input(e)
	var r = InputEventMouseButton.new()
	r.button_index = button
	r.position = pos
	r.pressed = false
	canvas._gui_input(r)

func _won_first_battle(run):
	skip_stop(run, "boon0")
	run.enter("a1")
	run.finish_combat(0, 15)

const Goals = preload("res://src/progression/goals.gd")
const DAY = 86400
const T0 = 1796342400   # 2026-12-04 00:00 UTC, a Friday

func _fresh_goals(name = "tg"):
	var profile = SaveSystem.new().new_profile(name)
	var prog = Progression.new(db, profile)
	return Goals.new(db, profile, prog)

func _fake_run(champ, won = true, wins = 4, adv = ADV):
	var nodes = db.adventures[adv]["nodes"]
	var done = []
	for n in nodes:
		done.append(n["id"])
	return {"status": "won" if won else "lost", "adventure": adv, "champion_id": champ, "completed": done if won else ["a1"],
		"stats": {"wins": wins, "gold_earned": 70, "cards_added": 3, "items_added": 1, "powers_gained": 2}, "supports": ["base:champ_orla"],
		"relics_found": ["base:relic_whetstone"]}

const MapGenerator = preload("res://src/adventure/map_generator.gd")
const Modes = preload("res://src/adventure/modes.gd")

# Moves a run along without playing battles: wins every battle, takes the first reward, leaves shops.
func _walk(run, steps = 80, win = true):
	var guard = 0
	while not run.is_over() and guard < steps:
		guard += 1
		match run.state["status"]:
			"map":
				run.enter(run.available_nodes()[0])
			"combat":
				run.finish_combat(0 if win else 1, max(1, run.state["nexus"] - 2))
			"reward":
				run.choose_reward(0)
			"shop", "healer", "removal":
				if run.state["status"] == "healer":
					run.use_healer()
				else:
					run.leave()
			"event":
				run.pick_event(run.event_options().size() - 1)
			"defeated":
				run.give_up()

# Games come in mirrored pairs: the same decks and seed twice, with the two AI levels swapped, so deck and seat luck
# cancel out and only the AI's play decides (2026-12-18: with a new pairing every game, buffing two base champions
# flipped hard vs normal from 21-19 to 19-21; mirrored, the same change moves one game in 80).
func _duel(level_a, level_b, games):
	var champs = db.champions.keys()
	champs.sort()
	var wins = [0, 0]
	var illegal = 0
	for i in range(games):
		var k = i / 2
		var d0 = db.champions[champs[k % champs.size()]]["starter_deck"]
		var d1 = db.champions[champs[(k * 7 + 3) % champs.size()]]["starter_deck"]
		var gm = Combat.new(db, 100 + k)
		gm.setup({"player": {"deck": d0, "nexus": 20}, "enemy": {"deck": d1, "nexus": 20}})
		var lv = [level_a, level_b] if i % 2 == 0 else [level_b, level_a]
		var bots = [AIPlayer.new("midrange", lv[0]), AIPlayer.new("midrange", lv[1])]
		var steps = 0
		while gm.phase != "over" and gm.error == "" and steps < 3000:
			steps += 1
			var p = gm.priority
			if gm.phase == "mulligan":
				p = 0 if not gm.players[0]["mulligan_done"] else 1
			if not gm.apply(bots[p].choose(gm, p)):
				illegal += 1
				break
		if gm.phase == "over" and gm.winner in [0, 1]:
			wins[0 if lv[gm.winner] == level_a else 1] += 1
	return [wins[0], wins[1], illegal]

const Astralab = preload("res://src/packs/astralab_import.gd")
const PackMgr = preload("res://src/packs/pack_manager.gd")
const BUNDLED = "res://content/packs"

# The base content plus the packs that ship with the game.
func bundled_db():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var pm = PackMgr.new("user://test_bundled_none", BUNDLED)
	var problems = pm.load_into(d)
	check(problems.is_empty(), "bundled packs load cleanly: " + str(problems))
	return d

func pack_game(d, deck0 = [], deck1 = []):
	var gm = Combat.new(d, 11)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": deck0 + filler}, "enemy": {"cards": deck1 + filler}, "sandbox": true})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

# A small Astralab pack built in the test, with things that convert and things that do not.
func make_astrapack(path, extra_files = {}):
	var img = Image.create(8, 8, false, Image.FORMAT_RGB8)
	img.fill(Color(0.8, 0.2, 0.2))
	var png = img.save_png_to_buffer()
	var content = {"items": [
			{"kind": "keyword", "id": "zap_kw", "name": "Zap", "description": "Round Start: deal 1 to the enemy Nexus.",
				"abilities": [{"kind": "triggered", "trigger": {"on": "roundStart"}, "effects": [{"op": "dealDamage", "amount": 1, "to": {"ref": "nexus", "side": "enemy"}}]}]},
			{"kind": "set", "id": "Test Set", "name": "Test Set", "description": "A tiny test archetype."}],
		"cards": [
			{"id": "hero", "name": "Hero – The Tester", "type": "unit", "cost": 3, "attack": 3, "health": 4, "keywords": ["tough", "zap_kw", "wobbly"],
				"rarity": "champion", "set": "Test Set", "collectible": true, "abilities": [],
				"champion": {"levelUp": {"conditions": [{"kind": "compare", "left": {"kind": "journalCount", "entry": "played", "side": "ally", "period": "game"}, "op": ">=", "right": 3}], "into": "hero_2", "text": "You've played 3+ cards."}},
				"art": {"image": "lorpro-image:hero"}},
			{"id": "hero_2", "name": "Hero – Levelled", "type": "unit", "cost": 3, "attack": 5, "health": 6, "keywords": ["tough"], "collectible": false, "abilities": []},
			{"id": "bolt", "name": "Test Bolt", "type": "spell", "cost": 1, "speed": "fast", "collectible": true,
				"resolve": {"effects": [{"op": "dealDamage", "amount": 2, "to": {"ref": "target", "index": 0}}, {"op": "castSpell", "card": "bolt"}], "targets": [{"filter": {"side": "enemy", "kinds": ["unit"]}}]}},
			{"id": "pal", "name": "Pal", "type": "unit", "cost": 2, "attack": 2, "health": 2, "collectible": true,
				"abilities": [{"kind": "passive", "effects": []}, {"kind": "triggered", "trigger": {"on": "summon"}, "effects": [{"op": "heal", "amount": 2, "to": {"ref": "nexus", "side": "ally"}}]}]},
			{"id": "weird", "name": "Weird", "type": "trap", "cost": 1}]}
	var zip = ZIPPacker.new()
	zip.open(path)
	var files = {"pack.json": JSON.stringify({"format": "astralab-pack", "formatVersion": 1, "id": "test_pack", "name": "Test Pack", "version": "2", "prefix": "tp"}).to_utf8_buffer(),
		"content.json": JSON.stringify(content).to_utf8_buffer(), "images/hero": png}
	files.merge(extra_files, true)
	for name in files:
		zip.start_file(name)
		zip.write_file(files[name])
		zip.close_file()
	zip.close()

const CardLibrary = preload("res://src/content/card_library.gd")

func _labels(node):
	var out = []
	for c in node.get_children():
		if c is Label:
			out.append(c)
		out.append_array(_labels(c))
	return out

const BatchSim = preload("res://src/sim/batch_sim.gd")

const DeckRules = preload("res://src/content/deck_rules.gd")

const MatchHistory = preload("res://src/progression/match_history.gd")

func _finish_battle(ui, bot):
	var steps = 0
	while ui.game.phase != "over" and steps < 3000:
		steps += 1
		var p = ui.game.priority if ui.game.phase != "mulligan" else (0 if not ui.game.players[0]["mulligan_done"] else 1)
		var before = ui.game.history.size()
		ui._do(bot.choose(ui.game, p))
		if ui.game.history.size() == before:
			break
	return ui.game.phase == "over"

const HistoryScreen = preload("res://src/ui/history_screen.gd")

const ArtFolder = preload("res://src/content/art_folder.gd")

const CardWidget = preload("res://src/ui/card_widget.gd")

const Sound = preload("res://src/ui/sound.gd")

const Tutorial = preload("res://src/tutorial/tutorial.gd")

const BattleFx = preload("res://src/ui/battle_fx.gd")

func _fx_kinds(steps):
	var out = []
	for s in steps:
		out.append(s["anim"])
	return out

func _fx_find(steps, anim, key = "", value = null) -> Variant:
	for s in steps:
		if s["anim"] == anim and (key == "" or s.get(key) == value):
			return s
	return null

const Tournament = preload("res://src/sim/tournament.gd")

func _champion_decks(n):
	var out = []
	for id in ["base:starter_veyra", "base:starter_kael", "base:starter_oren", "base:starter_brisa", "base:starter_hessa", "base:starter_corvin"]:
		if db.decks.has(id) and out.size() < n:
			out.append(id)
	return out

const BATCH1_RELICS = ["rime_pin", "glacier_shard", "winters_hold", "scar_salve", "bramble_clasp", "martyrs_brand", "chalk_circle",
	"inkwell_of_sparks", "crown_of_echoes", "leather_strap", "bellows", "starforged_anvil", "masons_level", "cracked_sundial",
	"ashen_hourglass", "rally_whistle", "warren_lantern", "drowned_bell", "grave_lily", "mourning_veil", "emberheart_reliquary",
	"motheaten_page", "silent_quill", "unbound_index", "tinkers_pouch", "scrap_sack", "tinderbox", "feather_charm",
	"mist_cloak_clasp", "skyroad_map", "stoneroot_heart"]
const BATCH1_ITEMS = ["spark_rune", "rime_rune", "tidal_rune", "riveted_plate", "masterwork", "mossy_footing", "surveyors_stake",
	"hasty_boots", "blood_bandage", "ink_stain", "scrappers_glove", "duelists_ribbon", "ram_plating", "rallying_banner",
	"cinder_soul", "gale_boots", "spellward_charm", "giants_pulse"]

const MusicLibrary = preload("res://src/content/music_library.gd")
const MusicPlayer = preload("res://src/ui/music_player.gd")

const TouchInput = preload("res://src/ui/touch_input.gd")

const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const PF_TEST = {"unit_stats": 2.0, "champion_stats": 3.0, "effects": 2.0, "power_effects": 1.5, "nexus": 2.0,
	"level_up_needed": 0.5, "level_up": {"power": 4, "health": 4, "keywords": ["overwhelm"], "heal": true}}

func pf_game(player_power = {}, enemy_power = {}, level = ""):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"power_fantasy": level, "player": {"cards": filler, "nexus": 20, "power": player_power},
		"enemy": {"cards": filler, "nexus": 20, "power": enemy_power}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	g.players[0]["hand"] = []
	g.players[1]["hand"] = []
	return g

const AimLayer = preload("res://src/ui/aim_layer.gd")
const HudWidgetsT = preload("res://src/ui/hud_widgets.gd")
const CardWidgetT = preload("res://src/ui/card_widget.gd")

const SmokeTest = preload("res://src/build/smoke_test.gd")

const CombatPreview = preload("res://src/ui/combat_preview.gd")

# A test-only unit card; removed again by kw1_cleanup().
func kw1_card(id, power, health, keywords = [], extra = {}):
	var c = {"id": id, "name": id, "type": "unit", "cost": int(extra.get("cost", 2)), "power": power, "health": health,
		"keywords": keywords, "abilities": [], "text": ""}
	c.merge(extra, true)
	db.cards[id] = c
	return id

func kw1_cleanup():
	for id in db.cards.keys():
		if str(id).begins_with("kw1:"):
			db.cards.erase(id)

const CardView = preload("res://src/ui/card_view.gd")
const BatchCardView = preload("res://src/ui/card_view.gd")

const REGION_NAMES = ["Crimson Reach", "Iron Dominion", "Frostmere", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire", "Starweald", "Thornwild"]
