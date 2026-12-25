extends "res://tests/suite.gd"
# Lining up an attack (Thomas, 24 Dec 2026, 3.0.1 on his phone): a spell cast while the attack is lined up keeps it.

const ME = 0
const FOE = 1

# A battle on your attack turn with empty boards; the enemy only passes (no cards, no units unless a test adds them).
func _fight(name):
	var ui = make_ui(3)
	ui.save_root = "user://test_profiles_" + name
	ui.profile["settings"]["auto_pass"] = false
	ui._on_confirm_mulligan()
	var gm = ui.game
	for p in range(2):
		gm.players[p]["board"].clear()
		gm.players[p]["landmarks"].clear()
		gm.players[p]["hand"] = []
		gm.players[p]["mana"] = 10
	gm.events.clear()
	gm.phase = "main"
	gm.stack.clear()
	gm.priority = ME
	gm.players[ME]["attack_token"] = true
	gm.players[FOE]["attack_token"] = false
	ui._reset_selection()
	return ui

func _cast(ui, id, target = -1):
	ui.game.players[ME]["hand"] = [id]
	ui._refresh()
	ui.use_hand_card(0)
	if target != -1:
		check(ui.selected_hand == 0, id + ": the card waits for its target")
		ui._on_unit(target, ui.game.find_unit(target)["owner"])

# Buffs keep the attack, whatever their speed: a burst buff, a fast one and one that hits everybody.
func test_buff_spells_keep_the_attack():
	for id in ["base:gene_splice", "base:unbroken_promise", "base:forward_march"]:
		var ui = _fight("plan_buff")
		var gm = ui.game
		var a = runner.put(gm, ME, "base:recruit")
		var duel = runner.put(gm, ME, "base:duelist")
		var foe = runner.put(gm, FOE, "base:colossus")
		ui._refresh()
		ui._on_select_all()
		ui.drop_unit_on(duel["uid"], true, foe["uid"], -1)
		var plan = ui.attack_group.duplicate()
		check(plan == {a["uid"]: -1, duel["uid"]: foe["uid"]}, "lined up: " + str(plan))
		var before = gm.power_of(a)
		_cast(ui, id, a["uid"] if id != "base:forward_march" else -1)
		check(gm.players[ME]["hand"].is_empty() and gm.power_of(a) > before, "%s was cast and landed" % id)
		check(ui.attack_group == plan, "%s keeps the attack as it was: %s" % [id, str(ui.attack_group)])
	completed = true

# Only what can no longer happen drops out: a recalled attacker goes, the others and their challenges stay.
func test_a_recalled_or_stunned_unit_drops_out_alone():
	var ui = _fight("plan_recall")
	var gm = ui.game
	var a = runner.put(gm, ME, "base:recruit")
	var duel = runner.put(gm, ME, "base:duelist")
	var b = runner.put(gm, ME, "base:recruit")
	var foe = runner.put(gm, FOE, "base:colossus")
	ui._refresh()
	ui._on_select_all()
	ui.drop_unit_on(duel["uid"], true, foe["uid"], -1)
	_cast(ui, "base:homeward", a["uid"])
	check(gm.find_unit(a["uid"]) == null, "the unit was recalled")
	check(ui.attack_group == {duel["uid"]: foe["uid"], b["uid"]: -1}, "only it left the attack: " + str(ui.attack_group))
	# the challenged enemy leaves: its challenger attacks on, with nobody to fight
	_cast(ui, "base:homeward", foe["uid"])
	check(ui.attack_group == {duel["uid"]: -1, b["uid"]: -1}, "the challenged enemy is gone, the attack stays: " + str(ui.attack_group))
	b["stunned"] = true
	ui._advance()
	check(ui.attack_group == {duel["uid"]: -1}, "a stunned unit drops out: " + str(ui.attack_group))
	# and what is left can really attack
	ui._on_attack()
	check(gm.history.any(func(h): return h["type"] == "attack" and h["player"] == ME and h["attackers"].size() == 1), "ATTACK sends it")
	check(ui.attack_group.is_empty(), "the attack made, the line-up is empty")
	completed = true

