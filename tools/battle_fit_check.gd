extends SceneTree
# Dev tool: the battle page must fit the window with every prompt and button set of the right column (0.40: on
# the phone layout, choosing attackers put its small buttons on three rows and the page grew
# 21 px taller than the screen; 46 px while picking a Challenger target).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/battle_fit_check.gd -- <width> <height> [touch] [phone] [sandbox] [plain] [heroics] [team] [portent] [ground] [golden] [lands] [seeded] [champions] [giant] [monster] [laststand] [plan] [scheme] [tide] [pairs] [duo] [edge=<space>] [shots=<dir>]
# With "phone" the set-up battle is shown as a normal battle (the phone board, 600 canvas); add "sandbox" to keep
# the sandbox's own battle (PC canvas and its tools drawer).
# Ends with "battle fit check: N failures".
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var view = Vector2i.ZERO
var frames = 0
var state = 0
var failures = 0
const STATES = ["your turn", "attackers chosen", "picking a Challenger target", "a long message", "the enemy attacks"]

func _initialize():
	var args = OS.get_cmdline_user_args()
	view = Vector2i(int(args[0]), int(args[1]))
	var touch = args.has("touch")
	TouchInput.force = touch
	if args.has("phone"):   # the phone layout (Settings > Display "Layout": Phone)
		TouchInput.force_phone = true
	DisplayServer.window_set_size(view)
	root.size = view
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://probe_profiles"
	root.add_child(ui)

