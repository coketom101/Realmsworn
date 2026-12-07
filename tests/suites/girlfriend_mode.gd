extends "res://tests/suite.gd"
# Girlfriend mode (Thomas, 2026-12-07): one switch in Settings > Gameplay for a cosy, playful way to play
# (src/progression/girlfriend_mode.gd, src/ui/cheerleader.gd). Off by default; nothing changes while it is off.
const GirlfriendMode = preload("res://src/progression/girlfriend_mode.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const Goals = preload("res://src/progression/goals.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")

func _gf(ui, on):
	ui.profile["settings"]["girlfriend_mode"] = on
	ui.save_profile()
	ui.apply_settings()

func _newest(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return null if all.is_empty() else all[-1]

func test_setting_is_one_switch_and_off_by_default():
	check(SettingsModel.DEFAULTS.get("girlfriend_mode") == false, "off by default")
	check(SettingsModel.TAB_KEYS["gameplay"].has("girlfriend_mode"), "Restore defaults on Gameplay turns it off")
	var ui = make_ui(31)
	check(not ui.girlfriend_on() and ui.cheerleader == null, "no cheerleader while it is off")
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab("gameplay")
	var box = _newest(ui, "GirlfriendMode")
	check(box is CheckBox and not box.button_pressed, "Settings > Gameplay has the Girlfriend mode box, unticked")
	if box is CheckBox:
		box.toggled.emit(true)
	check(ui.girlfriend_on(), "ticking it turns the mode on")
	check(ui.cheerleader != null and UITheme.sweetheart, "Posy arrives and the pink look is on")
	var was = UITheme.colour_mode
	UITheme.set_colour_mode("standard")
	check(UITheme.mark_color("playable") == GirlfriendMode.PINK, "playable cards glow pink")
	_gf(ui, false)
	check(ui.cheerleader == null and not UITheme.sweetheart, "turning it off sends her home")
	check(UITheme.mark_color("playable") == UITheme.MARKS["playable"], "and the glow is green again")
	UITheme.set_colour_mode(was)
	ui.free()
	completed = true

func test_comfy_run_rules():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 41)
	var price = run.curse_price_factor()
	var gold = run.run_rule("gold_percent")
	var heal = run.run_rule("heal_percent")
	run.set_girlfriend(true)
	check(run.state.get("girlfriend", false), "the run carries the mode")
	check(is_equal_approx(run.curse_price_factor(), max(0.1, price - 0.5)), "shops are half price (%.2f)" % run.curse_price_factor())
	check(run.run_rule("gold_percent") == gold + 100, "battle gold is doubled")
	check(run.run_rule("heal_percent") == heal + 50, "healers heal half again as much")
	var before = run.state["gold"]
	run.state["status"] = "map"
	run.state["node"] = run.adventure()["nodes"][0]["id"]
	run._grant({"gold": 20})
	check(run.state["gold"] - before == int(round(20 * (1.0 + (gold + 100) / 100.0))), "a 20-gold reward pays %d" % (run.state["gold"] - before))
	run.set_girlfriend(false)
	check(not run.state.has("girlfriend") and is_equal_approx(run.curse_price_factor(), price), "off: the normal numbers")
	completed = true

func test_heart_shield_saves_the_nexus_once():
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var g = Combat.new(db, 7)
	g.setup({"player": {"cards": filler, "heart_shield": 1}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	var dealt = g.damage_nexus(0, 999)
	g._check_winner()
	check(g.players[0]["nexus"] == 1 and g.phase != "over", "a killing blow leaves the Nexus at 1")
	check(dealt == 19 and int(g.players[0]["heart_shield_used"]) == 1, "it took 19 and used the shield")
	check(g.fx.any(func(e): return e.get("t") == "heart_shield" and e.get("p") == 0), "the board hears about it (Posy cheers)")
	var c = g.clone()
	check(int(c.players[0]["heart_shield"]) == 0, "the AI's look-ahead copy knows the shield is spent")
	g.damage_nexus(0, 5)
	g._check_winner()
	check(g.players[0]["nexus"] == 0 and g.winner == 1, "only once: the next blow wins it")
	var plain = make_game()
	plain.damage_nexus(0, 999)
	check(plain.players[0]["nexus"] == 0, "without the mode a Nexus falls as before")
	completed = true

func test_battles_freeze_the_shield():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 42)
	if run.state["status"] == "reward":
		run.choose_reward(0)
	var battle = null
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			battle = n
			break
	check(battle != null, "a battle stop")
	if battle == null:
		completed = true
		return
	run.state["node"] = battle["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	check(int(run.encounter_config()["player"].get("heart_shield", 0)) == 0, "a battle without the mode has no shield")
	run.state["combat"]["girlfriend"] = true
	check(int(run.encounter_config()["player"]["heart_shield"]) == GirlfriendMode.HEART_SHIELDS, "with it frozen in, your side has one")
	completed = true

func test_double_xp_and_date_night():
	var profile = SaveSystem.new().new_profile("gf_xp")
	var prog = Progression.new(db, profile)
	var champ = "base:champ_veyra"
	var st = {"champion_id": champ, "champion": champ, "adventure": "base:adv_ashen_road", "status": "won", "xp": 300,
		"stats": {"wins": 4}, "relics_found": [], "completed": []}
	var plain = prog.apply_run(st.duplicate(true))
	var p2 = SaveSystem.new().new_profile("gf_xp2")
	var gf = st.duplicate(true)
	gf["girlfriend"] = true
	var doubled = Progression.new(db, p2).apply_run(gf)
	check(int(doubled["xp"]) == int(plain["xp"]) * GirlfriendMode.XP_MULT, "double XP (%d vs %d)" % [doubled["xp"], plain["xp"]])
	var goals = Goals.new(db, p2, Progression.new(db, p2))
	check(goals.run_stats(gf, 0)["gf_adventures_won"] == 1 and goals.run_stats(st, 0)["gf_adventures_won"] == 0, "a won run in the mode counts for Date Night")
	completed = true

func test_silly_achievements_and_looks():
	var profile = SaveSystem.new().new_profile("gf_ach")
	var goals = Goals.new(db, profile, Progression.new(db, profile))
	for id in ["base:q_gf_saved", "base:q_gf_choose", "base:q_gf_listener", "base:q_gf_date", "base:q_gf_hearts"]:
		check(goals.has_quest(id) and goals.quest(id)["period"] == "achievement", "%s is an achievement" % id)
	var done = goals.record_event({"gf_saves": 1}, 1_800_000_000)
	check(done.has("base:q_gf_saved"), "the Heart Shield saving you once unlocks Saved by Love")
	check(Cosmetics.check(Cosmetics.load_list(), goals.all_quests()).is_empty(), "the Sweetheart table and Heartlight Nexus unlock by real achievements")
	var cos = Cosmetics.new(profile, goals)
	check(not cos.is_owned("board_sweetheart"), "the Sweetheart table waits for Date Night")
	goals.record_event({"gf_adventures_won": 1}, 1_800_000_000)
	check(Cosmetics.new(profile, goals).is_owned("board_sweetheart"), "and is yours after it")
	var g = make_game()
	g.players[0]["counters"]["enemies_died"] = 3
	g.players[0]["heart_shield_used"] = 1
	var stats = GirlfriendMode.battle_stats(g, 0, 2)
	check(stats == {"gf_hearts": 3, "gf_saves": 1, "gf_hints_taken": 2}, "a battle's stats: %s" % str(stats))
	completed = true

func test_rules_helpers():
	check(GirlfriendMode.auto_pick(["common", "epic", "rare"], 1) == 1, "Posy picks the rarest")
	var tie = GirlfriendMode.auto_pick(["rare", "common", "rare"], "x")
	check(tie == 0 or tie == 2, "ties stay among the rarest")
	check(GirlfriendMode.auto_pick([], 1) == -1, "nothing to pick")
	check(GirlfriendMode.soft_slot("battle") == "map" and GirlfriendMode.soft_slot("boss") == "boss", "softer battle music, bosses keep theirs")
	check(GirlfriendMode.line("kill", 0) != GirlfriendMode.line("kill", 1), "lines take turns")
	for kind in GirlfriendMode.LINES:
		check(GirlfriendMode.line(kind, 7) != "", "%s has lines" % kind)
	var g = make_game()
	g.players[0]["hand"] = ["base:recruit"]
	var name = str(db.cards["base:recruit"]["name"])
	check(GirlfriendMode.describe_hint(db, g, {"type": "play", "player": 0, "index": 0}, 0).contains(name), "a play hint names the card")
	check(GirlfriendMode.describe_hint(db, g, {"type": "pass", "player": 0}, 0) != "", "a pass hint")
	check(GirlfriendMode.describe_hint(db, g, null, 0) == "", "no move, no hint")
	completed = true

func test_posy_in_battle():
	var ui = make_ui(33)
	_gf(ui, true)
	var posy = ui.cheerleader
	check(posy != null, "Posy is there in Girlfriend mode")
	if posy == null:
		ui.free()
		completed = true
		return
	posy.poll(0.1)
	check(posy.visible and posy.said != "", "she shows up in battle and says hello: %s" % posy.said)
	ui._on_confirm_mulligan()
	posy.poll(0.1)
	# a long think on your move brings a hint, and it is a move you can make
	var guard = 0
	while not posy._my_move(ui.game) and ui.game.phase != "over" and guard < 20:
		guard += 1
		ui._do(AIPlayer.new("midrange").choose(ui.game, 0))
		posy.poll(0.1)
	check(posy._my_move(ui.game), "your move comes round")
	if posy._my_move(ui.game):
		posy.poll(_idle_hint() + 0.5)
		check(posy.said_kind == "hint" and posy.said != "", "after a while she suggests a move: %s" % posy.said)
		if posy.hint_action != null:
			var copy = ui.game.clone()
			check(copy.apply(posy.hint_action), "her suggestion is a legal move")
			ui._do(posy.hint_action)
			posy.poll(0.1)
			check(posy.hints_taken == 1, "following it counts for Good Listener")
	# an enemy unit leaving the board is a kill she cheers
	var foe = ui.game.players[1]
	foe["board"].append({"uid": 9991, "card": "base:recruit", "owner": 1, "damage": 0, "keywords": [], "buffs": []})
	posy.poll(0.1)
	foe["board"] = foe["board"].filter(func(u): return u["uid"] != 9991)
	posy.said_kind = ""
	posy.poll(0.1)
	check(posy.said_kind == "kill", "a beaten enemy gets a cheer")
	check(ui.board_look().get("mine", "") == "#ff8fc8", "the Sweetheart table is laid")
	ui.watching = true
	posy.poll(0.1)
	check(not posy.visible, "she sits out replays")
	ui.watching = false
	_gf(ui, false)
	check(ui.board_look().get("mine", "") != "#ff8fc8", "off: your own table again")
	ui.free()
	completed = true

static func _idle_hint() -> float:
	return preload("res://src/ui/cheerleader.gd").IDLE_HINT

func test_pick_for_me():
	var ui = make_ui(72)
	_gf(ui, false)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 316)
	ui.show_run()
	if ui.run.state["status"] == "reward":
		ui.run.choose_reward(0)
	ui.run.state["status"] = "map"
	ui.run.state["node"] = ui.run.adventure()["nodes"][0]["id"]
	ui.run._grant({"choose": "card", "count": 3})
	ui.show_run()
	check(_newest(ui, "PickForMe") == null, "no Pick for me while the mode is off")
	_gf(ui, true)
	check(ui.run.state.get("girlfriend", false), "turning the mode on reaches the run in progress")
	ui.show_run()
	var pick = _newest(ui, "PickForMe")
	check(pick is Button, "Girlfriend mode adds Pick for me under the choices")
	var deck = ui.run.state["deck"].size()
	var picks = ui.goals.progress("base:q_gf_choose")
	if pick is Button:
		pick.pressed.emit()
	check(ui.run.state["status"] != "reward" and ui.run.state["deck"].size() > deck, "she picked a card for you")
	check(ui.goals.progress("base:q_gf_choose") == picks + 1, "it counts for You Pick, Babe")
	_gf(ui, false)
	check(not ui.run.state.has("girlfriend"), "off again: the run plays by the normal numbers")
	ui.free()
	completed = true

func test_posy_animations():
	var posy = preload("res://src/ui/cheerleader.gd").new(null)
	posy.t = 10.0
	posy.say("kill")
	check(posy.mood == "cheer" and posy.cheer_amount() > 0.9, "a kill: she cheers (hop, pom-poms up, wink)")
	posy.say("hurt")
	check(posy.mood == "sad" and posy.mood_amount("sad") > 0.9 and posy.cheer_amount() == 0.0, "you get hurt: she droops and sheds a tear")
	posy.say("shield")
	check(posy.mood == "shield", "the Heart Shield: rings pulse out")
	posy.say("win")
	check(posy.mood == "dance", "a win: she twirls")
	posy.act("think")
	check(posy.mood_amount("think") > 0.9, "a hint: head tilt, one pom-pom waving, a '!'")
	posy.t += 10.0
	check(posy.mood_amount("think") == 0.0 and posy.cheer_amount() == 0.0, "then back to her idle sway and blinks")
	posy.free()
	completed = true
