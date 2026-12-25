extends "res://tests/suite.gd"
# Team Ultimates (src/engine/team_ult.gd, assets/heroics/team_ultimates.json): two of your champions stand together,
# both charged, and combine for one huge move.
const Heroics = preload("res://src/engine/heroics.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

const LEAD = "base:champ_veyra"

func champ_of(style, but = ""):
	for id in db.champions:
		if Heroics.style_of(db.champions[id]) == style and id != but and id != LEAD:
			return db.champions[id]
	return {}

# A battle of `lead` with `partner` in the deck, both on the board when `stand`, nobody charged.
func battle(lead, partner, side = 0, stand = true):
	var deck = [lead["card"], partner["card"]]
	for i in range(28):
		deck.append("base:recruit")
	var gm = Combat.new(db, 7)
	var cfg = {"rules": Combat.RULES, "player": {"cards": deck.duplicate()}, "enemy": {"cards": deck.duplicate()}}
	cfg[["player", "enemy"][side]].merge({"ultimate": Heroics.ultimate_for(lead), "team": TeamUlt.config(db, lead, deck)})
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	if stand:
		runner.put(gm, side, lead["card"])
		runner.put(gm, side, partner["card"])
	gm.priority = side
	gm.fx.clear()
	return gm

func charge(gm, side = 0):
	gm.players[side]["ult"]["points"] = gm.players[side]["ult"]["need"]
	TeamUlt.fill(gm, side)

func kind(champ):
	return db.champion_kind(champ["card"])

func test_every_pair_of_playstyles_has_a_move_of_its_own():
	var styles = Heroics.data()["cores"].keys()
	var seen = {}
	var texts = {}
	for i in range(styles.size()):
		for j in range(i, styles.size()):
			var m = TeamUlt.style_move(styles[i], styles[j])
			check(not m.is_empty() and m == TeamUlt.style_move(styles[j], styles[i]), "%s with %s, either way round" % [styles[i], styles[j]])
			seen[m.get("id", "")] = true
			texts[m.get("text", "")] = true
			check(TeamUlt.move_by_id(m.get("id", "")) == m and str(m["text"]).length() <= 100, "%s is found and short" % m["name"])
			for e in m["effects"]:
				check(Vocab.OPS.has(e["op"]) and (not e.has("target") or Vocab.TARGETS.has(e["target"])), "%s: known words" % m["name"])
				check(not e.has("keyword") or db.keywords.has(e["keyword"]) or db.keywords.has("base:" + e["keyword"]), "%s: keyword %s" % [m["name"], e.get("keyword", "")])
			check(m["effects"].any(func(e): return e["op"] == "rally") == str(m["text"]).contains("Rally"), "%s says when it Rallies" % m["name"])
	check(seen.size() == TeamUlt.data()["moves"].size() and texts.size() == seen.size(), "21 different ones, none that no pair makes")
	completed = true

func test_every_move_goes_off_from_every_region():
	for m in TeamUlt.data()["moves"]:
		var a = db.champions["base:champ_kael"]
		var b = db.champions["base:champ_tamsin"]
		var own = [a["playstyle"], b["playstyle"]]
		a["playstyle"] = m["styles"][0]
		b["playstyle"] = m["styles"][1]
		var gm = battle(a, b)
		a["playstyle"] = own[0]
		b["playstyle"] = own[1]
		for i in range(3):
			runner.put(gm, 1, "base:recruit")
		charge(gm)
		check(gm.can_ultimate(0, kind(b)), "%s is ready" % m["name"])
		check(gm.apply({"type": "ultimate", "player": 0, "with": kind(b)}) and gm.error == "", "%s goes off: %s" % [m["name"], gm.error])
		check(gm.players[0]["counters"].get("team_ultimates", 0) == 1 and gm.players[0]["counters"].get("ultimates", 0) == 1, "it counts as an Ultimate too")
	var lead = db.champions[LEAD].duplicate()
	var mate = champ_of("control").duplicate()
	for region in Heroics.data()["twists"]:
		mate["region"] = region
		var move = TeamUlt.move_for(db, lead, mate)
		check(move["text"].contains(Heroics.data()["twists"][region]["text"]) or region == lead["region"], "%s adds its twist" % region)
	completed = true

func test_who_can_team_up():
	var lead = db.champions[LEAD]
	var mate = champ_of("control")
	check(TeamUlt.config(db, lead, [lead["card"], lead["card"], "base:recruit"]).is_empty(), "nobody alone")
	var t = TeamUlt.config(db, lead, [lead["card"], mate["card"], mate["card"]])
	check(t["partners"].keys() == [kind(mate)] and t["lead"] == kind(lead), "one entry however many copies")
	var a = t["partners"][kind(mate)]
	check(int(a["need"]) < int(Heroics.data()["need"]) and a["charge"].has("spell_cast"), "it charges its own way, sooner")
	# A named duo calls it by its own name; upgrades of the run's Ultimate come along.
	var duo = db.duos["base:duo_blood_rivals"]["champions"]
	check(TeamUlt.move_for(db, db.champions[duo[0]], db.champions[duo[1]])["name"] == "Blood Rivals", "a named duo")
	var up = Heroics.UPGRADE_KEY + Heroics.data()["upgrades"]["any"][0]["id"]
	check(TeamUlt.move_for(db, lead, mate, [up])["text"].contains(Heroics.upgrade(up)["name"]), "the upgrade is in it")
	# Two of the same land get the kin bonus instead of the same twist twice.
	var same = mate.duplicate()
	same["region"] = lead["region"]
	var move = TeamUlt.move_for(db, lead, same)
	check(move["text"].contains("Same land") and move["text"].count(Heroics.data()["twists"][lead["region"]]["text"]) == 1, "kin")
	check(move["effects"].slice(0, -1).all(func(e): return e["op"] != "rally"), "a Rally comes last")
	completed = true

func test_a_partner_charges_only_on_the_board():
	var mate = champ_of("control")
	var gm = battle(db.champions[LEAD], mate, 0, false)
	var a = gm.players[0]["team"]["partners"][kind(mate)]
	gm._broadcast(0, "spell_cast", {})
	check(a["points"] == 0, "not from the deck")
	var u = runner.put(gm, 0, mate["card"])
	gm._broadcast(0, "spell_cast", {})
	var one = a["points"]
	check(one > 0, "on the board it does")
	gm.recall(u)
	gm._broadcast(0, "spell_cast", {})
	check(a["points"] == one, "off the board it keeps what it has")
	runner.put(gm, 0, mate["card"])
	gm.fx.clear()
	for i in range(30):
		gm._broadcast(0, "spell_cast", {})
	check(a["points"] == a["need"] and gm.fx.filter(func(e): return e["t"] == "partner_ready").size() == 1, "full once, never more")
	completed = true

func test_it_needs_both_champions_and_both_charges():
	var lead = db.champions[LEAD]
	var mate = champ_of("control")
	var gm = battle(lead, mate)
	var act = {"type": "ultimate", "player": 0, "with": kind(mate)}
	check(not gm.apply(act), "nobody is charged")
	gm.players[0]["ult"]["points"] = 100
	check(not gm.can_ultimate(0, kind(mate)) and gm.can_ultimate(0), "the partner is not: the plain one works")
	charge(gm)
	check(gm.legal_actions(0).has(act) and gm.legal_actions(0).has({"type": "ultimate", "player": 0}), "both are listed")
	check(not gm.can_ultimate(0, "base:nobody"), "nobody else")
	var here = TeamUlt.on_board(gm, 0, kind(mate))
	gm.recall(here)
	check(not gm.can_ultimate(0, kind(mate)), "the partner has to stand")
	runner.put(gm, 0, mate["card"])
	gm.fx.clear()
	check(gm.apply(act), "it goes off")
	var fx = gm.fx.filter(func(e): return e["t"] == "ultimate")
	check(fx.size() == 1 and fx[0]["with"] == mate["card"] and fx[0]["card"] == lead["card"] and fx[0]["pair"].size() == 2, "both are named for the animation")
	check(gm.players[0]["ult"]["used"] and not gm.can_ultimate(0) and not gm.can_ultimate(0, kind(mate)), "it spends the Ultimate")
	gm._broadcast(0, "spell_cast", {})
	check(gm.players[0]["team"]["partners"][kind(mate)]["points"] == 0, "no charging for nothing")
	completed = true

func test_both_strike():
	var a = champ_of("aggro")
	var b = champ_of("aggro", a["id"])
	var gm = battle(a, b)
	var pair = [TeamUlt.on_board(gm, 0, kind(a)), TeamUlt.on_board(gm, 0, kind(b))]
	pair[0]["power"] = 3
	pair[1]["power"] = 4
	for u in pair:
		u["keywords"] = []
	var was = gm.players[1]["nexus"]
	var foe = runner.put(gm, 1, "base:recruit")
	Combat.Effects.run_list(gm, [{"op": "strike_together", "target": "enemy_nexus"}], {"player": 0, "source": -1, "team": [pair[0]["uid"], pair[1]["uid"]]})
	check(gm.players[1]["nexus"] == was - gm.power_of(pair[0]) - gm.power_of(pair[1]), "the Nexus takes both blows: %d" % gm.players[1]["nexus"])
	check(gm.players[0]["counters"].get("nexus_strikes", 0) == 2, "they are real strikes")
	foe["health"] = 20
	foe["damage"] = 0
	var hurt = pair[0]["damage"]
	Combat.Effects.run_list(gm, [{"op": "strike_together", "target": "all_enemies"}], {"player": 0, "source": -1, "team": [pair[0]["uid"], pair[1]["uid"]]})
	check(foe["damage"] == gm.power_of(pair[0]) + gm.power_of(pair[1]) and pair[0]["damage"] == hurt, "a unit takes both and does not strike back")
	completed = true

func test_replays_and_copies():
	var lead = db.champions[LEAD]
	var mate = champ_of("control")
	var gm = battle(lead, mate)
	charge(gm)
	var copy = gm.clone()
	check(copy.apply({"type": "ultimate", "player": 0, "with": kind(mate)}) and gm.can_ultimate(0, kind(mate)), "a look-ahead copy has its own charges")
	var plain = Combat.new(db, 7)
	plain.setup({"rules": Combat.RULES, "player": {"cards": [lead["card"], mate["card"]], "ultimate": Heroics.ultimate_for(lead)}, "enemy": {"cards": ["base:recruit"]}})
	check(not plain.players[0].has("team"), "a battle saved before them has none")
	completed = true

func test_a_last_stand_fills_both():
	var lead = db.champions[LEAD]
	var mate = champ_of("control")
	var gm = battle(lead, mate)
	gm.players[0]["stand"] = {"might": 1.5}
	gm.players[0]["ult"]["used"] = true
	Combat.LastStand.begin(gm, 0)
	check(gm.can_ultimate(0, kind(mate)) or gm.priority != 0, "they may go down swinging together")
	check(TeamUlt.ready(gm, 0) == [kind(mate)], "both are charged")
	completed = true

func test_the_ai_uses_it():
	var lead = champ_of("control")
	var mate = champ_of("midrange")
	for level in ["easy", "normal", "hard"]:
		var gm = battle(lead, mate, 1)
		gm.players[1]["attack_token"] = false
		for i in range(4):
			var u = runner.put(gm, 0, "base:recruit")
			u["power"] = 6
			u["health"] = 6
		charge(gm, 1)
		var ai = AIPlayer.new("control", level)
		var a = {}
		for i in range(6):   # the easy AI lets a turn slip now and then
			gm.round_num += 1
			a = ai.choose(gm, 1)
			if a["type"] == "ultimate":
				break
		check(a["type"] == "ultimate" and a.get("with", "") == kind(mate), "%s: both together against a full board, got %s" % [level, str(a)])
	# Nearly there: the plain one waits, unless its Nexus is in danger.
	var gm = battle(lead, mate, 1)
	gm.players[1]["attack_token"] = false
	for i in range(3):
		runner.put(gm, 0, "base:recruit")["power"] = 6
	charge(gm, 1)
	gm.players[1]["team"]["partners"][kind(mate)]["points"] -= 5
	check(AIPlayer.new("control", "normal").choose(gm, 1)["type"] != "ultimate", "it waits for the partner")
	gm.players[1]["nexus"] = 4
	check(AIPlayer.new("control", "normal").choose(gm, 1)["type"] == "ultimate", "not when it is about to fall")
	completed = true

func test_who_gets_them_in_an_adventure():
	var run = AdventureRun.new(db)
	run.start(runner.ADV, LEAD, 5)
	run.state["status"] = "combat"
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			run.state["node"] = n["id"]
			break
	run.state["combat"] = {"seed": 1, "history": [], "heroics": true, "team": true}
	check(not run.encounter_config()["player"].has("team"), "nobody to team up with yet")
	var mate = champ_of("control")
	run.state["deck"].append(mate["card"])
	var cfg = run.encounter_config()
	check(cfg["player"]["team"]["partners"].has(kind(mate)) and not cfg["enemy"].has("team"), "a support champion can")
	run.state["combat"].erase("team")
	check(not run.encounter_config()["player"].has("team"), "a battle that did not freeze them on has none")
	completed = true

func test_the_switch():
	var ui = make_ui(3)
	ui.heroics_live = true
	check(not ui.team_on(), "off in tests and tools")
	ui.team_live = true
	check(ui.team_on() == ui.feature_open("team_ults"), "on once it is open")
	ui.profile["settings"]["team_ultimates"] = false
	check(not ui.team_on(), "its own switch")
	ui.profile["settings"]["team_ultimates"] = true
	ui.profile["settings"]["heroics"] = false
	check(not ui.team_on(), "none without Ultimates")
	completed = true
