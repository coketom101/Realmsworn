extends "res://tests/suite.gd"
# Day and night on the road (src/adventure/day_night.gd): the clock by columns, night foes and effects, the pay and
# sleeping until dawn at a camp.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const Foes = preload("res://src/adventure/foes.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const NightUI = preload("res://src/ui/night_ui.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const Validator = preload("res://src/content/validator.gd")
const ADV = "base:adv_iron_march"
const CHAMP = "base:champ_veyra"

func _run(seed_value = 11, adv = ADV, on = true):
	var run = AdventureRun.new(db)
	run.start(adv, CHAMP, seed_value)
	run.set_day_night(on)
	return run

func _nights(run) -> Array:
	return run.adventure()["nodes"].filter(func(n): return DayNight.is_night(run, n))

func _battle(n) -> bool:
	return DayNight.BATTLES.has(str(n.get("type", "")))

# Puts the run on a battle stop as a new battle (as enter() does, without walking the map).
func _battle_at(run, n):
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}

func test_the_clock():
	var st = {"night": {"from": 0, "day": 4, "last": 20, "at": {}}}
	var line = ""
	for c in range(22):
		line += "n" if DayNight.night_at(st, c) else "."
	check(line == "....nnn.....nnn.....n.".substr(0, 20) + "..", "4 stops of day, then 3 of night and 5 of day in turn, and dawn at the last boss: " + line)
	check(not DayNight.night_at({}, 5), "without the switch it is never night")
	for adv_id in db.adventures:
		var adv = db.adventures[adv_id]
		var run = _run(3, adv_id)
		if not DayNight.on(run.state):
			continue
		var dark = _nights(run)
		check(not dark.is_empty(), "%s has a night" % adv_id)
		check(not dark.any(func(n): return run.is_final_boss(n) and not n.has("secret")), "%s: its last boss is met by day" % adv_id)
		for id in adv["start"]["nodes"]:
			check(not DayNight.is_night(run, run.node(id)), "%s starts by day" % adv_id)
		check(dark.size() < adv["nodes"].size() * 0.5, "%s: most of the road is by day (%d of %d)" % [adv_id, dark.size(), adv["nodes"].size()])
	completed = true

func test_no_time_of_day_where_it_does_not_belong():
	check(_nights(_run(11, ADV, false)).is_empty(), "off: no nights")
	var run = _run()
	run.state["guided"] = {}
	run.set_day_night(true)
	check(not DayNight.on(run.state), "never in a guided run")
	run = _run()
	run.state["intro_wins"] = 0
	run.set_day_night(true)
	check(not DayNight.on(run.state), "a new player's first road stays in daylight")
	run.state["intro_wins"] = 1
	run.set_day_night(true)
	check(DayNight.on(run.state), "and meets its first night after a win")
	completed = true

func test_same_seed_same_nights():
	var a = _run(21)
	var b = _run(21)
	check(JSON.stringify(a.state["night"]) == JSON.stringify(b.state["night"]), "the same seed has the same clock")
	check(JSON.stringify(a.adventure()["nodes"]) == JSON.stringify(b.adventure()["nodes"]), "and the same night foes")
	var clocks = {}
	for s in range(30, 50):
		clocks[int(_run(s).state["night"]["day"])] = true
	check(clocks.size() == 3, "seeds change when the first night falls (%s)" % str(clocks.keys()))
	# a saved run (JSON turns whole numbers into floats) reads the same
	var c = AdventureRun.new(db)
	c.state = JSON.parse_string(JSON.stringify(a.state))
	check(_nights(c).map(func(n): return n["id"]) == _nights(a).map(func(n): return n["id"]), "a loaded run keeps its nights")
	completed = true

func test_night_foes_only_at_night():
	var met = {}
	for s in range(1, 13):
		var run = _run(s)
		for n in run.adventure()["nodes"]:
			var id = str(n.get("enemy", {}).get("foe", ""))
			if id == "" or not db.foes[id].get("night", false):
				continue
			met[id] = true
			check(DayNight.is_night(run, n) and n.has("by_day"), "%s stands at a night stop and remembers the day's enemy" % id)
			check(n["name"] == db.foes[id]["name"], "the stop is named after it")
			for pw in db.foes[id]["powers"]:
				check(n["enemy"]["powers"].has(pw), "it brings its own powers")
			var day = n["by_day"]["enemy"]
			if day.get("foe_rolled", false):
				for pw in db.foes[day["foe"]]["powers"]:
					check(not n["enemy"]["powers"].has(pw), "and not those of the day's foe")
			check(n["enemy"].get("nexus") == day.get("nexus"), "the stop keeps its Nexus")
	check(met.size() >= 6, "many of them come out over a few runs (%d)" % met.size())
	var foes = Foes.new(db)
	for adv_id in db.adventures:
		for t in Foes.STOP_TYPES:
			check(not foes.pool(db.adventures[adv_id], t).any(func(id): return db.foes[id].get("night", false)), "never rolled by day (%s)" % adv_id)
	var v = Validator.new(db)
	for id in db.foes:
		if db.foes[id].get("night", false):
			check(v.validate("foes", db.foes[id]).is_empty(), "%s is valid" % id)
	for tier in range(1, 14):
		for t in Foes.STOP_TYPES:
			if tier == 1 and t == "elite":   # no elites there by day either
				continue
			check(db.foes.keys().any(func(id): return db.foes[id].get("night", false) and foes.fits(db.foes[id], tier, t)), "there is a night %s for difficulty %d" % [t, tier])
	completed = true

