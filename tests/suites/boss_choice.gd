extends "res://tests/suite.gd"
# A choice of final boss (src/adventure/boss_choice.gd, src/ui/boss_choice_ui.gd).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const BossChoice = preload("res://src/adventure/boss_choice.gd")
const BossChoiceUI = preload("res://src/ui/boss_choice_ui.gd")
const ShortRoad = preload("res://src/adventure/short_road.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const Goals = preload("res://src/progression/goals.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const CHAMP = "base:champ_veyra"
const ADV = "base:adv_ashen_road"
const NIGHTMARE = "base:adv_nightmare_crown"

func _run(seed_value := 5, adv_id := ADV, opts := {}, champ := CHAMP):
	var run = AdventureRun.new(db)
	run.start(adv_id, champ, seed_value, {}, [], "", opts)
	run.set_boss_choice(true)
	return run

# Everything but the last stop is done.
func _at_the_end(run) -> String:
	var at = BossChoice.of(run)["at"]
	run.state["completed"] = []
	for n in run.adventure()["nodes"]:
		if n.get("next", []).has(at):
			run.state["completed"] = [n["id"]]
			run.state["position"] = n["id"]
	return at

func _win(run, node_id):
	run.enter(node_id)
	check(run.state["status"] == "combat", "the boss fight starts: " + run.state["status"])
	run.finish_combat(0, 20)

# The choices of the rewards of a won stop, one after the other.
func _kinds(run) -> Array:
	var out = []
	while run.state["status"] == "reward" and out.size() < 12:
		out.append([str(run.state["offer"].get("kind", "")), str(run.state["offer"].get("min_rarity", ""))])
		run.choose_reward(0)
	return out

func _with_prize(id, i := 0, opts := {}) -> Variant:
	var run = _run(1, ADV, opts)
	for s in range(1, 200):   # deal again rather than start again: starting a run is slow
		run.state["seed"] = s
		run.set_boss_choice(true)
		if BossChoice.prize_of(BossChoice.stop_with(run, i)) == id:
			return run
	check(false, "no road with the prize " + id)
	return null

func test_two_bosses_and_two_prizes():
	var roads = 0
	var db = runner.bundled_db()
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, 11, {}, [], "", {})
	for id in db.adventures:
		if db.adventures[id].get("generated", false) or db.adventures[id].has("guided"):
			continue
		run.state["adventure"] = id   # (starting forty runs would be slow)
		run.state["map_nodes"] = db.adventures[id]["nodes"]
		run.set_boss_choice(true)
		var c = BossChoice.of(run)
		check(not c.is_empty(), "no choice on " + id)
		if c.is_empty():
			continue
		roads += 1
		var was = db.adventures[id]["nodes"].filter(func(n): return n["id"] == c["at"])[0]
		var own = BossChoice.stop_with(run, 0)
		var other = BossChoice.stop_with(run, 1)
		check(own["name"] == was["name"] and own["enemy"] == was["enemy"], "the road's own boss is as it was: " + id)
		check(other["name"] != own["name"] and other["id"] == own["id"] and other.get("reward") == own.get("reward"), "the same stop and reward, another boss: " + id)
		check(other["enemy"].get("nexus") == own["enemy"].get("nexus"), "with this road's Nexus: " + id)
		check(BossChoice.playable(db, other["enemy"]), "that can be fought: " + id)
		var prizes = [BossChoice.prize(run, own), BossChoice.prize(run, other)]
		check(prizes[0]["id"] != prizes[1]["id"], "each its own prize: " + id)
		for p in prizes:
			check(p["text"] != "" and not "{" in p["text"], "in whole words: " + p["text"])
		check(run.is_final_boss(other) and run.boss_phase(other) != "", "with a second phase: " + id)
		check(not run.stop_enemy_powers(other).is_empty(), "and powers to look at: " + id)
	check(roads >= 40, "%d roads" % roads)
	completed = true

func test_challengers_fit_the_road():
	var db = runner.bundled_db()
	for id in [ADV, NIGHTMARE]:
		var adv = db.adventures[id]
		var from = BossChoice.challengers(db, adv, adv["nodes"], CHAMP)
		check(from.size() >= 2, "%s has some choice: %d" % [id, from.size()])
		for f in from:
			var road = db.adventures[f["adventure"]]
			check(bool(road.get("nightmare", false)) == bool(adv.get("nightmare", false)) and absi(int(road["difficulty"]) - int(adv["difficulty"])) <= 1, "about as hard: " + f["adventure"])
			check(f["adventure"] != id and not f["stop"].has("secret") and not f["stop"].get("secret_boss", false), "no secret bosses")
			check(str(db.decks.get(str(f["stop"]["enemy"].get("deck", "")), {}).get("champion", "")) != CHAMP, "never yourself")
	completed = true