# A Challenger given for this round by a spell can be used at once, on the attack that was already lined up.
func test_a_spell_that_gives_challenger_joins_the_line_up():
	var ui = _fight("plan_grant")
	var gm = ui.game
	var a = runner.put(gm, ME, "base:recruit")
	var foe = runner.put(gm, FOE, "base:recruit")
	ui._refresh()
	ui._on_select_all()
	check(ui._unit_mark(foe, FOE) == "none", "nobody can pull the enemy yet")
	_cast(ui, "base:rivals_call", a["uid"])
	check(ui.attack_group == {a["uid"]: -1}, "still attacking")
	check(ui._unit_mark(foe, FOE) == "target", "now the enemy glows")
	completed = true

# Units, taking a move back and putting a card back keep it too; passing the turn and a new round do not.
func test_what_else_keeps_or_ends_the_line_up():
	var ui = _fight("plan_keep")
	var gm = ui.game
	var a = runner.put(gm, ME, "base:recruit")
	ui._refresh()
	ui._on_select_all()
	_cast(ui, "base:recruit")
	check(gm.players[ME]["board"].size() == 2 and ui.attack_group == {a["uid"]: -1}, "a unit played: the attack stays")
	gm.players[ME]["hand"] = ["base:gene_splice"]
	ui._refresh()
	ui.use_hand_card(0)
	check(ui.selected_hand == 0, "a spell is picked")
	ui._on_clear()
	check(ui.selected_hand == -1 and ui.attack_group == {a["uid"]: -1}, "CANCEL puts the spell back, not the attackers")
	ui._on_clear()
	check(ui.attack_group.is_empty(), "Clear with no card picked still sends them home")
	ui._on_select_all()
	ui._screen_part()._on_clear_and_pass()
	check(ui.attack_group.is_empty(), "passing the turn ends it")
	gm.priority = ME
	gm.phase = "main"
	gm.players[ME]["attack_token"] = true
	ui.attack_group = {a["uid"]: -1}
	ui._board_part().plan.tidy()
	check(ui.attack_group.size() == 1, "a new line-up stands")
	gm.round_num += 1
	ui._board_part().plan.tidy()
	check(ui.attack_group.is_empty(), "a new round starts with an empty one")
	completed = true

# The same for blocks: a buff cast while you choose blockers keeps the blocks.
func test_buffs_keep_the_blocks():
	var ui = _fight("plan_block")
	var gm = ui.game
	var a = runner.put(gm, ME, "base:recruit")
	var foe = runner.put(gm, FOE, "base:recruit")
	gm.priority = FOE
	gm.players[FOE]["attack_token"] = true
	gm.players[ME]["attack_token"] = false
	check(gm.apply({"type": "attack", "player": FOE, "attackers": [{"attacker": foe["uid"]}]}), "the enemy attacks")
	ui._refresh()
	ui.drop_unit_on(a["uid"], true, -1, foe["uid"])
	check(ui.blocks == {foe["uid"]: a["uid"]}, "a block is lined up")
	_cast(ui, "base:gene_splice", a["uid"])
	check(ui.blocks == {foe["uid"]: a["uid"]}, "the buff keeps it: " + str(ui.blocks))
	ui._on_confirm_blocks()
	check(ui.blocks.is_empty(), "blocks made, the line-up is empty")
	completed = true

