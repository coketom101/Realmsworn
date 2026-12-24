extends "res://tests/suite.gd"
# Echoes (24 Dec 2026, src/adventure/echoes.gd): a deck you won with stands on a later road as an elite, with its
# cards, items, relic and best powers. Beating it pays one of those powers and lets it fade.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const SaveTransfer = preload("res://src/save/save_transfer.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const ADV = "base:adv_ashen_road"
const VEYRA = "base:champ_veyra"
const TAMSIN = "base:champ_tamsin"

# The first `n` universal powers an Echo can carry, commons first (sorted, so the test is stable).
func _powers(n) -> Array:
	var ids = db.powers.keys().filter(func(id): return not str(id).contains("^") and Echoes._carries(db.powers[id]))
	ids.sort_custom(func(a, b): return [Echoes._rank(db, a), a] < [Echoes._rank(db, b), b])
	return ids.slice(0, n)

# A run that has just been won.
func _won(champ = VEYRA, powers = [], adv = ADV) -> AdventureRun:
	var run = AdventureRun.new(db)
	run.start(adv, champ, 81)
	run.state["powers"].append_array(powers)
	run.state["stats"]["wins"] = 8
	run.state["status"] = "won"
	return run

func _echo(champ = VEYRA, powers = []) -> Dictionary:
	var run = _won(champ, powers)
	return Echoes.record({}, db, run.state, run.adventure(), 100)

# A run on the road with that Echo placed on it.
func _met(e, seed_value = 77, champ = VEYRA) -> AdventureRun:
	var run = AdventureRun.new(db)
	run.start(ADV, champ, seed_value)
	Echoes.place(run, e)
	return run

func _stop(run) -> Dictionary:
	var there = run.adventure()["nodes"].filter(func(n): return n.has("echo"))
	return there[0] if there.size() == 1 else {}

func _fight(run, stop, winner):
	run.state["node"] = stop
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1, "history": []}
	run.state["revives"] = 0
	run.finish_combat(winner, 12 if winner == 0 else 0)

func test_a_won_run_leaves_its_deck_behind():
	var powers = _powers(6)
	check(powers.size() == 6, "six powers to win with")
	var run = _won(VEYRA, powers)
	var item = db.items.keys().filter(func(id): return db.items[id].get("rarity", "") == "common" and db.items[id].get("applies_to", []).has("unit") and not db.items[id].has("half_of"))
	var profile = {}
	var e = Echoes.record(profile, db, run.state, run.adventure(), 100)
	check(profile["echoes"].size() == 1 and e["champion"] == VEYRA and e["name"] == "Veyra", "recorded: " + str(e.get("name", "")))
	check(Echoes._count(e["cards"]) == run.state["deck"].size(), "every card of the deck: %d of %d" % [Echoes._count(e["cards"]), run.state["deck"].size()])
	check(e["cards"].keys().all(func(id): return db.base_of(id) == id and db.cards.has(id)), "plain cards only, nothing derived")
	check(e["powers"].size() == Echoes.MAX_POWERS and e["powers"].all(func(id): return powers.has(id)), "its best powers: " + str(e["powers"]))
	check(e["road"] == "The Ashen Road" and Echoes.title(e) == "WON THE ASHEN ROAD", "it knows its road")
	# items: on the cards that wore them
	if not item.is_empty():
		var worn = _won()
		var card = db.champions[VEYRA]["card"]
		worn.state["deck"] = worn.state["deck"].map(func(id): return db.with_item(id, item[0]) if db.base_of(id) == card else id)
		var e2 = Echoes.record({}, db, worn.state, worn.adventure())
		check(e2["items"].any(func(p): return p["card"] == card and p["item"] == item[0]), "the champion keeps its item: " + str(item[0]))
	# a lost run, a short one and a guided one leave nothing
	run.state["status"] = "lost"
	check(Echoes.record(profile, db, run.state, run.adventure()).is_empty(), "a lost run leaves no Echo")
	run.state["status"] = "won"
	run.state["stats"]["wins"] = 1
	check(Echoes.record(profile, db, run.state, run.adventure()).is_empty(), "nor one of a single battle")
	run.state["stats"]["wins"] = 8
	run.state["guided"] = "x"
	check(Echoes.record(profile, db, run.state, run.adventure()).is_empty(), "nor the guided adventure")
	check(profile["echoes"].size() == 1, "still one")
	completed = true

