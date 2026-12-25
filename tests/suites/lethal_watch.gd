extends "res://tests/suite.gd"
# Lethal watch (src/ui/lethal_watch.gd, lethal_ui.gd): the warning that the enemy's next attack could defeat you, and the
# attack that wins whatever the enemy blocks. Only what you can see may count.
const LethalWatch = preload("res://src/ui/lethal_watch.gd")
const LethalUI = preload("res://src/ui/lethal_ui.gd")
const CombatPreview = preload("res://src/ui/combat_preview.gd")

func _unit(g, p, power, health = 5, kws = []) -> Dictionary:
	var u = runner.put(g, p, "base:recruit")
	u["power"] = power
	u["health"] = health
	for k in kws:
		u["keywords"].append(k)
	return u

# Round 1 is yours, so the enemy attacks in round 2.
func _game(my_nexus = 20, foe_nexus = 20):
	var g = make_game()
	g.priority = 0
	g.players[0]["nexus"] = my_nexus
	g.players[1]["nexus"] = foe_nexus
	return g

func test_warns_of_the_next_attack():
	var g = _game(10)
	check(LethalWatch.threat(g, 0).is_empty(), "an empty table is no threat")
	_unit(g, 1, 6)
	check(LethalWatch.threat(g, 0).is_empty(), "6 damage against 10 health is no threat")
	_unit(g, 1, 6)
	var before = [g.history.size(), g.rng.state, g.round_num, g.players[0]["nexus"], g.players[1]["hand"].size()]
	var t = LethalWatch.threat(g, 0)
	check(t.get("when") == "next" and t.get("level") == "sure", "12 damage and nobody to block: lethal next round")
	check(t.get("damage") == 12 and t.get("units") == 2, "it says what is coming")
	check(before == [g.history.size(), g.rng.state, g.round_num, g.players[0]["nexus"], g.players[1]["hand"].size()], "looking changes nothing in the battle")
	_unit(g, 0, 1)
	t = LethalWatch.threat(g, 0)
	check(t.get("level") == "block", "one blocker stops half of it: only blocking saves you")
	_unit(g, 1, 12, 5, ["overwhelm"])
	check(LethalWatch.threat(g, 0).get("level") == "sure", "one blocker is not enough any more")
	g.phase = "over"
	check(LethalWatch.threat(g, 0).is_empty(), "nothing once the battle is over")
	completed = true

func test_warns_of_an_attack_this_round():
	var g = _game(5)
	_unit(g, 1, 6)
	g.players[0]["attack_token"] = false
	g.players[1]["attack_token"] = true
	check(LethalWatch.threat(g, 0).get("when") == "now", "the enemy still holds its attack this round")
	g.players[1]["attack_token"] = false
	g.first_attacker = 1   # round 2 is yours: you strike before it does again
	check(LethalWatch.threat(g, 0).is_empty(), "its attack is spent and the next one is yours")
	completed = true

func test_the_round_between_is_counted():
	var g = _game(5)
	var foe = _unit(g, 1, 6)
	foe["stunned"] = true
	check(not LethalWatch.threat(g, 0).is_empty(), "a unit stunned now attacks again next round")
	foe["stunned"] = false
	foe["power"] = 2
	foe["power_temp"] = 6
	check(LethalWatch.threat(g, 0).is_empty(), "strength that fades at the end of the round is no threat")
	foe["power_temp"] = 0
	g.players[0]["deck"] = []
	check(LethalWatch.threat(g, 0).get("when") == "start", "an empty deck defeats you as the round begins")
	completed = true

func test_a_bosss_plan_is_counted_and_named():
	var Plans = load("res://src/adventure/plans.gd")
	var EnemyPlans = load("res://src/engine/enemy_plans.gd")
	var g = _game(30)
	g.rules = g.RULES
	g.players[0]["attack_token"] = true
	_unit(g, 0, 1)   # somebody to answer the plan with, too weak to block
	_unit(g, 1, 12, 5, ["fearsome"])
	EnemyPlans.setup(g.players[1], {"plans": Plans.setup_of([Plans.plan("siege_ram")], 3)})
	g.players[1]["plans"]["due"] = g.round_num
	EnemyPlans.announce(g)
	var now = EnemyPlans.coming(g)
	check(not now.is_empty(), "the plan is announced")
	g.players[0]["nexus"] = 12 + int(now["n"])   # the attack alone leaves you standing
	var t = LethalWatch.threat(g, 0)
	check(t.get("level") == "sure" and t.get("health") == 12, "the plan first, then the attack: lethal")
	check(t.get("plan") == now["name"] and t.get("without") == "", "it names the plan and says that stopping it saves you")
	g.players[0]["nexus"] = 10
	t = LethalWatch.threat(g, 0)
	check(t.get("without") == "sure", "with 10 health the attack alone is enough")
	g.players[0]["nexus"] = 12 + int(now["n"])
	EnemyPlans._stop(g)
	check(LethalWatch.threat(g, 0).is_empty(), "stopped, it is no danger any more")
	completed = true