# Everyone at once, then the enemies onto the units that can pull them.
func test_grab_all_then_drag_enemies_onto_challengers():
	var ui = _fight("plan_pairs")
	var gm = ui.game
	var plan = ui._board_part().plan
	var plain = runner.put(gm, ME, "base:recruit")
	var d1 = runner.put(gm, ME, "base:duelist")
	var d2 = runner.put(gm, ME, "base:duelist")
	var lazy = runner.put(gm, ME, "base:recruit")
	lazy["stunned"] = true
	var f1 = runner.put(gm, FOE, "base:recruit")
	var f2 = runner.put(gm, FOE, "base:colossus")
	ui._refresh()
	var all = [plain["uid"], d1["uid"], d2["uid"]]
	check(plan.row_units(false) == all, "the empty table takes along everyone who can attack")
	check(ui.lane_rows[ME].find_children("*", "Label", true, false).any(func(l): return l.text.contains("SWIPE UP")), "the lane says so")
	check(ui.screen_root.find_children("*", "Button", true, false).all(func(b): return not b.text.to_lower().contains("all")), "no attack-all button")
	check(plan.zone_text(all).contains("ALL 3"), "the lane says how many")
	check(plan.drop_many([plain["uid"]], true) and plan.row_units(true) == [plain["uid"]], "a lane with somebody in it holds only them")
	check(ui.screen_root.find_children("*", "Button", true, false).all(func(b): return not b.text.to_lower().contains("select all")), "and no Select all beside the ring")
	check(plan.drop_many(all, true) and ui.attack_group.keys() == all, "dropped in the lane they all attack")
	check(ui._prompt().contains("enemy onto"), "then the prompt asks for the enemies: " + ui._prompt())
	check(ui._unit_mark(f1, FOE) == "target" and ui._unit_mark(f2, FOE) == "target", "and they glow")
	check(plan.pullers(f1["uid"]) == [d1["uid"], d2["uid"]], "only the Challengers can take one")
	check(not plan.drop_foe_on(f1["uid"], plain["uid"]) and ui.message.contains("no Challenger"), "a plain unit can't: " + ui.message)
	check(plan.drop_foe_on(f1["uid"], d1["uid"]) and ui.attack_group[d1["uid"]] == f1["uid"], "the first Challenger takes the first enemy")
	check(plan.drop_foe_on(f2["uid"], d2["uid"]) and ui.attack_group[d2["uid"]] == f2["uid"], "the second takes the other")
	check(not ui._prompt().contains("enemy onto"), "all chosen: the prompt stops asking")
	check(plan.drop_foe_on(f1["uid"], d2["uid"]) and ui.attack_group[d2["uid"]] == f1["uid"] and ui.attack_group[d1["uid"]] == f2["uid"], "dragged across, the two change places")
	ui._on_unit(d1["uid"], ME)
	ui._on_unit(f1["uid"], FOE)
	check(ui.attack_group[d1["uid"]] == f1["uid"] and ui.attack_group[d2["uid"]] == f2["uid"], "tapping an enemy another Challenger holds changes them over too")
	ui.drop_unit_on(d1["uid"], true, f2["uid"], -1)
	check(ui.attack_group[d1["uid"]] == f2["uid"] and ui.attack_group[d2["uid"]] == f1["uid"], "and so does dragging the Challenger onto it")
	check(plan.drop_foe_on(f1["uid"], -1, true) and ui.attack_group[d2["uid"]] == -1, "dragged back up it is let go")
	# a Vulnerable enemy goes onto anyone
	f1["keywords"].append("vulnerable")
	check(plan.drop_foe_on(f1["uid"], plain["uid"]) and ui.attack_group[plain["uid"]] == f1["uid"], "a Vulnerable enemy can be given to any attacker")
	check(plan.row_units(true).size() == 3 and plan.drop_many(all, false) and ui.attack_group.is_empty(), "dragged down they all go home")
	# an enemy dropped on a Challenger still at home brings it into the attack
	check(plan.drop_foe_on(f2["uid"], d1["uid"]) and ui.attack_group == {d1["uid"]: f2["uid"]}, "onto a Challenger at home: it joins the attack")
	ui._on_attack()
	check(gm.history.any(func(h): return h["type"] == "attack" and h["attackers"][0].get("challenge", -1) == f2["uid"]), "and ATTACK sends the pair")
	completed = true
