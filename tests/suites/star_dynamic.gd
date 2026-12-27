extends "res://tests/suite.gd"
# Stronger, more dynamic star powers (Thomas, 2026-12-24; tools/star_dynamic): choose_one, meters and their place under
# the deck pile, guest stars with meters, and the raised bonus stars.
const Effects = preload("res://src/engine/effects.gd")
const GuestStars = preload("res://src/adventure/guest_stars.gd")
const PlaystyleCounters = preload("res://src/content/playstyle_counters.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func put(g, p, id):
	return runner.put(g, p, id)

func run_effect(g, effect, extra = {}):
	runner.run_effect(g, effect, extra)

func fire(g, p, trigger, info = {}):
	g._fire_powers(p, trigger, info)
	g._resolve_events()
	g._check_deaths()
	g._settle()

func _choosers(d) -> Array:
	var out = []
	for id in d.powers:
		if d.powers[id].get("kind", "") == "star_power" and not id.contains("^"):
			for a in d.powers[id].get("abilities", []):
				for e in a.get("effects", []):
					if e.get("op", "") == "choose_one":
						out.append([id, a, e])
	return out

func _offer(options, labels):
	var g = make_game()
	Effects.run_list(g, [{"op": "choose_one", "options": options, "labels": labels}, {"op": "draw", "amount": 1}],
		{"player": 0, "source": -1, "power": "base:star_veyra_6"})
	return g

func test_choose_one_waits_and_runs_only_the_pick():
	var options = [[{"op": "damage", "target": "enemy_nexus", "amount": 3}], [{"op": "add_counter", "counter": "ice", "amount": 1}]]
	var g = _offer(options, "Fire: Deal 3 to the enemy Nexus.\nIce: Count 1.")
	check(g.choices.size() == 1 and g.choices[0]["kind"] == "mode", "the battle waits for your pick")
	check(g.choices[0]["options"] == ["Fire: Deal 3 to the enemy Nexus.", "Ice: Count 1."], "the options carry their words")
	var nexus = g.players[1]["nexus"]
	var hand = g.players[0]["hand"].size()
	check(not g.apply({"type": "pass", "player": 0}), "nothing else can be done first")
	check(g.legal_actions(0).size() == 2, "one action per option")
	check(g.apply({"type": "choose", "player": 0, "index": 1}), "the second option is picked")
	check(int(g.players[0]["counters"].get("ice", 0)) == 1 and g.players[1]["nexus"] == nexus, "only the picked option happens")
	check(g.players[0]["hand"].size() == hand + 1, "then the rest of the star goes on")
	check(g.choices.is_empty(), "and the battle goes on")
	completed = true

func test_the_ai_picks_the_better_option():
	var ai = AIPlayer.new("midrange", "normal")
	var g = _offer([[{"op": "heal", "target": "own_nexus", "amount": 1}], [{"op": "damage", "target": "enemy_nexus", "amount": 99}]], "Rest: Heal 1.\nEnd: Deal 99.")
	var act = ai.choose(g, 0)
	check(act["type"] == "choose" and int(act["index"]) == 1, "a winning option is taken: %s" % [act])
	completed = true

func test_a_battle_with_a_pick_replays_the_same():
	var options = [[{"op": "buff", "target": "all_allies", "power": 2, "health": 0}], [{"op": "add_counter", "counter": "ice", "amount": 1}]]
	var g = _offer(options, "A: a.\nB: b.")
	var copy = g.clone()
	g.apply({"type": "choose", "player": 0, "index": 1})
	check(copy.choices.size() == 1, "a look-ahead copy keeps its own pick")
	copy.apply({"type": "choose", "player": 0, "index": 1})
	check(int(copy.players[0]["counters"].get("ice", 0)) == 1, "and it plays out the same")
	completed = true

func test_every_choosing_star_names_its_options():
	var d = runner.bundled_db()
	var all = _choosers(d)
	check(all.size() >= 40, "many stars offer a choice (%d)" % all.size())
	var bad = []
	for row in all:
		var words = str(row[2].get("labels", "")).split("\n", false)
		if words.size() != row[2]["options"].size() or Array(words).any(func(w): return not w.contains(": ")):
			bad.append(row[0])
	check(bad.is_empty(), "each option has a name and its rules: " + str(bad))
	completed = true

func test_every_choosing_star_can_be_picked():
	var d = runner.bundled_db()
	var bad = []
	for row in _choosers(d):
		for i in range(row[2]["options"].size()):
			var g = runner.pack_game(d)
			put(g, 0, "base:troll")
			put(g, 1, "base:troll")
			Effects.run_list(g, [row[2].duplicate(true)], {"player": 0, "source": -1, "power": row[0]})
			if g.choices.is_empty() or not g.apply({"type": "choose", "player": 0, "index": i}):
				bad.append("%s option %d" % [row[0], i])
	check(bad.is_empty(), "every option of every star can be taken: " + str(bad))
	completed = true

func test_prestige_raises_the_words_of_each_option():
	var d = runner.bundled_db()
	var bad = []
	var grew = 0
	for row in _choosers(d):
		var up = row[0] + "^1"
		if not Prestige.materialize(d, up):
			continue
		var a = str(row[2]["labels"]).split("\n")
		for ab in d.powers[up]["abilities"]:
			for e in ab.get("effects", []):
				if e.get("op", "") == "choose_one" and e["options"].size() == row[2]["options"].size():
					var b = str(e["labels"]).split("\n")
					if a.size() != b.size():
						bad.append(row[0])
					elif a != b:
						grew += 1
	check(bad.is_empty(), "one line per option stays: " + str(bad))
	check(grew > 10, "and the words show the bigger numbers (%d)" % grew)
	completed = true

func test_a_meter_fires_every_nth_time_and_shows():
	var g = make_game(["base:star_orla_4"])
	var u = put(g, 0, "base:troll")
	var bar = PlaystyleCounters.meters(g, 0)
	check(bar.size() == 1 and bar[0]["text"] == "Masterwork 0/5", "the meter starts empty: %s" % [bar])
	for i in range(4):
		fire(g, 0, "ally_equipped", {"event_unit": u["uid"]})
	check(PlaystyleCounters.meters(g, 0)[0]["text"] == "Masterwork 4/5", "it fills: %s" % [PlaystyleCounters.meters(g, 0)])
	check(not g.has_kw(u, "quick_attack"), "nothing yet")
	check(PlaystyleCounters.line(g, 0).contains("Masterwork 4/5"), "it stands under your deck pile: " + PlaystyleCounters.line(g, 0))
	fire(g, 0, "ally_equipped", {"event_unit": u["uid"]})
	check(g.has_kw(u, "quick_attack"), "the 5th equip is the masterwork")
	check(PlaystyleCounters.meters(g, 0)[0]["text"] == "Masterwork 0/5", "and the count starts again")
	check(PlaystyleCounters.items(g, 0).size() <= PlaystyleCounters.MAX_ITEMS, "never more than fits")
	completed = true

func test_meters_read_well_on_every_star():
	var d = runner.bundled_db()
	var g = runner.pack_game(d)
	var bad = []
	var n = 0
	for id in d.powers:
		if d.powers[id].get("kind", "") != "star_power" or id.contains("^"):
			continue
		g.players[0]["powers"] = [id]
		for it in PlaystyleCounters.meters(g, 0):
			n += 1
			var owner = str(d.powers[id].get("champion", "")).get_slice("champ_", 1).get_slice("_", 0)
			if it["text"].length() > 26 or it["text"].to_lower().begins_with(owner + " ") and it["counter"].get_slice_count("_") > 1:
				bad.append(it["text"])
	check(n > 200, "many stars have a meter (%d)" % n)
	check(bad.is_empty(), "short names without the champion's own: " + str(bad))
	completed = true

func test_stars_with_their_own_meter_can_be_guests():
	var d = runner.bundled_db()
	var with_meter = GuestStars.portable(d).filter(func(id): return JSON.stringify(d.powers[id]["abilities"]).contains("counter_steps"))
	check(with_meter.size() > 10, "meters travel with their star (%d)" % with_meter.size())
	completed = true

func test_a_star_that_hurts_you_keeps_its_price():
	var d = runner.bundled_db()
	var hit = []
	for a in d.powers["base:star_veyra_1"]["abilities"]:
		for e in a["effects"]:
			if e["op"] == "damage":
				hit.append(int(e["amount"]))
	check(hit == [1], "Veyra still only pays 1: " + str(hit))
	var g = make_game(["base:star_veyra_6"])
	var u = put(g, 0, "base:troll")
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": u["uid"]})
	check(int(g.players[0]["counters"].get("bled_round", 0)) == 1, "her 6-star still counts survivals")
	completed = true

# The enemies grow with the stars your champion has lit; your own side never changes (AdventureRun.STARS_ANSWER).
func test_enemies_answer_the_stars():
	var kept = AdventureRun.STARS_ANSWER
	var kept_own = AdventureRun.OWN_SET_ANSWER   # tests/suites/star_sets.gd looks at that one
	AdventureRun.OWN_SET_ANSWER = {"boosted": {"normal": 0, "nightmare": 0}, "balanced": {"normal": 0, "nightmare": 0}}
	for setting in kept:
		for row in kept[setting].values():
			check(row["nexus"] >= 0 and row["power"] >= 0, "enemies only ever gain (%s)" % setting)
	AdventureRun.STARS_ANSWER = {"boosted": {"normal": {"nexus": 60, "power": 12}, "nightmare": {"nexus": 0, "power": 0}},
		"balanced": {"normal": {"nexus": 60, "power": 12}, "nightmare": {"nexus": 0, "power": 0}}}
	var stars = range(1, 7).map(func(n): return "base:star_veyra_%d" % n)
	var answers = []
	for lit in [0, 3, 6]:
		var run = AdventureRun.new(db)
		run.start("base:adv_ashen_road", "base:champ_veyra", 5, {})
		run.state["powers"] = stars.slice(0, lit)
		answers.append(run.stars_answer())
		if lit == 6:
			run.state["status"] = "combat"
			run.state["combat"] = {"seed": 1, "history": [], "enemy_tuning": AdventureRun.STARS_TUNING - 1}
			check(run.stars_answer() == {"nexus": 0, "power": 0}, "a battle saved before keeps its enemy")
	check(answers == [{"nexus": 0, "power": 0}, {"nexus": 30, "power": 6}, {"nexus": 60, "power": 12}], "by the stars that are lit: " + str(answers))
	AdventureRun.STARS_ANSWER = kept
	AdventureRun.OWN_SET_ANSWER = kept_own
	completed = true
