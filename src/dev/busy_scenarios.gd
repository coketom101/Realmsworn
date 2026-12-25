extends RefCounted
# Dev-tool scenarios with everything switched on at once ("busy_*", clean-up pass 2026-12-23): the other scenarios show
# one feature each, so nobody saw how a page looks when all of them meet. A long 5-star road late in a run, by day or by
# night, with the Hunter or the rival on it, tracks, a grudge, a giant, fallen land, Portents, trials and missions; its
# stops' panels; and a battle that holds everything a battle can. `ui` is the running main.gd.
#   busy_map, busy_map_night, busy_map_rival, busy_preview, busy_popup, busy_shop, busy_reward, busy_camp,
#   busy_battle (a common road battle), busy_attack (lining up your attack), busy_boss (the worst case), busy_giant
const Main = preload("res://src/ui/main.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const Monster = preload("res://src/engine/monster.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const SCENARIOS = ["busy_map", "busy_map_night", "busy_map_rival", "busy_preview", "busy_popup", "busy_shop", "busy_reward", "busy_camp", "busy_battle", "busy_attack", "busy_boss", "busy_giant"]
# Everything the real game turns on for a run (main.<name>, null = only the real game).
const LIVE = ["portents_live", "ground_live", "missions_live", "monsters_live", "gilded_live", "giants_live", "night_live", "rival_live", "hunt_live",
	"recruits_live", "risk_live", "bounties_live", "grudges_live", "echoes_live", "dark_live", "plans_live", "heroics_live", "last_stand_live", "tide_live", "bonds_live", "seasons_live", "stories_live", "fog_live", "personal_goals_live"]

var ui

func _init(host):
	ui = host

func shot(scenario):
	for key in LIVE:
		ui.set(key, true)
	ui.profile["settings"]["effects"] = "off"
	ui.profile["settings"]["enemy_pace"] = "instant"
	_road("rival" if scenario == "busy_map_rival" else "hunter", scenario in ["busy_map_night", "busy_boss", "busy_battle"])
	var run = ui.run
	var open = run.available_nodes()
	var fights = open.filter(func(id): return run.node(id).has("enemy"))
	match scenario:
		"busy_map", "busy_map_night", "busy_map_rival":
			ui.show_run()
		"busy_preview":
			ui.show_run()
			if not fights.is_empty():
				ui.adventure_ui.open_stop_preview(fights[0])
		"busy_popup":
			ui.show_run()
			var quiet = open.filter(func(id): return not run.node(id).has("enemy"))
			if not quiet.is_empty():
				ui.adventure_ui.open_stop_popup(quiet[0])
		"busy_shop":
			run.state["status"] = "shop"
			run.state["offer"] = run._make_shop({"cards": 4, "powers": 2, "items": 1, "upgrades": 1})
			ui.show_run()
		"busy_reward":
			run.state["node"] = fights[0] if not fights.is_empty() else run.state["node"]
			run._grant({"choose": "card", "count": 4})
			run.set_risk(true)
			run.state["offer"]["risk"] = true   # (RISK IT stands beside the other buttons)
			ui.show_run()
		"busy_camp":
			for n in run.adventure()["nodes"]:
				if n["type"] == "healer":
					run.state["node"] = n["id"]
			run.state["status"] = "healer"
			run.state["nexus"] = int(run.state["max_nexus"]) / 2
			ui.show_run()
		_:
			_battle(scenario, fights)

# A road late in a run: many stops behind you, a full purse and a long list of powers, someone on your heels.
func _road(chaser, night):
	ui.saves.delete_run(ui.PROFILE)
	var P = ui.profile
	P["sandbox"] = true   # (every adventure open, every feature introduced)
	P["adventures"]["won"] = 9
	P["bounties"] = {"seed": 11, "board": ["redmaw", "rimeantler", "old_grist"], "tracking": "redmaw"}
	P["grudges"] = []
	P.erase("road_extras")   # the last shot's chaser may come again
	ui.rival_live = chaser == "rival"
	ui.hunt_live = chaser == "hunter"
	ui.start_adventure("base:adv_crown_of_ash", "base:champ_veyra", 91)
	P["sandbox"] = false
	var run = ui.run
	var s = run.state
	Main.PersonalGoals.take(run, Main.PersonalGoals.offers(run)[0])
	for steps in range(24):   # walked: the shortest way, every fight won
		var open = run.available_nodes().filter(func(id): return not run.node(id).has("secret"))
		if open.is_empty():
			break
		var dark = Main.AdventureRun.DayNight.is_night(run, run.node(open[0]))
		if steps >= 5 and dark == night and open.any(func(id): return run.node(id).has("enemy")):
			break
		_stop(open[0])
	s["gold"] = 1285
	s["rerolls"] = 3
	s["revives"] = 2
	s["regen"] = 3
	s["max_nexus"] = max(48, int(s["max_nexus"]))
	s["nexus"] = int(int(s["max_nexus"]) * 0.6)
	var n = 0
	for id in ui.db.powers:
		if n < 14 and str(id).begins_with("base:") and str(ui.db.powers[id].get("rarity", "")) in ["rare", "epic"] and not s["powers"].has(id) and ui.db.powers[id].get("universal", false):
			s["powers"].append(id)
			n += 1

# One stop, done the short way: the battle won, the first reward taken.
func _stop(id):
	ui.run.enter(id)
	for i in range(20):
		match ui.run.state["status"]:
			"map":
				return
			"combat":
				ui.run.finish_combat(0, 40)
			"reward":
				ui.run.choose_reward(0)
			"event":
				ui.run.pick_event(ui.run.event_options().size() - 1)
			_:
				ui.run.leave()

func _battle(scenario, fights):
	var run = ui.run
	var stop = fights[0] if not fights.is_empty() else ""
	if scenario in ["busy_boss", "busy_giant"]:
		for n in run.adventure()["nodes"]:
			if n["type"] == "boss" and not n.has("secret"):
				var giant = not Main.AdventureRun.Giants.of_enemy(n.get("enemy")).is_empty()
				if giant == (scenario == "busy_giant"):
					stop = n["id"]
		for n in run.adventure()["nodes"]:
			if (n.get("next", []) as Array).has(stop):
				run.state["position"] = n["id"]
	run.enter(stop)
	ui.start_run_battle()
	if ui.intro_node != null and is_instance_valid(ui.intro_node):
		ui.intro_node.queue_free()
		ui.intro_node = null
	for p in [ui.ME, ui.FOE]:
		if ui.game.phase == "mulligan":
			ui.game.apply({"type": "mulligan", "player": p, "indices": []})
	var g = ui.game
	for p in [ui.ME, ui.FOE]:
		var champ = str(ui.db.champions["base:champ_veyra"]["card"])
		for id in ([champ] if p == ui.ME else []) + ["base:recruit", "base:hedgerow_archer", "base:shieldbearer", "base:brute"]:
			if g.players[p]["board"].size() < 4 and ui.db.cards.has(id):
				g.summon(p, id)
		for u in g.players[p]["board"]:
			u["ready"] = true
	g.round_num = 4
	g.events.clear()
	g.fx.clear()
	if ui.cosmetics() != null:
		ui.cosmetics().equip("pet_pebble")
	g.stack = []
	g.choices = []
	g.phase = "main"
	g.priority = ui.ME
	g.players[ui.ME]["mana"] = 6
	g.players[ui.ME]["gems"] = 7
	g.players[ui.ME]["attack_token"] = true
	g.players[ui.FOE]["attack_token"] = false
	g.players[ui.ME]["counters"]["cards_played_round"] = 2
	# what this stop did not roll by itself: an enemy effect, a trial, a Portent or living ground, a warning power
	ui.battle_effect = "base:fx_war_banners" if ui.battle_effect == "" and ui.db.powers.has("base:fx_war_banners") else ui.battle_effect
	if ui.battle_effect == "":
		for id in ui.db.powers:
			if str(id).begins_with("base:fx_"):
				ui.battle_effect = id
				break
	if ui.battle_portent == "" and g.field.is_empty():
		ui.battle_portent = "base:portent_duelists_moon"
	g.players[ui.FOE]["powers"] += ["base:boss_rime_matron", "base:boss_brass_foreman"]
	if scenario == "busy_boss" and g.monster.is_empty():
		Monster.setup(g, Monsters.config("behemoth"))
		g.monster["state"] = "here"
		g.monster["hunters"] = [true, false]
	ui.fx_before = {}
	ui.fx_seen = 0
	if scenario == "busy_attack":
		ui._on_select_all()
	ui._refresh()