func _put(i):
	ui.message = ""
	ui.attack_group = {}
	ui.selected_unit = -1
	if i in [1, 2, 3]:
		ui._on_select_all()
	if i == 4:   # you choose blockers: a three-line prompt with your Ultimate full size under it (617 px of 600, 2026-12-24)
		var foes = ui.game.players[ui.FOE]["board"]
		ui.game.attacks = foes.slice(0, 2).map(func(u): return {"attacker": u["uid"], "blocker": -1, "was_blocked": false})
		ui.game.attacking_player = ui.FOE
		ui.game.phase = "block"
		ui.game.priority = ui.ME
	if i == 2:
		ui.message = ui.CHALLENGE_HINT
	if i == 3:
		ui.message = "That card needs a target, and there is nothing it can aim at on the board right now. Play it later."
	if OS.get_cmdline_user_args().has("heroics"):   # both sides with an Ultimate, yours with chain marks, theirs with a boss's guard
		var Heroics = load("res://src/engine/heroics.gd")
		for p in range(2):
			Heroics.setup(ui.game.players[p], {"ultimate": Heroics.ultimate_for({"playstyle": "aggro", "region": "", "card": "base:veyra"}), "chains": Heroics.chains(), "guard": {"pips": 8, "more": 2} if p == 1 else {}})
		if OS.get_cmdline_user_args().has("team"):   # with two partners' rings hanging on each Ultimate, one of them ready to join (src/ui/team_ui.gd)
			var TeamUlt = load("res://src/engine/team_ult.gd")
			for p in range(2):
				var lead = ui.db.champions["base:champ_veyra"]
				TeamUlt.setup(ui.game.players[p], {"team": TeamUlt.config(ui.db, lead, ["base:veyra", "base:tamsin", "base:kaito"])})
				TeamUlt.fill(ui.game, p)
	if OS.get_cmdline_user_args().has("portent"):   # with a Portent's chip on the battle bar (src/adventure/portents.gd)
		ui.battle_portent = "base:portent_duelists_moon"
	if OS.get_cmdline_user_args().has("night"):   # a battle at night: its chip on the bar (src/adventure/day_night.gd)
		ui.battle_night = "base:fx_night_moonlit_blades"
	if OS.get_cmdline_user_args().has("monster"):   # a wild monster between the two sides, hunted by both
		load("res://src/engine/monster.gd").setup(ui.game, load("res://src/adventure/monsters.gd").config("behemoth"))
		ui.game.monster.merge({"state": "here", "hunters": [true, true], "hurt": [2, 0]}, true)
	if OS.get_cmdline_user_args().has("giant"):   # a giant boss: its painting, its part plates, one of them aimed at
		var Giants = load("res://src/adventure/giants.gd")
		load("res://src/engine/giant.gd").setup(ui.game.players[ui.FOE], {"giant": Giants.config(Giants.giant("karghul"))})
		ui.game.players[ui.FOE]["giant"]["aim"] = 2
	if OS.get_cmdline_user_args().has("ground"):   # a living battlefield: three lanes, its chip on the bar
		var Battlefield = load("res://src/engine/battlefield.gd")
		Battlefield.setup(ui.game, Battlefield.config("broken_elements"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mission="):   # with a mission's strip (src/ui/mission_ui.gd): mission=hold|escort|ritual|gate
			var Mission = load("res://src/engine/mission.gd")
			var road = {"difficulty": 9, "nightmare": true}
			Mission.setup(ui.game, load("res://src/adventure/missions.gd").config(ui.db, road, {"cards": ui.db.decks.values()[0]["cards"]}, a.substr(8)))
	if OS.get_cmdline_user_args().has("plan"):   # with a boss's plan for next round (src/ui/plan_ui.gd): the longest answer, and its mark on a unit
		var EnemyPlans = load("res://src/engine/enemy_plans.gd")
		var Plans = load("res://src/adventure/plans.gd")
		EnemyPlans.setup(ui.game.players[ui.FOE], {"plans": Plans.setup_of([Plans.plan("marked_prey")], 3)})
		ui.game.players[ui.FOE]["plans"]["due"] = 0
		EnemyPlans.announce(ui.game)
	if OS.get_cmdline_user_args().has("scheme"):   # with your own scheme on its way, playing as a boss (src/ui/scheme_ui.gd), marking a unit
		var EnemyPlans = load("res://src/engine/enemy_plans.gd")
		var own = load("res://src/adventure/plans.gd").setup_of([load("res://src/adventure/lairs.gd").boss("drowned_bell")["schemes"].filter(func(x): return x["move"] == "strike")[0]], 2)
		own.merge({"chosen": true, "first": 1, "every": 2, "bluff": 2, "vulnerable": 25, "slack": 10}, true)
		EnemyPlans.setup(ui.game.players[ui.ME], {"plans": own})
		ui.game.players[ui.ME]["plans"]["due"] = 0
		var at = [ui.game.phase, ui.game.priority]   # announced as your first move, then the fight goes on as set up
		ui.game.phase = "main"
		ui.game.priority = ui.ME
		if not EnemyPlans.announce_own(ui.game, ui.ME, own["list"][0]["id"]):
			failures += 1
			print("FAIL: the scheme could not be announced: " + EnemyPlans.why_not(ui.game, ui.ME, own["list"][0]["id"]))
		ui.game.phase = at[0]
		ui.game.priority = at[1]
	if OS.get_cmdline_user_args().has("duo"):   # two champions on your side share the hero panel (src/adventure/pair_run.gd)
		ui._screen_part().hero_face(ui.ME)   # (works out who leads, then the partner joins)
		ui._screen_part()._leads.merge({ui.ME: "base:veyra", "mate": "base:grask"}, true)
	if OS.get_cmdline_user_args().has("tide"):   # with a comeback goal's strip (src/ui/tide_ui.gd): the longest one, part of the way there
		var TurnTide = load("res://src/engine/turn_tide.gd")
		TurnTide.setup(ui.game.players[ui.ME], {"tide": load("res://src/adventure/tides.gd").config()})
		TurnTide.begin(ui.game, "strike")
		ui.game.players[ui.ME]["tide"]["now"].merge({"need": 12, "got": 5}, true)
	if OS.get_cmdline_user_args().has("golden"):   # a golden foe's chip in the bar
		ui.game.flee_round = 3
	if OS.get_cmdline_user_args().has("lands"):   # second thrones, Nexuses that fight, a Bribe in hand and a row of Dominoes (src/ui/small_lands_ui.gd)
		var Lands = load("res://src/engine/small_lands.gd")
		for p in range(2):
			Lands.second_throne(ui.game, p, 50)
			Lands.arm_nexus(ui.game, p, 3 if i == 0 else 0, "")
		if i == 0:
			ui.game.players[ui.ME]["hand"].append("expansion1:cosimo")
		ui.game.players[ui.ME]["line"] = ["expansion1:tile_carrier", "expansion1:cairn_nudger"]
	if OS.get_cmdline_user_args().has("laststand"):   # the final round of a last stand (src/ui/last_stand_ui.gd)
		ui.game.players[ui.ME]["stand"] = {"state": "on", "might": 1.5}
		ui.game.stand_side = ui.ME
	if OS.get_cmdline_user_args().has("pairs"):   # six fighting pairs fill the lanes from edge to edge
		for p in range(2):
			var board = ui.game.players[p]["board"]
			while board.size() < 6:
				var u = board[0].duplicate(true)
				u["uid"] = 9000 + p * 100 + board.size()
				board.append(u)
		ui.game.attacks = range(6).map(func(n): return {"attacker": ui.game.players[ui.FOE]["board"][n]["uid"], "blocker": ui.game.players[ui.ME]["board"][n]["uid"], "was_blocked": true})
		ui.game.attacking_player = ui.FOE
		ui.game.phase = "block"
		ui.game.priority = ui.ME
	ui.ai_enabled = true   # as in an adventure: the AUTO PASS switch is part of the column
	ui._refresh()

func _measure(i):
	var page = ui.screen_root
	var window = ui.get_global_rect()
	var ok = page.size.y <= window.size.y + 1 and page.size.x <= window.size.x + 1
	if not ok:
		failures += 1
	var buttons = []
	for b in page.find_children("*", "Button", true, false):
		if b.text in ["Pass instead", "Clear"] and b.is_visible_in_tree():
			buttons.append(b.text)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			DirAccess.make_dir_recursive_absolute(arg.substr(6))
			root.get_texture().get_image().save_png(arg.substr(6).path_join("battle_fit_%d.png" % i))
	if not ok:   # which column asks for the height: the bar, then the left column, the table and the right column
		var parts = []
		for layout in page.get_children():
			if layout is VBoxContainer and not layout.is_queued_for_deletion() and layout.get_child_count() > 1:
				parts.append("bar %d" % layout.get_child(0).get_combined_minimum_size().y)
				for col in layout.get_child(1).get_children():
					parts.append("%s %d" % [col.get_class(), col.get_combined_minimum_size().y])
		print("      asks: ", ", ".join(parts))
	print("%s  %s: the page is %d x %d in a window of %d x %d (asks for %d x %d); attackers %d, buttons %s" % ["ok  " if ok else "FAIL", STATES[i], page.size.x, page.size.y, window.size.x, window.size.y, page.get_combined_minimum_size().x, page.get_combined_minimum_size().y, ui.attack_group.size(), buttons])

func _process(_d):
	if DisplayServer.get_name() == "headless" and root.size != view:   # a window nobody shows forgets its size (`godot --headless --fixed-fps 60` takes seconds)
		root.size = view
	frames += 1
	if frames == 3:
		ui.profile["settings"]["enemy_pace"] = "instant"
		ui.profile["settings"]["effects"] = "off"
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("edge="):   # Settings > Display "Screen edge space" (none, small, medium, large)
				ui.profile["settings"]["edge_margin"] = arg.substr(5)
				ui.apply_settings()
		ui.screenshot_setup("astra_battle")
		var a = OS.get_cmdline_user_args()
		if a.has("plain") or (a.has("phone") and not a.has("sandbox")):   # plain: the PC table without the sandbox tools
			ui.game.sandbox = false   # a normal battle: the phone board
			ui.show_tools = false
			ui.fit_canvas()
		if a.has("seeded"):   # the deck pile's extra lines: seeded cards (Chimes, Hexes...) and play-style counters
			for id in ["expansion1:chime", "expansion1:clockwork_charge", "astra_torment:hex", "base:rosalind", "beyond:hinako"]:
				if ui.db.cards.has(id):
					ui.game.players[ui.ME]["deck"].append(id)
			ui.game.players[ui.ME]["counters"]["held"] = 2
			ui.game.players[ui.ME]["counters"]["hinako_worship"] = 1
		if a.has("champions"):   # three champions waiting beside the deck (upright they ran 34 px off the page until 3.1)
			ui.game.players[ui.ME]["deck"] = ["base:hessa", "voidwar:gorvax", "astra_elight:lumen", "base:recruit"].filter(func(id): return ui.db.cards.has(id))
		if ui.attack_group.is_empty() and not ui.game.can_attack(ui.ME):
			print("FAIL  the set-up battle cannot attack: nothing to check")
			failures += 1
		_put(0)
	elif frames > 3 and (frames - 3) % 4 == 0:
		_measure(state)
		state += 1
		if state >= STATES.size():
			print("battle fit check: %d failures" % failures)
			quit(1 if failures > 0 else 0)
			return false
		_put(state)
	return false