func test_the_same_seed_gives_the_same_choice():
	var a = _run(77).state["boss_choice"]
	check(a == _run(77).state["boss_choice"], "the same run, the same bosses")
	var names = {}
	var run = _run()
	for s in range(1, 30):
		run.state["seed"] = s
		run.set_boss_choice(true)
		names[run.state["boss_choice"]["other"]["name"]] = true
	check(names.size() >= 2, "other runs meet others: %d" % names.size())
	check(db.adventures[ADV]["nodes"].all(func(n): return not n.has("prize")), "the content stays as it is")
	completed = true

func test_choosing():
	var run = _run()
	var c = BossChoice.of(run)
	var at = c["at"]
	check(BossChoice.open_at(run, at) and not BossChoice.pick(run, 1), "not before you are there")
	_at_the_end(run)
	var other = BossChoice.stop_with(run, 1)
	check(not BossChoice.pick(run, 2) and BossChoice.pick(run, 1), "one of the two")
	check(run.node(at)["name"] == other["name"] and run.node(at)["prize"] == other["prize"], "it stands there now")
	check(not BossChoice.open_at(run, at) and not BossChoice.pick(run, 0), "and that is that")
	var saved = JSON.parse_string(JSON.stringify(run.state))
	var again = AdventureRun.new(db, saved)
	check(again.node(at)["name"] == other["name"] and not BossChoice.open_at(again, at), "also after loading")
	_win(again, at)
	check(again.state["story"].any(func(m): return m["k"] == "challenger" and m["w"]["other"] == str(c["own"]).get_slice(",", 0)), "the story tells it")
	completed = true

func test_going_in_without_choosing():
	var run = _run()
	var at = _at_the_end(run)
	var own = run.node(at)["name"]
	_win(run, at)
	check(BossChoice.of(run)["picked"] == 0 and run.node(at)["name"] == own, "the road's own boss")
	check(not run.state.get("story", []).any(func(m): return m["k"] == "challenger"), "no challenger in the story")
	completed = true

func test_prizes_to_keep():
	var plain = AdventureRun.new(db)
	plain.start(ADV, CHAMP, 5, {}, [], "", {})
	var run = _run(5)
	var at = _at_the_end(run)
	plain.state["completed"] = run.state["completed"].duplicate()
	plain.state["position"] = run.state["position"]
	_win(plain, at)
	var usual = _kinds(plain)
	for id in ["treasure", "relic"]:
		var r = _with_prize(id)
		_win(r, _at_the_end(r))
		var got = _kinds(r)
		check(got.size() == usual.size() + 1, "%s: one more choice (%s, usual %s)" % [id, got, usual])
		check(got[-1][0] == ("loot" if id == "treasure" else "relic"), "%s: %s" % [id, got])
		check(id != "relic" or got[-1][1] == "epic", "epic or better")
		check(r.state["status"] == "won", "and the road is won")
	var f = _with_prize("forge")
	var before = AdventureRun.RelicForge.drop_of(f, f.node(BossChoice.of(f)["at"]))
	_win(f, _at_the_end(f))
	var sum = 0
	for k in f.state["forge_mats"]:
		sum += int(f.state["forge_mats"][k])
	var usual_sum = 0
	for k in before:
		usual_sum += int(before[k])
	check(sum == usual_sum + BossChoice.MATERIALS + 1 and int(f.state["forge_mats"].get("forge_crown", 0)) >= 1, "forge materials: %s" % f.state["forge_mats"])
	completed = true

func _pay(prize):
	var ui = make_ui(3)
	var state = {"status": "won", "adventure": ADV, "champion_id": CHAMP, "xp": 200, "stats": {"wins": 5}, "completed": [], "seed": 1}
	if prize != "":
		state["boss_prize"] = prize
	var result = ui.progression.apply_run(state)
	ui.free()
	return result

func test_prizes_that_pay_more():
	var plain = _pay("")
	var taught = _pay("teaching")
	var rich = _pay("purse")
	check(taught["xp"] == int(round(plain["xp"] * 1.5)) and taught["currencies"] == plain["currencies"], "half as much XP again: %d and %d" % [plain["xp"], taught["xp"]])
	check(rich["xp"] == plain["xp"], "the purse pays no XP")
	var more = 0
	for k in plain["currencies"]:
		check(rich["currencies"][k] >= plain["currencies"][k], "never less " + k)
		more += 1 if rich["currencies"][k] > plain["currencies"][k] else 0
	check(more > 0, "but more currencies: %s, %s" % [plain["currencies"], rich["currencies"]])
	check(rich["boss_prize"] == "purse" and not plain.has("boss_prize"), "the results say so")
	completed = true

func test_quick_runs_pay_by_length():
	var run = _run(1, ADV, {"short": true})
	for s in range(1, 25):
		run.state["seed"] = s
		run.set_boss_choice(true)
		check(ShortRoad.on(run.state) and not BossChoice.of(run).is_empty(), "a quick run chooses too")
		for i in 2:
			check(BossChoice.PRIZES[BossChoice.prize_of(BossChoice.stop_with(run, i))]["group"] == "pay", "prizes that pay by length")
	completed = true