func test_one_echo_for_each_champion():
	var profile = {}
	var run = _won()
	Echoes.record(profile, db, run.state, run.adventure(), 100)
	Echoes.record(profile, db, run.state, run.adventure(), 200)
	check(profile["echoes"].size() == 1 and profile["echoes"][0]["at"] == 200, "the newest win of a champion stays")
	profile["echoes"][0]["tier"] = 9
	check(Echoes.record(profile, db, run.state, run.adventure(), 300).is_empty() and profile["echoes"][0]["at"] == 200, "but never in place of one from a harder road")
	var champs = db.champions.keys().filter(func(id): return id != VEYRA and str(id).begins_with("base:"))
	for i in range(Echoes.MAX):
		var other = _won(champs[i])
		Echoes.record(profile, db, other.state, other.adventure(), 400 + i)
	check(profile["echoes"].size() == Echoes.MAX and not profile["echoes"].any(func(e): return e["champion"] == VEYRA), "at most %d, the oldest goes" % Echoes.MAX)
	completed = true

func test_old_wins_come_from_the_run_history():
	var deck = _won().state["deck"].map(func(id): return {"id": id, "n": 1, "new": false})
	var row = {"adventure": ADV, "champion": VEYRA, "status": "won", "time": 50, "stats": {"wins": 8}, "deck": deck, "relics": [], "powers": [{"id": _powers(1)[0]}]}
	var lost = row.duplicate(true)
	lost["status"] = "lost"
	lost["champion"] = TAMSIN
	var bare = row.duplicate(true)   # a run from before the history kept decks
	bare.erase("deck")
	var older = row.duplicate(true)
	older["time"] = 10
	var profile = {}
	Echoes.from_history(profile, db, [row, lost, bare, older])
	check(profile["echoes"].size() == 1 and profile["echoes"][0]["at"] == 50 and profile["echoes"][0]["powers"].size() == 1, "the newest won run with a deck: %d" % profile["echoes"].size())
	profile["echoes"].clear()
	Echoes.from_history(profile, db, [row])
	check(profile["echoes"].is_empty(), "only once: a beaten Echo never comes back from the history")
	completed = true

func test_it_stands_at_an_elite_stop_and_its_battle_builds():
	var e = _echo(TAMSIN, _powers(3))
	var run = _met(e)
	var n = _stop(run)
	check(not n.is_empty() and n["type"] == "elite" and n["name"] == "Echo of Tamsin", "an elite stop: " + str(n.get("name", "")))
	check(n["enemy"]["cards"].size() == Echoes._count(e["cards"]) and not n["enemy"].has("deck"), "with the whole deck")
	check(n["enemy"]["powers"] == Echoes.carried(run, e) and n["enemy"]["powers"].size() == 1, "and what it carries on an easy road: " + str(n["enemy"]["powers"]))
	for k in ["effect", "trial", "portent", "battlefield", "mission", "monster"]:
		check(str(n["enemy"].get(k, "")) == run.NO_EFFECT, "no other twist: " + k)
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1, "history": [], "heroics": true}
	var cfg = run.encounter_config()
	check(cfg["enemy"].get("ultimate", {}) == Heroics.ultimate_for(db.champions[TAMSIN]), "it has Tamsin's own Ultimate: " + str(cfg["enemy"].get("ultimate", {}).get("name", "")))
	n.erase("echo")   # the same stop without the mark: what the road gives any elite
	var plain = run.encounter_config()["enemy"].get("power_mult", {})
	n["echo"] = {"champion": TAMSIN, "name": "Tamsin", "road": "The Ashen Road", "at": 100, "powers": [], "wins": 0}
	for k in cfg["enemy"]["power_mult"]:
		check(is_equal_approx(cfg["enemy"]["power_mult"][k], float(plain.get(k, 1.0)) * Echoes.by_tier(run, Echoes.STRENGTH) / 100.0), "a finished deck gets less of the road's strength: " + k)
	var game = Combat.new(db, 4)
	game.setup(cfg)
	check(game.players.size() == 2 and game.players[1]["deck"].size() + game.players[1]["hand"].size() == n["enemy"]["cards"].size(), "the battle sets up with its deck")
	check(int(game.players[1]["nexus"]) > 0, "and a Nexus")
	# its place: never an opening stop, never the boss
	var opening = preload("res://src/adventure/foes.gd").opening_stops(run.adventure(), run.adventure()["nodes"])
	for seed_value in range(1, 25):
		var other = _stop(_met(e, seed_value))
		check(not other.is_empty() and other["type"] == "elite" and not opening.has(other["id"]) and not other.get("next", []).is_empty(), "seed %d: %s" % [seed_value, str(other.get("id", ""))])
	check(_stop(_met(e, 9))["id"] == _stop(_met(e, 9))["id"], "the same seed, the same stop")
	# the same foe on a harder road brings more
	var hard = db.adventures.keys().filter(func(id): return int(db.adventures[id].get("difficulty", 1)) >= 8 and str(id).begins_with("base:"))
	if not hard.is_empty():
		var night = AdventureRun.new(db)
		night.start(hard[0], VEYRA, 5)
		check(Echoes.carried(night, e).size() == 3, "three on a Nightmare")
	completed = true

