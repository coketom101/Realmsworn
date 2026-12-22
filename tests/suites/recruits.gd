extends "res://tests/suite.gd"
# Recruit your enemies (22 Dec 2026): src/adventure/recruits.gd, AdventureRun.recruit_elite, Combat._call_recruit and
# the choice page src/ui/recruit_screen.gd.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const BattleFreeze = preload("res://src/save/battle_freeze.gd")

const CHAMP = "base:champ_veyra"
const ADV = "base:adv_ashen_road"

# A run standing at an elite it is about to beat.
func _at_elite(on = true, database = null):
	var run = AdventureRun.new(db if database == null else database)
	run.start(ADV, CHAMP, 5)
	run.set_recruiting(on)
	var stop = null
	for n in run.adventure()["nodes"]:
		if n["type"] == "elite" and not n.has("secret") and not n.get("next", []).is_empty():
			stop = n
			break
	run.state["node"] = stop["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1, "history": []}
	return run

func test_every_elite_has_a_captain_and_a_power_it_can_carry():
	var stops = []
	for a in db.adventures:
		for n in db.adventures[a].get("nodes", []):
			if n["type"] == "elite":
				stops.append([a + " " + n["id"], n["enemy"]])
	for f in db.foes:
		if db.foes[f].get("stops", ["elite"]).has("elite"):
			stops.append([f, db.foes[f]])
	check(stops.size() > 50, "elites to look at (%d)" % stops.size())
	for s in stops:
		var unit = Recruits.captain(db, s[1])
		var pid = Recruits.power_of(db, {}, s[1])
		check(unit != "" and not db.cards.get(unit, {}).get("champion", false), "%s has a captain" % s[0])
		check(pid != "", "%s has a power its captain can carry" % s[0])
		if unit == "" or pid == "":
			continue
		for rank in Recruits.RANKS:
			var id = db.with_item(unit, pid + "^" + rank)
			check(id != "" and db.cards[id]["abilities"].size() == db.cards[unit].get("abilities", []).size() + db.powers[pid]["abilities"].size(),
				"%s: the captain carries the power (%s)" % [s[0], rank])
	completed = true

func test_the_captain_is_bigger_cheaper_and_says_its_power():
	var unit = "base:troll"
	var pid = "base:elite_shield_wall"
	var c = db.cards[unit]
	for rank in Recruits.RANKS:
		var r = Recruits.RANKS[rank]
		var e = db.cards[db.with_item(unit, pid + "^" + rank)]
		check(e["power"] == c["power"] + r["stats"] and e["health"] == c["health"] + r["stats"] and e["cost"] == max(0, c["cost"] - r["cost"]), "%s stats and cost" % rank)
		check(str(e["name"]).begins_with("Elite ") and str(e["text"]).ends_with("Round Start: Grant your weakest ally +0|+2 this round."), "its face names it and its rule: " + str(e["text"]))
		check(Prestige.tier_of(pid + "^" + rank) == 0, "%s is no prestige tier" % rank)
	check(Recruits.rank_for(1) == "recruit" and Recruits.rank_for(4) == "recruit_veteran" and Recruits.rank_for(13) == "recruit_warlord", "ranks follow the road's difficulty")
	var item = pid + "^recruit"
	check(db.free_item(item) and db.counted_items(db.with_item(unit, item)).is_empty(), "the power takes none of the card's item places")
	check(not Recruits.is_recruit("base:x^2") and not Recruits.is_recruit("base:x") and db.with_item(unit, "base:nothing^recruit") == "", "other ids are not recruits")
	var game_start = Recruits.build(db, "base:foe_mountain_born^recruit")
	check(game_start["abilities"][0]["trigger"] == "on_summon" and str(game_start["text"]).contains("When summoned: Gain 2 mana gems"), "Game Start becomes the captain's arrival")
	completed = true

func test_beating_an_elite_offers_loot_or_recruit():
	var run = _at_elite()
	var gold = int(run.state["gold"])
	run.finish_combat(0, 20)
	var offer = run.state["offer"]
	var r = Recruits.offered(run)
	check(run.state["status"] == "reward" and not r.is_empty() and not offer["options"].is_empty(), "the loot and the recruit stand side by side")
	check(int(run.state["gold"]) > gold, "the gold is paid either way")
	var powers = run.state["powers"].duplicate()
	var deck = run.state["deck"].size()
	check(run.recruit_elite(), "the elite joins")
	check(run.state["deck"].size() == deck + 1 and run.state["deck"].count(r["card"]) == 1, "as one card")
	check(run.state["powers"] == powers, "and its loot is given up")
	check(run.state["recruits"].size() == 1 and int(run.state["stats"]["recruited"]) == 1 and float(run.state["stats"].get("power_offers", 0)) > 0.0, "the run remembers it, and the power offer counts as met")
	check(run.state["status"] == "map" or str(run.state["offer"].get("pool", "")) == "oaths", "the stop goes on after it")
	check(not run.recruit_elite(), "only once")
	# loot instead
	var other = _at_elite()
	other.finish_combat(0, 20)
	other.leave_recruit()
	check(Recruits.offered(other).is_empty() and other.state["status"] == "reward", "taking the loot leaves the usual choice")
	other.choose_reward(0)
	check(other.state["powers"].size() == powers.size() + 1 and not other.state.has("recruits"), "with its power")
	completed = true

func test_no_recruit_when_off_or_not_an_elite():
	var off = _at_elite(false)
	off.finish_combat(0, 20)
	check(Recruits.offered(off).is_empty() and off.state["status"] == "reward", "off: only loot")
	var guided = _at_elite()
	guided.state["guided"] = true
	check(Recruits.of_stop(guided, guided.current_node()).is_empty(), "never in the guided adventure")
	var run = _at_elite()
	for n in run.adventure()["nodes"]:
		if n["type"] in ["encounter", "boss"]:
			check(Recruits.of_stop(run, n).is_empty(), "%s cannot be recruited" % n["type"])
	var hunter = run.current_node().duplicate(true)
	hunter["hunter"] = true
	check(Recruits.of_stop(run, hunter).is_empty(), "the Hunter never joins")
	completed = true

func test_the_same_loot_is_offered_with_and_without_it():
	var a = _at_elite(true)
	var b = _at_elite(false)
	a.finish_combat(0, 20)
	b.finish_combat(0, 20)
	check(a.state["offer"]["options"] == b.state["offer"]["options"] and a.state["rng"] == b.state["rng"], "the run's rolls stay as they were")
	completed = true

func test_a_grudge_foe_brings_back_the_power_it_took():
	var n = {"grudge": {"stolen": ["base:elite_undertow", "base:elite_star_ward"]}}
	check(Recruits.power_of(db, n, {"powers": ["base:elite_shield_wall"]}) == "base:elite_star_ward", "the last power it took")
	check(Recruits.power_of(db, {}, {"powers": []}) == Recruits.PLAIN, "an elite without a power teaches the plain one")
	check(Recruits.power_of(db, {"grudge": {"stolen": []}}, {"powers": ["base:elite_shield_wall"]}) == "base:elite_shield_wall", "its own when it holds none")
	completed = true

func test_a_recruit_survives_a_save_and_never_spreads():
	var run = _at_elite()
	run.finish_combat(0, 20)
	var r = Recruits.offered(run)
	var closed = CardDB.new()
	closed.load_pack("res://content/base")
	var reopened = AdventureRun.new(closed, JSON.parse_string(JSON.stringify(run.state)))
	check(Recruits.offered(reopened).get("card", "") == r["card"] and closed.cards.has(r["card"]), "a game closed on the choice opens on it again")
	run._add_card(r["unit"])
	run.recruit_elite()
	run._add_card(r["unit"])
	check(run.state["deck"].filter(func(id): return Recruits.is_recruit_card(id)).size() == 1, "plain copies stay plain")
	var fresh = CardDB.new()
	fresh.load_pack("res://content/base")
	var saved = JSON.parse_string(JSON.stringify(run.state))
	var back = AdventureRun.new(fresh, saved)
	var id = back.state["deck"].filter(func(x): return Recruits.is_recruit_card(x))
	check(id.size() == 1 and fresh.cards.has(id[0]), "a loaded run rebuilds its recruit")
	var kept = BattleFreeze.reach(db, {"cards": [r["card"]]})
	check(kept.get("cards", {}).has(r["unit"]) and kept.get("powers", {}).has(r["power"]), "a kept battle keeps the unit and its power")
	completed = true

func test_in_battle_it_answers_the_call_and_its_power_works():
	var id = db.with_item("base:troll", "base:foe_drill_sergeant^recruit")
	var filler = []
	for i in range(30):
		filler.append("base:bolt")
	var g = make_game()
	var pl = g.players[0]
	pl["hand"] = []
	pl["deck"] = filler + [id]
	g.round_num = Recruits_call() - 2
	g._start_round()
	check(not pl["hand"].has(id), "not before its round")
	g._start_round()
	check(pl["hand"].has(id), "drawn at Round 3 when none has shown up")
	var u = g.summon(0, id)
	var before = pl["board"].size()
	g._start_round()
	check(pl["board"].size() == before + 1, "the elite's Round Start now works for you")
	u["damage"] = 99
	g._check_deaths()
	before = pl["board"].size()
	g._start_round()
	check(pl["board"].size() == before, "and stops when it falls")
	completed = true

func Recruits_call():
	return runner.Combat.RECRUIT_CALL_ROUND

func test_the_choice_page_and_what_its_buttons_do():
	var ui = runner.make_adventure_ui()
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	check(not ui.recruits_on(), "off outside the real game")
	ui.recruits_live = true
	check(ui.recruits_on(), "on in the real game")
	ui.start_adventure(ADV, CHAMP, 42)
	check(bool(ui.run.state["recruiting"]), "a new run asks for it")
	ui.profile["settings"]["recruit_elites"] = false
	check(not ui.recruits_on(), "the setting turns it off")
	ui.profile["settings"].erase("recruit_elites")
	for pick in ["RecruitElite", "TakeLoot"]:
		ui.run = _at_elite(true, ui.db)
		ui.run.finish_combat(0, 20)
		var deck = ui.run.state["deck"].size()
		var r = Recruits.offered(ui.run)
		ui.show_run()
		var page = ui.screen_root
		var rows = page.find_child("LootSide", true, false).find_children("LootRow*", "", true, false)
		check(page.find_child("RecruitSide", true, false) != null and page.find_child("RecruitCard", true, false) != null, "the captain's card is shown")
		check(page.find_child("LootSide", true, false) != null and rows.size() >= 1, "beside the loot it guarded")
		page.find_child(pick, true, false).pressed.emit()
		if pick == "RecruitElite":
			check(ui.run.state["deck"].has(r["card"]) and ui.run.state["deck"].size() == deck + 1, "RECRUIT adds it")
		else:
			check(ui.run.state["deck"].size() == deck and ui.screen_root.find_child("RewardSelect", true, false) != null, "TAKE THE LOOT opens the reward page")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_the_stop_preview_names_who_could_join():
	var AdventureFeel = load("res://src/ui/adventure_feel.gd")
	var run = _at_elite()
	var name = db.cards[Recruits.of_stop(run, run.current_node())["card"]]["name"]
	check(AdventureFeel.stakes(run, run.current_node()).any(func(s): return s[1] == "or recruit " + name), "the elite's stakes name its captain")
	run.set_recruiting(false)
	check(not AdventureFeel.stakes(run, run.current_node()).any(func(s): return str(s[1]).begins_with("or recruit")), "not when it is off")
	completed = true

func test_a_recruit_speaks_when_played():
	var ui = make_ui(5)
	var id = ui.db.with_item("base:troll", "base:elite_shield_wall^recruit")
	ui._hero_speech(0)
	ui.game.fx.append({"t": "play", "p": ui.ME, "card": id, "type": "unit"})
	ui._hero_speech(0)
	check(Recruits.CALLS.has(str(ui.hero_bubble.get("text", ""))) and str(ui.hero_bubble["who"]).begins_with("Elite "), "it says a line under its own name")
	ui.free()
	completed = true