func test_challengers_pull_your_blockers():
	var g = _game(10)
	_unit(g, 1, 12)
	var small = _unit(g, 1, 1)
	_unit(g, 0, 1)
	check(LethalWatch.threat(g, 0).get("level") == "block", "your one blocker stands before the big one")
	small["keywords"].append("challenger")
	check(LethalWatch.threat(g, 0).get("level") == "sure", "a Challenger can pull it away")
	completed = true

func test_the_enemys_hidden_cards_never_count():
	var g = _game(10)
	_unit(g, 1, 6)
	_unit(g, 0, 11)
	var quiet = [LethalWatch.threat(g, 0), LethalWatch.win(g, 0)]
	for hand in [[], ["base:bolt"], ["base:bolt", "base:pyre", "base:bolt"]]:
		g.players[1]["hand"] = hand
		check([LethalWatch.threat(g, 0), LethalWatch.win(g, 0)] == quiet, "the same answer whatever the enemy holds")
	g.players[1]["deck"].reverse()
	g.players[1]["deck"][0] = "base:pyre"
	check([LethalWatch.threat(g, 0), LethalWatch.win(g, 0)] == quiet, "and whatever it will draw")
	var foe = g.players[1]["board"][0]
	foe["power"] = 11
	var shown = LethalWatch.threat(g, 0)
	check(not shown.is_empty(), "11 power is a threat")
	foe["mask_of"] = 9999   # only its owner may know that this one is a Mask
	check(LethalWatch.threat(g, 0) == shown, "a Mask reads as the unit it looks like")
	var seen = CombatPreview.predict(g, 0, {g.players[0]["board"][0]["uid"]: foe["uid"]}, {})
	foe.erase("mask_of")
	check(CombatPreview.predict(g, 0, {g.players[0]["board"][0]["uid"]: foe["uid"]}, {}) == seen, "the outcome preview doesn't tell either")
	g.players[1]["snares"] = [g.db.cards.keys().filter(func(id): return g.db.cards[id].has("snare"))[0]] if g.db.cards.values().any(func(c): return c.has("snare")) else ["base:bolt"]
	check(LethalWatch.threat(g, 0) == shown, "nor do its Snares")
	completed = true

func test_finds_the_winning_attack():
	var g = _game(20, 10)
	var a = _unit(g, 0, 6)
	var b = _unit(g, 0, 6)
	check(LethalWatch.win(g, 0).get("entries", []).size() == 2, "12 damage and nobody to block wins")
	check(LethalWatch.holds(g, 0, [{"attacker": a["uid"], "challenge": -1}, {"attacker": b["uid"], "challenge": -1}]), "the same attack lined up by hand")
	check(not LethalWatch.holds(g, 0, [{"attacker": a["uid"], "challenge": -1}]), "one of them alone does not")
	var guard = _unit(g, 1, 1)
	check(LethalWatch.win(g, 0).is_empty(), "a blocker can stop it: nothing is promised")
	_unit(g, 0, 1, 5, ["challenger"])
	var plan = LethalWatch.win(g, 0).get("entries", [])
	check(plan.any(func(e): return e["challenge"] == guard["uid"]), "a Challenger pulls the blocker away: it wins again")
	check(g.apply({"type": "attack", "player": 0, "attackers": plan}), "the rules take the attack as it is")
	g.apply({"type": "block", "player": 1, "blocks": {}})
	while g.phase == "combat_response":
		g.apply({"type": "pass", "player": g.priority})
	check(g.phase == "over" and g.winner == 0, "and it wins")
	completed = true

func test_best_blocks_uses_every_blocker_well():
	var g = _game(20, 20)
	var fly = _unit(g, 0, 8, 5, ["elusive"])
	var big = _unit(g, 0, 7)
	var small = _unit(g, 0, 2)
	var wings = _unit(g, 1, 1, 5, ["elusive"])
	var foot = _unit(g, 1, 1)
	g.apply({"type": "attack", "player": 0, "attackers": [fly, big, small].map(func(u): return {"attacker": u["uid"]})})
	check(LethalWatch.best_blocks(g) == {fly["uid"]: wings["uid"], big["uid"]: foot["uid"]}, "the flyer meets the flyer, the big one the other")
	completed = true

func _ui():
	var ui = make_ui(5)
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui._on_confirm_mulligan()
	var g = ui.game
	for p in range(2):
		g.players[p]["board"] = []
		g.players[p]["hand"] = []
	g.phase = "main"
	g.priority = 0
	g.passes = 0
	g.players[0]["attack_token"] = true
	return ui

