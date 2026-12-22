extends "res://tests/suite.gd"
# Giant bosses: the battle rules (src/engine/giant.gd), where they stand on the road (src/adventure/giants.gd), what the
# AI aims at, run codes, settings and the battle screen (src/ui/giant_ui.gd).
const Giant = preload("res://src/engine/giant.gd")
const Giants = preload("res://src/adventure/giants.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunPacing = preload("res://src/adventure/run_pacing.gd")
const Portents = preload("res://src/adventure/portents.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const GiantUI = preload("res://src/ui/giant_ui.gd")
const BoardHistory = preload("res://src/ui/board_history.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const VsIntro = preload("res://src/ui/vs_intro.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

const PLAIN = {"id": "test", "name": "Test Giant", "tear": 50, "wear": 2, "gold": 15, "parts": [
	{"id": "arm", "name": "The Arm", "power": "base:giant_karghul_ram", "share": 20},
	{"id": "hide", "name": "The Hide", "power": "base:giant_briar_bark", "share": 25, "plating": 3},
	{"id": "eye", "name": "The Eye", "power": "base:giant_colossus_eye", "share": 10}]}

# Round 1, your move, against a giant with a core of 40.
func battle(giant = PLAIN, extra = {}):
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = {"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler, "nexus": 40}}
	if not giant.is_empty():
		cfg["enemy"]["giant"] = giant
		cfg["enemy"]["powers"] = giant["parts"].map(func(part): return part["power"])
	cfg["enemy"].merge(extra)
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	gm.priority = 0
	return gm

func aim(gm, part):
	return gm.apply({"type": "aim", "player": 0, "part": part})

func test_the_aimed_part_takes_the_hit():
	var gm = battle()
	var g = gm.players[1]["giant"]
	check(g["parts"].map(func(x): return x["max"]) == [8, 10, 4], "parts are a share of the Nexus: %s" % str(g["parts"].map(func(x): return x["max"])))
	check(int(g["aim"]) == Giant.CORE and not gm.players[0].has("giant"), "you aim at the core at first")
	check(gm.damage_nexus(1, 5) == 2 and gm.players[1]["nexus"] == 38, "plating takes 3 off a hit on the core")
	check(not aim(gm, 3) and not aim(gm, Giant.CORE), "no such part; the core is aimed at already")
	check(aim(gm, 0) and int(g["aim"]) == 0, "aiming is an action")
	check(gm.priority == 0 and gm.passes == 0, "and costs nothing")
	check(gm.damage_nexus(1, 5) == 5 and gm.players[1]["nexus"] == 38 and g["parts"][0]["hp"] == 3, "the arm takes it all")
	check(gm.fx.any(func(e): return e["t"] == "part_hit" and e["part"] == 0 and e["amount"] == 5), "and says so")
	check(not gm.apply({"type": "aim", "player": 1, "part": 0}), "the giant has nothing to aim at")
	completed = true

func test_a_broken_part_takes_its_power_with_it():
	var gm = battle()
	var g = gm.players[1]["giant"]
	aim(gm, 0)
	check(gm.players[1]["powers"].has("base:giant_karghul_ram"), "the arm hits you while it stands")
	gm.damage_nexus(1, 10)
	# 8 on the arm, 2 left for the core (stopped by the plating), 4 torn off with the arm
	check(g["parts"][0]["hp"] == 0 and gm.players[1]["nexus"] == 36, "the core feels the tear: %d" % gm.players[1]["nexus"])
	check(not gm.players[1]["powers"].has("base:giant_karghul_ram"), "its power is gone")
	check(int(g["aim"]) == Giant.CORE and not aim(gm, 0), "back to the core, and a stump is no target")
	check(int(gm.players[0]["persist"]["counters"]["gold_won"]) == 15, "gold for the win")
	check(gm.players[0]["counters"].get("parts_broken", 0) == 1, "counted")
	check(gm.fx.any(func(e): return e["t"] == "part_break" and e["part"] == 0), "shown")
	aim(gm, 1)
	gm.damage_nexus(1, 10)
	check(Giant.plating(gm, 1) == 0 and gm.damage_nexus(1, 5) == 5, "no hide, no plating")
	completed = true

func test_its_round_end_power_stops():
	for broken in [false, true]:
		var gm = battle()
		if broken:
			aim(gm, 0)
			gm.damage_nexus(1, 8)
		var before = gm.players[0]["nexus"]
		runner.next_round(gm) if runner.has_method("next_round") else _next_round(gm)
		check(gm.players[0]["nexus"] == before - (0 if broken else 2), "%s: %d -> %d" % ["broken" if broken else "whole", before, gm.players[0]["nexus"]])
	completed = true

func _next_round(gm):
	var round_was = gm.round_num
	var steps = 0
	while gm.round_num == round_was and gm.phase != "over" and steps < 10:
		gm.apply({"type": "pass", "player": gm.priority})
		steps += 1

func test_the_guard_feels_it_and_toppling_breaks_it():
	var gm = battle(PLAIN, {"guard": {"pips": 6, "hit_percent": 90, "hit_min": 30, "ultimate": 3, "more": 2}})
	aim(gm, 2)
	gm.damage_nexus(1, 4)
	check(gm.players[1]["guard"]["left"] == 4, "two pips for a part: %d" % gm.players[1]["guard"]["left"])
	aim(gm, 0)
	gm.damage_nexus(1, 8)
	check(gm.players[1]["guard"]["left"] == 2 and not BossGuard.broken(gm, 1), "two more")
	gm.players[1]["guard"]["left"] = 5
	aim(gm, 1)
	gm.damage_nexus(1, 10)
	check(BossGuard.broken(gm, 1) and gm.fx.any(func(e): return e["t"] == "giant_topple"), "the last part topples it")
	completed = true

func test_plating_is_off_while_its_guard_is_broken():
	var gm = battle(PLAIN, {"guard": {"pips": 6, "hit_percent": 90, "hit_min": 30, "ultimate": 3, "more": 2}})
	BossGuard.wear(gm, 1, 6, "chain")
	check(gm.damage_nexus(1, 5) == 5, "a broken giant leaves its core open")
	completed = true

func test_the_core_still_wins():
	var gm = battle()
	gm.damage_nexus(1, 43)
	gm._check_winner()
	check(gm.winner == 0, "all three parts standing, core at 0")
	gm = battle()
	gm.players[1]["nexus"] = 3
	aim(gm, 0)
	gm.damage_nexus(1, 8)
	gm._check_winner()
	check(gm.winner == 0, "a part torn off can finish it")
	completed = true

func test_lifesteal_and_events_count_the_whole_hit():
	var gm = battle()
	aim(gm, 1)
	gm.players[1]["counters"] = {}
	check(gm.damage_nexus(1, 6) == 6 and int(gm.players[1]["counters"].get("nexus_hits", 0)) == 1, "a hit on a part is a Nexus hit")
	check(int(gm.players[1].get("nexus_lost", 0)) == 0, "but the core lost nothing")
	check(battle({}).damage_nexus(1, 6) == 6, "no giant, nothing changes")
	completed = true

func test_replays_and_copies():
	var a = battle()
	for act in [{"type": "aim", "player": 0, "part": 2}, {"type": "aim", "player": 0, "part": -1}, {"type": "aim", "player": 0, "part": 1}]:
		check(a.apply(act), "aim %d" % act["part"])
	a.damage_nexus(1, 4)
	var b = a.clone()
	b.damage_nexus(1, 4)
	check(int(a.players[1]["giant"]["parts"][1]["hp"]) == 6 and int(b.players[1]["giant"]["parts"][1]["hp"]) == 2, "a look-ahead copy keeps its own giant")
	check(a.history.filter(func(h): return h["type"] == "aim").size() == 3, "aims are part of the battle's record")
	check(not a.legal_actions(0).any(func(x): return x["type"] == "aim"), "never listed: auto pass and random walkers read that list")
	completed = true

# ---------- the giants ----------
func test_every_giant_is_whole():
	var list = Giants.data()["giants"]
	check(list.size() >= 12, "%d giants" % list.size())
	check(list.filter(func(g): return g["regions"].is_empty()).size() >= 2, "some walk any road")
	for g in list:
		var c = Giants.config(g)
		check(c["parts"].size() == 3 and int(c["tear"]) > 0 and int(c["gold"]) > 0, "%s has three parts" % g["id"])
		check(Giants.powers_of(g).all(func(pw): return db.powers.has(pw) and db.powers[pw]["giant_part"]["giant"] == g["id"]), "%s: its powers exist" % g["id"])
		check(db.powers.keys().filter(func(id): return db.powers[id].get("universal", false) and Giants.powers_of(g).has(id)).is_empty(), "never offered")
		var gm = battle(c)
		for i in range(4):
			runner.put(gm, 0, "base:recruit")
			runner.put(gm, 1, "base:recruit")
			_next_round(gm)
		check(gm.error == "", "%s plays: %s" % [g["id"], gm.error])
	completed = true

func a_run(adventure, seed_value, on = true):
	var run = AdventureRun.new(db)
	run.start(adventure, "base:champ_veyra", seed_value)
	run.set_giants(on)
	return run

func giant_stops(run):
	return run.adventure()["nodes"].filter(func(n): return n.get("enemy", {}).has("giant"))

func test_a_giant_takes_a_mid_boss_stop():
	var met = 0
	var ids = {}
	for s in range(1, 31):
		var run = a_run("base:adv_undercity", s)
		var plain = a_run("base:adv_undercity", s, false)
		var stops = giant_stops(run)
		check(stops.size() <= 1, "one at most")
		if stops.is_empty():
			continue
		met += 1
		var n = stops[0]
		ids[n["enemy"]["giant"]] = true
		var was = plain.adventure()["nodes"].filter(func(x): return x["id"] == n["id"])[0]
		check(RunPacing.is_midboss(n), "a mid-boss stop")
		check(n["enemy"].get("nexus") == was["enemy"].get("nexus") and str(n.get("reward")) == str(was.get("reward")), "its Nexus and reward stay")
		check(n["enemy"]["powers"] == Giants.powers_of(Giants.giant(n["enemy"]["giant"])), "the old boss's powers are gone")
	check(met >= 14 and met <= 27, "about 70 in 100: %d of 30" % met)
	check(ids.has("thunderworks") and ids.size() >= 2, "Gearhaven's own most of the time: %s" % str(ids.keys()))
	check(str(giant_stops(a_run("base:adv_undercity", 5))) == str(giant_stops(a_run("base:adv_undercity", 5))), "the seed decides")
	completed = true

func test_where_there_is_none():
	for s in range(1, 9):
		check(giant_stops(a_run("base:adv_ashen_road", s)).is_empty(), "not on 1-star roads")
		check(giant_stops(a_run("base:adv_undercity", s, false)).is_empty(), "not when it is off")
	var run = AdventureRun.new(db)
	run.start("base:adv_undercity", "base:champ_veyra", 3)
	run.state["intro_wins"] = 0
	run.state["giants"] = true
	check(Giants.place(run, true) == "", "not for someone who has just started")
	run.state["intro_wins"] = 5
	var spots = Giants.spots(run.adventure()).size()
	check(Giants.place(run, true) != "" and Giants.spots(run.adventure()).size() == spots, "a stop with a giant is a mid-boss still")
	completed = true

func test_every_region_meets_its_giants():
	for id in db.adventures:
		var adv = db.adventures[id]
		if int(adv.get("difficulty", 1)) < 2 or adv.has("guided"):
			continue
		check(not Giants.pool(Portents.region_of(adv), Giants._roll(a_run(id, 3, false))).is_empty(), "%s has giants" % id)
	completed = true

func run_at_giant(heroics = true) -> Variant:
	for s in range(1, 40):
		var run = a_run("base:adv_undercity", s)
		var stops = giant_stops(run)
		if stops.is_empty():
			continue
		run.state["node"] = stops[0]["id"]
		run.state["position"] = stops[0]["id"]
		run.state["status"] = "combat"
		run.state["combat"] = {"heroics": heroics, "rules": Combat.RULES, "history": []}
		return run
	return null

func test_the_battle_of_a_giant_stop():
	var run = run_at_giant()
	var cfg = run.encounter_config()
	var g = cfg["enemy"]["giant"]
	check(g["parts"].size() == 3 and int(g["wear"]) == 2 and cfg["enemy"].has("guard"), "parts and a guard")
	check(g["parts"].all(func(part): return cfg["enemy"]["powers"].has(part["power"])), "every part's power is on")
	var kinds = run.stop_enemy_powers(run.current_node()).filter(func(e): return e[1] == "part")
	check(kinds.size() == 3, "the stop preview knows them as parts")
	var gm = Combat.new(db, 3)
	gm.setup(cfg)
	check(gm.players[1]["giant"]["parts"][0]["max"] > 1 and gm.error == "", "it starts")
	check(Grudges.candidate(run, run.current_node()).is_empty(), "a giant keeps no grudge")
	check(not run_at_giant(false).encounter_config()["enemy"].has("guard"), "without heroics it has parts and no guard")
	completed = true

func test_gold_is_paid_for_a_win():
	var run = run_at_giant()
	var gold = int(run.state["gold"])
	var twin = run_at_giant()
	run.finish_combat(0, run.state["nexus"], {"counters": {"gold_won": 30}, "uses": {}})
	twin.finish_combat(0, twin.state["nexus"], {"counters": {}, "uses": {}})
	check(int(run.state["gold"]) - int(twin.state["gold"]) == 30 and int(run.state["gold"]) > gold, "two parts, 30 gold")
	completed = true

# ---------- the AI ----------
func test_the_ai_takes_it_apart():
	var gm = battle()
	var ai = AIPlayer.new("aggressive", "normal")
	var act = ai.choose(gm, 0)
	check(act["type"] == "aim" and act["part"] == 2, "the eye falls first: %s" % str(act))
	gm.apply(act)
	check(ai.choose(gm, 0)["type"] != "aim", "then it plays on")
	gm.players[1]["nexus"] = 4
	act = ai.choose(gm, 0)
	check(act["type"] == "aim" and act["part"] == Giant.CORE, "a core this low is worth going for: %s" % str(act))
	var whole = battle()
	var hurt = battle()
	aim(hurt, 0)
	hurt.damage_nexus(1, 5)
	check(ai.evaluate(hurt, 0) > ai.evaluate(whole, 0), "a hit on a part is progress")
	completed = true

# ---------- run codes and the setting ----------
func test_run_codes_and_setting():
	var setup = RunCode.setup_of(db, {})
	var with = RunCode.read(db, RunCode.for_run(db, a_run("base:adv_undercity", 5).state, setup))
	var without = RunCode.read(db, RunCode.for_run(db, a_run("base:adv_undercity", 5, false).state, setup))
	check(with["error"] == "" and with["giants"] and not without["giants"], "the code says whether giants walk")
	check(bool(SettingsModel.DEFAULTS["giant_bosses"]) and SettingsModel.TAB_KEYS["gameplay"].has("giant_bosses"), "on by default, on the Gameplay tab")
	var ui = make_ui(3)
	check(not ui.giants_on(), "off outside the real game")
	ui.giants_live = true
	check(ui.giants_on(), "on in it")
	ui.profile["settings"]["giant_bosses"] = false
	check(not ui.giants_on(), "and off when you say so")
	ui.profile["settings"].erase("giant_bosses")
	completed = true

# ---------- on the screen ----------
func test_tapping_a_part_takes_aim():
	var ui = make_ui(3)
	ui.screenshot_setup("giant")
	var row = ui.screen_root.find_child("GiantParts", true, false)
	check(row != null and row.plates.size() == 3, "a plate for each part")
	check(GiantUI.hint(ui) != "" and ui._screen_part()._prompt() == GiantUI.HINT, "the prompt says how, the first time")
	GiantUI.press(ui, 1)
	check(int(ui.game.players[1]["giant"]["aim"]) == 1, "a tap aims")
	check(GiantUI.hint(ui) == "", "and the tip has done its job")
	GiantUI.press(ui, 1)
	check(int(ui.game.players[1]["giant"]["aim"]) == Giant.CORE, "a second tap goes back to the core")
	ui.game.players[1]["giant"]["parts"][1]["hp"] = 0
	GiantUI.press(ui, 1)
	check(int(ui.game.players[1]["giant"]["aim"]) == Giant.CORE, "a broken part is no target")
	completed = true

func test_blows_land_on_the_part():
	var events = [{"t": "part_hit", "p": 1, "part": 2, "amount": 5, "left": 0, "name": "The Eye"}, {"t": "part_break", "p": 1, "part": 2, "name": "The Eye"},
		{"t": "giant_topple", "p": 1}, {"t": "strike", "src": 5, "nexus": 1, "amount": 6}]
	var steps = GiantUI.steps(events, [{"anim": "lunge", "at": 0.4, "nexus": 1}], true)
	var by = {}
	for st in steps:
		by[st["anim"]] = st
	check(int(by["lunge"]["part"]) == 2 and int(by["lunge"]["giant"]) == 1, "the strike flies at the part")
	check(is_equal_approx(by["part_hit"]["at"], 0.4 + GiantUI.LAND), "the hit shows as it lands: %s" % str(by["part_hit"]))
	check(by["part_break"]["at"] > by["part_hit"]["at"] and by["giant_topple"]["at"] > by["part_break"]["at"], "then it breaks, then the giant falls")
	check(GiantUI.aim_point({"anim": "part_hit", "part": 1}, [{}, {}]) == null and GiantUI.aim_point({"part": 1, "giant": 1}, [{}, {}]) == null, "no giant, no spot")
	var said = BoardHistory.entries(db, {}, {}, events).map(func(e): return e["text"])
	check(said.has("The Eye broken: its power is gone") and said.has("The giant is toppled"), "the battle's history tells it: %s" % str(said))
	completed = true

func test_the_stop_shows_its_giant():
	var run = run_at_giant()
	var n = run.current_node()
	check(AdventureFeel.enemy_art(db, n).contains("art/giants/"), "its own painting, not its deck's champion")
	check(AdventureFeel.go_text(n) == "FACE THE GIANT", "the button says who waits")
	var words = AdventureFeel.stakes(run, n, true).map(func(st): return st[1])
	check(words.has("GIANT: 3 PARTS TO BREAK") and words.has("+15 gold per part"), "what is at stake: %s" % str(words))
	var sides = VsIntro.plan(db, {"sides": [{"name": "You", "cards": ["base:veyra"]}, {"name": n["name"], "cards": ["base:recruit"], "picture": "x.jpg", "kind": "giant", "alone": true}]}, 0)
	check(sides[1]["champions"].is_empty() and sides[1]["rank"] == "giant" and not sides[0]["champions"].is_empty(), "alone on its half of the versus page")
	completed = true