func test_other_roaming_foes_leave_it_alone():
	var run = _met(_echo())
	var n = _stop(run)
	check(Grudges.candidate(run, n).is_empty(), "it keeps no grudge (it is your own deck)")
	check(Monsters.for_stop(run, n) == "", "no wild monster joins")
	check(not Echoes.spots(run).has(n["id"]), "one Echo a stop")
	completed = true

func test_beating_it_pays_one_of_its_powers():
	var powers = _powers(3)
	var profile = {}
	var old = _won(TAMSIN, powers)
	var e = Echoes.record(profile, db, old.state, old.adventure(), 100)
	var run = _met(e)
	var stop = _stop(run)["id"]
	_fight(run, stop, 0)
	check(run.state.get("echo_won", {}).get("champion", "") == TAMSIN, "the run remembers it")
	var seen = false
	for i in range(8):   # the elite's own rewards first, then its powers
		if run.state["status"] != "reward":
			break
		var r = run.state["offer"]
		if str(r.get("pool", "")) == Echoes.POOL:
			seen = true
			check(r["options"].size() >= 2 and r["options"].all(func(id): return powers.has(id)), "the powers it was won with (those you don't hold): " + str(r["options"]))
			run.choose_reward(0)
			check(powers.any(func(id): return run.state["powers"].has(id)), "one goes with you")
			continue
		run.choose_reward(0)
	check(seen, "an extra choice after the elite's reward")
	check(RunStory.KINDS.has("echo") and run.state.get("story", []).any(func(m): return str(m.get("k", "")) == "echo"), "a scene of the run's story")
	var told = Echoes.settle(profile, run.state, run.current_node())
	check(told == {"name": "Tamsin", "won": true} and profile["echoes"].is_empty(), "the Echo fades")
	check(Echoes.beaten_by(profile, VEYRA) == 1, "Veyra beat one")
	completed = true

func test_losing_to_it_makes_it_remember():
	var profile = {}
	var old = _won(TAMSIN)
	Echoes.record(profile, db, old.state, old.adventure(), 100)
	var run = _met(profile["echoes"][0])
	var stop = _stop(run)["id"]
	_fight(run, stop, 1)
	check(run.state["status"] == "lost" and not run.state.has("fell_to"), "lost, and no grudge foe comes of it")
	check(Echoes.settle(profile, run.state, run.node(stop)) == {"name": "Tamsin", "won": false}, "the end page can say so")
	check(profile["echoes"][0]["wins"] == 1, "it counts its win")
	var again = _stop(_met(profile["echoes"][0]))["echo"]
	check(Echoes.brief(db, again).contains("beaten you once"), Echoes.brief(db, again))
	check(Echoes.LINES["intro_again"].has(Echoes.line(db, again, "intro", VEYRA, 1).replace("Veyra", "{you}")), "and says so")
	completed = true

func test_when_an_echo_comes():
	var profile = {"echoes": [_echo(TAMSIN)]}
	var came = 0
	for seed_value in range(1, 61):
		profile["echo_wait"] = 0
		var run = AdventureRun.new(db)
		run.start(ADV, VEYRA, seed_value)
		if Echoes.at_start(profile, run) != "":
			came += 1
	check(came > 12 and came < 36, "about four runs in ten: %d of 60" % came)
	profile["echo_wait"] = Echoes.SURE_AFTER
	for seed_value in range(1, 6):
		var run = AdventureRun.new(db)
		run.start(ADV, VEYRA, seed_value)
		check(Echoes.at_start(profile, run) != "" and profile["echo_wait"] == 0, "surely after %d runs without" % Echoes.SURE_AFTER)
		profile["echo_wait"] = Echoes.SURE_AFTER
	var road = db.adventures[ADV]
	var tier = Echoes.Foes.tier_of(road)
	check(Echoes.fits({"tier": tier}, road) and not Echoes.fits({"tier": tier + 2}, road), "a Nightmare's deck never walks into an easy road")
	# a deck whose pack is gone stays away
	var gone = _echo(TAMSIN)
	gone["cards"] = {"nowhere:card": 30}
	check(not Echoes.playable(db, gone), "a deck that no longer loads")
	# never on the guided road, in a heist or a chained world
	for key in ["guided", "heist", "world"]:
		var run = AdventureRun.new(db)
		run.start(ADV, VEYRA, 3)
		run.state[key] = {"x": 1}
		check(Echoes.at_start(profile, run) == "", "none in a run with " + key)
	completed = true