func test_where_there_is_no_choice():
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, 3, {}, [], "", {})
	check(BossChoice.of(run).is_empty() and not BossChoice.open_at(run, "x"), "off unless the game turns it on")
	run.set_boss_choice(true)
	run.set_boss_choice(false)
	check(BossChoice.of(run).is_empty(), "and off again")
	run.state["guided"] = {}
	run.set_boss_choice(true)
	check(BossChoice.of(run).is_empty(), "not in the guided adventure")
	completed = true

func test_a_pack_switched_off():
	var run = _run(9)
	var own = run.node(BossChoice.of(run)["at"])["name"]
	var saved = JSON.parse_string(JSON.stringify(run.state))
	saved["boss_choice"]["other"]["enemy"] = {"deck": "gone:deck"}
	var again = AdventureRun.new(db, saved)
	check(BossChoice.of(again).is_empty() and again.node(run.state["boss_choice"]["at"])["name"] == own, "the road goes on with its own boss")
	completed = true

func test_a_grudge_stays_with_its_boss():
	var run = _run(9)
	var at = BossChoice.of(run)["at"]
	BossChoice._change(run, func(n): n["grudge"] = {"key": "k"})
	run.state["grudge"] = {"key": "k", "stop": at}
	check(BossChoice.stop_with(run, 0).has("grudge") and not BossChoice.stop_with(run, 1).has("grudge"), "the other boss has none")
	_at_the_end(run)
	BossChoice.pick(run, 1)
	check(not run.node(at).has("grudge") and not run.state.has("grudge"), "it stays unsettled when you choose the other")
	completed = true

func test_run_codes_carry_it():
	var info = {"kind": "adventure", "id": ADV, "champion": CHAMP, "seed": 1234, "boss_choice": true}
	var back = RunCode.read(db, RunCode.make(db, info))
	check(back["error"] == "" and back["boss_choice"] and not back["short"], "a shared run has the same choice: " + str(back.get("error")))
	info["short"] = true
	back = RunCode.read(db, RunCode.make(db, info))
	check(back["boss_choice"] and back["short"], "also a quick one")
	info.erase("boss_choice")
	check(not RunCode.read(db, RunCode.make(db, info))["boss_choice"], "or has none")
	completed = true

# ---------- on screen ----------
func _ui_run():
	var ui = make_ui(3)
	ui.boss_choice_live = true
	ui.start_adventure(ADV, CHAMP, 21)
	return ui

func _find(ui, name):
	return ui.adventure_ui.stop_preview.find_child(name, true, false) if ui.adventure_ui.stop_preview != null else null

func test_the_page():
	var ui = _ui_run()
	var run = ui.run
	var c = BossChoice.of(run)
	check(not c.is_empty(), "the real game turns it on")
	ui.adventure_ui.show_map()
	var stop = ui.screen_root.find_child("Stop_" + c["at"], true, false)
	check(stop != null and stop.sub == "Choose one of two" and stop.picture_2 != null, "the stop shows both faces")
	ui.adventure_ui._on_stop(c["at"])
	check(ui.adventure_ui.stop_preview.name == "BossChoice", "a tap opens the page from anywhere")
	check(_find(ui, "BossFace0") == null and _find(ui, "BossDetails1") != null, "to look, not to go in")
	for i in 2:
		var card = _find(ui, "Boss%d" % i)
		check(card.find_child("BossName", true, false).text == BossChoice.stop_with(run, i)["name"], "boss %d by name" % i)
		check(card.find_child("PrizeText", true, false).text == BossChoice.prize(run, BossChoice.stop_with(run, i))["text"], "and its prize")
	_find(ui, "BossDetails1").pressed.emit()
	check(ui.adventure_ui.stop_preview.name == "StopPreview" and _find(ui, "StopName").text == c["other"]["name"], "details of the other one")
	_find(ui, "StopClose").pressed.emit()
	check(ui.adventure_ui.stop_preview.name == "BossChoice", "and back to both")
	ui.adventure_ui.close_stop_preview()
	_at_the_end(run)
	ui.profile["settings"]["stop_preview"] = false
	ui.adventure_ui.show_map()
	ui.adventure_ui._on_stop(c["at"])
	check(_find(ui, "BossFace1") != null, "now you can choose, also with previews off")
	_find(ui, "BossFace1").pressed.emit()
	check(run.state["status"] == "combat" and run.current_node()["name"] == c["other"]["name"], "and the one you chose waits inside")
	ui.free()
	completed = true

func test_the_switch():
	var ui = make_ui(3)
	check(not ui.boss_choice_on(), "off in tests")
	ui.boss_choice_live = true
	check(ui.boss_choice_on(), "on in the game")
	ui.profile["settings"]["boss_choice"] = false
	check(not ui.boss_choice_on(), "unless you switch it off")
	ui.free()
	completed = true