func test_ribbon_on_your_hero():
	var ui = _ui()
	ui.game.players[0]["nexus"] = 9
	ui.game.first_attacker = 0 if ui.game.round_num % 2 == 1 else 1
	ui._refresh()
	check(ui.hero_widgets[ui.ME].get_node_or_null("LethalRibbon") == null, "no ribbon while nothing threatens")
	_unit(ui.game, 1, 12)
	ui._refresh()
	var r = ui.hero_widgets[ui.ME].get_node_or_null("LethalRibbon")
	check(r != null and r.text == "LETHAL NEXT ROUND", "the ribbon warns on your hero")
	check(r != null and r.tooltip_text.contains("12") and r.tooltip_text.contains("9 health"), "and says why")
	check(r != null and r.has_meta("tap_tip"), "a finger's tap opens it too")
	_unit(ui.game, 0, 1)
	ui._refresh()
	r = ui.hero_widgets[ui.ME].get_node_or_null("LethalRibbon")
	check(r != null and r.text == "BLOCK NEXT ROUND", "with a blocker it asks for the block")
	ui.watching = true
	ui._refresh()
	check(ui.hero_widgets[ui.ME].get_node_or_null("LethalRibbon") == null, "a replay warns of nothing")
	ui.watching = false
	ui.battle_config["puzzle"] = "x"
	ui._refresh()
	check(ui.hero_widgets[ui.ME].get_node_or_null("LethalRibbon") == null, "nor does a puzzle")
	ui.free()
	completed = true

func test_a_winning_attack_is_told_on_the_enemys_hero():
	var ui = _ui()
	ui.game.players[1]["nexus"] = 10
	var a = _unit(ui.game, 0, 6)
	var b = _unit(ui.game, 0, 3)
	ui._refresh()
	check(ui.hero_widgets[ui.FOE].get_node_or_null("WinRibbon") == null, "9 damage against 10 is no win")
	a["power"] = 8
	ui._refresh()
	var r = ui.hero_widgets[ui.FOE].get_node_or_null("WinRibbon")
	check(r != null and r.text == "YOU CAN WIN" and r.has_meta("tap_tip"), "a ribbon on the enemy's hero says so")
	check(ui.prompt_label.text.contains("You can win now! Swipe up"), "the words by the dial say how")
	r.pressed.emit()
	check(ui.attack_group.is_empty() and ui.game.phase == "main", "the ribbon only explains: it moves nobody")
	ui.attack_group = {a["uid"]: -1}
	ui._refresh()
	check(ui.prompt_label.text.contains("Drag %s up" % ui._board_part()._unit_name(b["uid"])), "half lined up, it names the one still missing")
	ui.attack_group = {a["uid"]: -1, b["uid"]: -1}
	ui._refresh()
	check(ui.preview.get("sure", false), "lined up it reads LETHAL, whatever is blocked")
	check(ui.hero_widgets[ui.FOE].get_node_or_null("WinRibbon") == null and not ui.prompt_label.text.contains("You can win now"), "and the hint is done")
	_unit(ui.game, 1, 1)
	ui._refresh()
	check(ui.preview.get("lethal", false) and not ui.preview.get("sure", false), "a blocker arrives: lethal only if unblocked")
	ui.free()
	completed = true

func test_the_hint_names_the_blocker_to_pull_away():
	var ui = _ui()
	ui.game.players[1]["nexus"] = 6
	var big = _unit(ui.game, 0, 8)
	var puller = _unit(ui.game, 0, 1, 5, ["challenger"])
	var guard = _unit(ui.game, 1, 1)
	ui.attack_group = {big["uid"]: -1, puller["uid"]: -1}
	ui._refresh()
	check(ui.prompt_label.text.contains("Drag the enemy"), "everyone is in, the blocker is still free")
	ui.attack_group[puller["uid"]] = guard["uid"]
	ui._refresh()
	check(ui.preview.get("sure", false) and not ui.prompt_label.text.contains("Drag the enemy"), "pulled away, the attack wins")
	ui.free()
	completed = true

func test_a_fatal_attack_is_named_while_you_block():
	var ui = _ui()
	ui.ai_enabled = false
	ui.game.players[0]["nexus"] = 5
	var foe = _unit(ui.game, 1, 6)
	var mine = _unit(ui.game, 0, 1)
	ui.game.players[1]["attack_token"] = true
	ui.game.priority = 1
	ui.game.apply({"type": "attack", "player": 1, "attackers": [{"attacker": foe["uid"]}]})
	ui._refresh()
	check(ui.preview.get("fatal", false), "left unblocked it defeats you")
	check(ui.prompt_label.text.contains("defeats you"), "the words by the dial say so")
	ui.blocks = {foe["uid"]: mine["uid"]}
	ui._refresh()
	check(not ui.preview.get("fatal", false) and not ui.prompt_label.text.contains("defeats you"), "blocked, it does not")
	ui.free()
	completed = true