func test_its_lines_and_words():
	var e = _stop(_met(_echo(TAMSIN, _powers(2))))["echo"]
	for moment in ["intro", "defeat", "win"]:
		for salt in range(6):
			for you in [VEYRA, TAMSIN]:
				var said = Echoes.line(db, e, moment, you, salt)
				check(said != "" and not said.contains("{"), "%s line: %s" % [moment, said])
	check(Echoes.brief(db, e).contains(db.powers[_powers(1)[0]]["name"]), "the preview names the powers to win: " + Echoes.brief(db, e))
	completed = true

func test_saves_carry_echoes():
	check(SaveTransfer.PROFILE_LISTS.has("echoes") and SaveTransfer.PROFILE_DICTS.has("echoes_beaten"), "checked on import")
	var e = _echo(TAMSIN, _powers(2))
	var back = JSON.parse_string(JSON.stringify(e))
	var run = _met(back)
	check(_stop(run)["enemy"]["cards"].size() == Echoes._count(e["cards"]), "an Echo read back from a save still fights (whole numbers come back as fractions)")
	completed = true

func test_main_keeps_and_brings_echoes():
	var ui = runner.make_adventure_ui()
	var keep_settings = ui.profile["settings"].duplicate(true)
	ui.profile.erase("echoes")
	ui.profile["settings"]["echoes"] = true
	ui.saves.delete_run(ui.PROFILE)
	check(SettingsModel.DEFAULTS["echoes"] == true and SettingsModel.TAB_KEYS["gameplay"].has("echoes"), "a gameplay setting, on by default")
	# tests and tools keep none unless they ask
	_win(ui, 81)
	check(ui.profile.get("echoes", []).is_empty(), "no Echo outside the real game")
	ui.echoes_live = true
	_win(ui, 82)
	check(ui.profile["echoes"].size() == 1, "the real game keeps it")
	# it comes back on the map, marked, in a later run
	ui.profile["echo_wait"] = Echoes.SURE_AFTER
	ui.start_adventure(ADV, VEYRA, 91)
	var n = _stop(ui.run)
	check(not n.is_empty(), "it came back")
	ui.adventure_ui.show_map()
	var b = ui.screen_root.find_children("Stop_" + str(n["id"]).validate_node_name(), "", true, false)[-1]   # the page just drawn (freed ones linger outside the tree)
	check(b != null and b.echo, "its map stop carries the Echo's mark")
	ui.adventure_ui.open_stop_preview(n["id"])
	var brief = ui.screen_root.find_child("StopEcho", true, false)
	check(brief != null and brief.text.begins_with("Echo:"), "the stop preview says whose deck it is")
	ui.adventure_ui.close_stop_preview()
	# beat it: the end page says so
	_fight(ui.run, n["id"], 0)
	ui.run.state["status"] = "won"
	ui._apply_run_result()
	var lines = ui.adventure_ui.result_lines(ui.run.state["result"], ui.run.state, false)
	check(lines.any(func(l): return str(l[0]).begins_with("ECHO")), "the end page tells it: " + str(lines.map(func(l): return l[0])))
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	# a new player meets none before the feature opens, but their wins are kept
	var keep = {"adventures": ui.profile["adventures"].duplicate(true), "unlock_ladder": ui.profile.get("unlock_ladder", "on")}
	ui.profile["adventures"]["won"] = 1
	ui.profile["unlock_ladder"] = "on"
	ui.profile["intro"] = {}
	ui.profile["echoes"] = [_echo()]
	ui.profile["echo_wait"] = Echoes.SURE_AFTER
	ui.start_adventure(ADV, VEYRA, 92)
	check(_stop(ui.run).is_empty(), "not for a new player yet")
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	# the setting turns it off
	ui.profile["intro"] = {"all": true}
	ui.profile.merge(keep, true)
	ui.profile["echo_wait"] = Echoes.SURE_AFTER
	ui.profile["settings"]["echoes"] = false
	ui.start_adventure(ADV, VEYRA, 93)
	check(_stop(ui.run).is_empty(), "the off switch")
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	for k in ["echoes", "echo_wait", "echoes_beaten"]:
		ui.profile.erase(k)
	ui.profile["settings"] = keep_settings
	ui.saves.save(ui.PROFILE, ui.profile)
	completed = true

func _win(ui, seed_value):
	ui.start_adventure(ADV, VEYRA, seed_value)
	ui.run.state["stats"]["wins"] = 8
	ui.run.state["status"] = "won"
	ui._apply_run_result()
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