func test_kept_enemies_stay():
	var run = _run(5, ADV, false)
	var copy = run.adventure()["nodes"].duplicate(true)
	for n in copy:
		if typeof(n.get("enemy")) == TYPE_DICTIONARY:
			n["enemy"]["fixed"] = true
	run.state["map_nodes"] = copy
	run.set_day_night(true)
	check(not run.adventure()["nodes"].any(func(n): return n.has("by_day")), "fixed enemies (grudge foes, set roads) are never replaced")
	check(_nights(run).any(func(n): return _battle(n) and DayNight.effect(run, n) != ""), "but their nights still have a night effect")
	completed = true

func test_night_battles_are_harder_and_pay():
	var run = _run(7)
	var checked = {}
	for n in _nights(run):
		if not _battle(n) or checked.has(n["type"]):
			continue
		checked[n["type"]] = true
		_battle_at(run, n)
		var night = run.encounter_config()
		var clock = run.state["night"]
		run.state.erase("night")
		var day = run.encounter_config()
		run.state["night"] = clock
		check(int(night["enemy"]["nexus"]) > int(day["enemy"]["nexus"]), "%s: more Nexus at night (%d, by day %d)" % [n["type"], night["enemy"]["nexus"], day["enemy"]["nexus"]])
		var fx = DayNight.effect(run, n)
		check(fx != "" and night["enemy"]["powers"].has(fx) and not day["enemy"]["powers"].has(fx), "and one more effect: " + fx)
		check(str(night.get("night", "")) == fx and not day.has("night"), "the battle knows it is night")
		check(run.stop_enemy_powers(n).any(func(e): return e[0] == fx and e[1] == "night"), "the map tells before you go")
		var gold = int(run.state["gold"])
		var clone = AdventureRun.new(db)
		clone.state = run.state.duplicate(true)
		clone.state.erase("night")
		clone.finish_combat(0, clone.state["nexus"])
		run.finish_combat(0, run.state["nexus"])
		check(int(run.state["gold"]) - gold == int(clone.state["gold"]) - gold + DayNight.GOLD[n["type"]], "%s: the night pays %d more" % [n["type"], DayNight.GOLD[n["type"]]])
		if str(n.get("reward", {}).get("choose", "")) == "card":
			check(run.state["offer"]["options"].size() == clone.state["offer"]["options"].size() + 1, "and one more card to pick from")
		check(int(run.state["stats"]["nights_won"]) == checked.size(), "nights won are counted")
	check(checked.has("encounter"), "a night encounter was checked")
	for tier in range(1, 14):
		check(DayNight.night_effects(db).any(func(id):
			var t = db.powers[id]["node_effect"]["tiers"]
			return int(t[0]) <= tier and tier <= int(t[1])), "there is a night effect for difficulty %d" % tier)
	completed = true

func test_sleep_until_dawn():
	var run = null
	var camp = null
	for adv_id in db.adventures:
		for s in range(1, 6):
			var r = _run(s, adv_id)
			for n in _nights(r):
				if camp == null and n["type"] == "healer" and DayNight.night_at(r.state, DayNight.column_of(r.state, n) + 1):
					run = r
					camp = n
	check(camp != null, "some road has a camp with more night behind it")
	if camp == null:
		completed = true
		return
	var c = DayNight.column_of(run.state, camp)
	run.state["node"] = camp["id"]
	run.state["status"] = "healer"
	check(DayNight.can_sleep(run) and DayNight.now(run), "you can sleep here")
	run.use_healer()
	check(run.state["status"] == "map" and not DayNight.now(run), "you wake up by day")
	for k in range(1, DayNight.DAY + 1):
		check(not DayNight.night_at(run.state, c + k), "a whole day lies ahead (%d)" % k)
	for n in run.adventure()["nodes"]:
		if DayNight.column_of(run.state, n) > c:
			check(DayNight.is_night(run, n) or not n.has("by_day"), "the day's enemies are back at stops that are day now (%s)" % n["id"])
	completed = true

func test_forecast_and_switches():
	var run = _run(11)
	run.state["night"]["day"] = 4
	check(DayNight.forecast(run) == "Night in 4 stops", "from the start: " + DayNight.forecast(run))
	run.state["night"]["from"] = -5
	check(DayNight.forecast(run) == "Dawn in 2 stops", "at night: " + DayNight.forecast(run))
	run.state["night"]["from"] = 50
	check(DayNight.forecast(run) == "", "no more nights: " + DayNight.forecast(run))
	check(DayNight.forecast(_run(11, ADV, false)) == "", "nothing to say when it is off")
	# run codes carry it, the setting turns it off
	var fields = {"kind": "adventure", "id": ADV, "champion": CHAMP, "seed": 9, "content": db.content_key, "day_night": true}
	check(RunCode.read(db, RunCode.make(db, fields))["day_night"], "a run code carries it")
	fields["day_night"] = false
	check(not RunCode.read(db, RunCode.make(db, fields))["day_night"], "or that it is off")
	var ui = make_ui(3)
	ui.night_live = true
	check(ui.night_on(), "on by default")
	ui.profile["settings"]["day_night"] = false
	check(not ui.night_on(), "the setting turns it off")
	ui.profile["settings"].erase("day_night")
	completed = true

