extends RefCounted
# Screenshot scenarios of playing as the bosses (screen_scenarios.gd sends every "lair_..." here):
# lair_list, lair_page (lair_page_turned), lair_hero, lair_home, lair_last, lair_battle (_ready, _panel, _bluff, _stopped, _half),
# lair_spoils, lair_upgrade, lair_won, lair_lost. "@<boss id>" after the name picks another boss than the Iron Warden.
const Lairs = preload("res://src/adventure/lairs.gd")
const LairRun = preload("res://src/adventure/lair_run.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
var ui

func _init(main_ui):
	ui = main_ui

func shot(asked: String):
	var scenario = asked.get_slice("@", 0)
	var boss = asked.get_slice("@", 1) if "@" in asked else "iron_warden"
	ui.bosses_live = true
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.profile["settings"]["effects"] = "off"
	ui.saves.delete_run(ui.PROFILE)
	ui.profile.erase("lairs")
	for b in Lairs.all().slice(0, 7) + [Lairs.boss(boss)]:   # seven of the ten beaten
		var c = "base:champ_veyra"
		if not ui.profile["champions"].has(c):
			ui.profile["champions"][c] = {}
		if not ui.profile["champions"][c].has("adventures"):
			ui.profile["champions"][c]["adventures"] = {}
		ui.profile["champions"][c]["adventures"][b["unlock"][0]] = {"won": 1, "lost": 0}
	ui.profile["lairs"] = {boss: {"stars": [3, 2, 1], "set": 1, "dread": 5, "runs": 4, "won": 1, "best": 6, "rank": 2},
		"bramble_warden": {"stars": [1, 1, 1], "set": 1, "dread": 3, "runs": 2, "won": 0, "best": 3, "rank": 1}}
	match scenario:
		"lair_list":
			ui.lair_ui().show_list()
			return
		"lair_page", "lair_page_turned":
			ui.lair_ui().turned = scenario == "lair_page_turned"
			ui.lair_ui().show_boss(boss)
			return
	ui.start_lair(boss, 1, 3 if scenario == "lair_last" else 1, 7)   # a later siege: its number stands on the bar too
	if scenario == "lair_hero":
		return
	if scenario == "lair_home":   # the home screen while a lair waits
		ui.get_tree().create_timer(0.4).timeout.connect(func():
			ui.lair_ui().show_run()
			ui.screen_root.find_child("LairHome", true, false).pressed.emit())
		return
	if scenario.begins_with("lair_battle"):
		_battle(scenario)
		return
	var fights = {"lair_spoils": 1, "lair_upgrade": 2, "lair_last": 5, "lair_won": 6, "lair_lost": 3}[scenario]
	for i in range(fights):
		LairRun.face(ui.run)
		ui.run.state["combat"]["how"] = ["swarm", "big", "schemes", "spells", "fast", "big"][i]
		ui.run.state["combat"]["rounds"] = 6
		ui.run.finish_combat(0, 41 - i * 3, {}, 0)
		if i == fights - 1 and scenario == "lair_spoils":
			break
		LairRun.spoils(ui.run, "corrupt" if i % 2 == 0 else "feast")
		if i == fights - 1 and scenario == "lair_upgrade":
			break
		if ui.run.state["status"] == "map":
			LairRun.take(ui.run, ui.run.state["lair"]["options"][0])
	if scenario == "lair_lost":
		LairRun.face(ui.run)
		ui.run.finish_combat(1, 0, {}, 0)
	ui.show_run()

func _battle(scenario):
	LairRun.face(ui.run)
	ui.show_run()
	ui.intro = {}
	for p in range(2):
		ui.game.apply({"type": "mulligan", "player": p, "indices": []})
	for id in ["base:shieldwall_veteran", "base:oathkeeper_knight", "base:lance_charge"]:
		if ui.db.cards[id]["type"] == "unit":
			ui.game.summon(ui.ME, id)
	for id in ["base:recruit", "base:oath_lancer"]:
		ui.game.summon(ui.FOE, id)
	ui.game.events.clear()
	ui.game.round_num = 3
	for p in range(2):
		ui.game.players[p]["max_mana"] = 5
		ui.game.players[p]["mana"] = 5
	ui.game.priority = ui.ME
	if scenario in ["lair_battle_coming", "lair_battle_bluff", "lair_battle_stopped", "lair_battle_half"]:
		EnemyPlans.announce_own(ui.game, ui.ME, "lock_the_gates" if ui.run.state["lair"]["boss"] == "iron_warden" else EnemyPlans.own_options(ui.game, ui.ME)[0])
	if scenario == "lair_battle_stopped":
		EnemyPlans._stop(ui.game, ui.ME)
	if scenario == "lair_battle_half":
		ui.game.players[ui.ME]["nexus"] = 20
		ui.game.players[ui.ME]["half_fired"] = true
	ui.fx_seen = ui.game.fx.size()
	ui._refresh()
	if scenario in ["lair_battle_panel", "lair_battle_bluff"]:
		var open = ui._screen_part().open_schemes
		if ui.is_inside_tree():
			ui.get_tree().create_timer(0.3).timeout.connect(open)   # (the first frames fit the page to the window and redraw it)
		else:
			open.call()