# The run put next to its first night battle: [ui, stop id].
func _at_night(type := "encounter") -> Array:
	var ui = make_ui(3)
	ui.night_live = true
	for s in range(300, 400):
		ui.saves.delete_run(ui.PROFILE)
		ui.run = null
		ui.start_adventure("base:adv_frostmere", "base:starter_veyra", s)
		for step in range(30):
			var open = ui.run.available_nodes()
			for id in open:
				if str(ui.run.node(id)["type"]) == type and DayNight.is_night(ui.run, ui.run.node(id)):
					return [ui, id]
			if open.is_empty():
				break
			ui.run.state["completed"].append(open[0])
			ui.run.state["position"] = open[0]
	check(false, "a road leads to a night " + type)
	return [ui, ""]

func test_on_the_screen():
	NightUI.last = {}
	var got = _at_night()
	var ui = got[0]
	var run = ui.run
	ui.show_run()
	var sky = ui.screen_root.find_child("NightSky", true, false)
	check(sky != null and not sky.bands.is_empty(), "the map's nights are drawn")
	if sky != null:
		var band = sky.bands[0]
		for n in run.adventure()["nodes"]:
			var at = ui.adventure_ui.map_centers.get(n["id"])
			if at == null or run.is_hidden(n):
				continue
			var along = at.y if sky.up else at.x
			var inside = sky.bands.any(func(b): return (along - b["from"]) * (along - b["to"]) < 0)
			check(inside == DayNight.is_night(run, n), "%s stands in the right light" % n["id"])
		check((band["to"] - band["from"]) * band["step"] > 0, "dusk comes before dawn along the road")
	var chips = ui.screen_root.find_children("NightChip*", "Button", true, false)
	check(chips.any(func(c): return c.text.begins_with("DAWN IN ")), "the chip counts down to dawn: %s" % [chips.map(func(c): return c.text)])
	if ui.backdrop != null:
		ui.update_backdrop()
		check(ui.backdrop.night, "the painting is moonlit")
	# the stop's card and preview say what the dark means
	var n = run.node(got[1])
	check("more gold" in NightUI.stop_text(run, n), "the stop card tells the pay: " + NightUI.stop_text(run, n))
	ui.adventure_ui.open_stop_preview(got[1])
	check(ui.screen_root.find_child("NightCaption", true, false) != null, "the preview shows the night's effect")
	check(NightUI.stakes(run, n).size() == 1 and not NightUI.pay_stakes(run, n, Color.WHITE).is_empty(), "chips for the risk and the pay")
	# the battle knows, and the story remembers
	run.enter(got[1])
	ui.show_run()
	check(ui.battle_night != "" and ui.screen_root.find_child("NightChip", true, false) != null, "the battle bar says it is night")
	check(str(ui._run_intro(run.encounter_config()).get("night", {}).get("name", "")) != "", "and so does the entrance")
	completed = true

func test_the_light_changes_with_a_word():
	NightUI.last = {}
	var run = _run(11)
	run.state["night"]["from"] = 0
	run.state["night"]["day"] = 1
	run.state["position"] = ""
	check(NightUI.change(run) == "", "nothing is said when a run opens")
	var first = run.available_nodes()[0]
	run.state["completed"].append(first)
	run.state["position"] = first
	check(DayNight.now(run) and "Night falls" in NightUI.change(run), "nightfall is told")
	check(NightUI.change(run) == "", "once")
	run.state["night"]["from"] = 50
	check("Dawn" in NightUI.change(run), "and so is the dawn")
	check(NightUI.change(_run(12)) == "", "another run starts afresh")
	NightUI.last = {}
	completed = true

func test_camp_and_story():
	var got = _at_night("healer")
	var ui = got[0]
	ui.run.state["nexus"] = 5
	ui.run.enter(got[1])
	ui.show_run()
	var rest = ui.screen_root.find_child("HealButton", true, false)
	check(rest != null and "Sleep until dawn" in rest.text, "a camp at night offers sleep")
	var st = {"champion": CHAMP, "recap": {"battles": [{"name": "Tall Folk", "won": true, "rounds": 5}, {"name": "Moonstruck Pack", "won": true, "rounds": 6, "night": true}]}}
	var scenes = RunStory._from_battles(st, RunRecap.battles(st), db)
	var dark = scenes.filter(func(s): return s["k"] == "night")
	check(dark.size() == 1 and dark[0].get("at", 0) == 2, "the run's story has the night fight: %s" % [dark])
	completed = true
