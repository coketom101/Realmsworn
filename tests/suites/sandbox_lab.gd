extends "res://tests/suite.gd"
# Realmsworn 2.0 batch 5: the Battle lab in astralab's sandbox layout (game panel, Board/Hand zones per side,
# a card picker that adds to the aimed zone).

func _find(node, name) -> Variant:
	if node.is_queued_for_deletion():
		return null   # a page redrawn by show() waits to be freed
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func test_picker_adds_to_the_aimed_zone():
	var ui = make_ui(7)
	ui.show_sandbox()
	var sb = ui.sandbox_ui
	sb.reset_config()
	sb.find_text = ""
	sb.find_costs = []
	sb.set_target("player", "board")
	check(_find(ui.screen_root, "GamePanel") != null and _find(ui.screen_root, "Picker") != null, "game panel and card picker are shown")
	check(_find(ui.screen_root, "Zone_player_board") != null and _find(ui.screen_root, "Zone_enemy_hand") != null, "each side has Board and Hand zones")
	var board_ids = sb.pick_ids()
	check(not board_ids.is_empty() and board_ids.all(func(id): return ui.db.cards[id]["type"] in ["unit", "landmark"]), "a board zone is offered units and landmarks only")
	var flow = _find(ui.screen_root, "PickerCards")
	check(flow != null and flow.get_child_count() == min(sb.PICK_MAX, board_ids.size()), "the picker shows at most PICK_MAX cards")
	check(sb.add_picked("base:troll") and sb.config["player"]["board"] == ["base:troll"], "a picked card goes to the aimed zone")
	check(not sb.add_picked("base:bolt"), "a spell cannot go on the board")
	sb.set_target("enemy", "hand")
	check(sb.add_picked("base:bolt") and sb.config["enemy"]["hand"] == ["base:bolt"], "aiming at the enemy's hand sends cards there")
	var zone = _find(ui.screen_root, "Zone_enemy_hand")
	check(zone != null and ui._all_card_widgets(zone).size() == 1, "the zone shows its card")
	for i in range(12):
		sb.add_picked("base:recruit")
	check(sb.config["enemy"]["hand"].size() == sb.LIMITS["hand"], "a zone stops at its limit")
	sb.take_out("enemy", "hand", 0)
	check(sb.config["enemy"]["hand"][0] == "base:recruit" and sb.config["enemy"]["hand"].size() == sb.LIMITS["hand"] - 1, "a placed card can be taken out")
	sb.find_text = "troll"
	sb.find_costs = [5]
	var some = sb.pick_ids()
	check(some.all(func(id): return int(ui.db.cards[id]["cost"]) == 5), "cost chips filter the picker")
	sb.find_text = ""
	sb.find_costs = []
	sb.reset_config()
	completed = true

func test_lab_still_starts_the_battle_it_shows():
	var ui = make_ui(9)
	ui.show_sandbox()
	var sb = ui.sandbox_ui
	sb.reset_config()
	sb.set_target("player", "hand")
	sb.add_picked("base:bolt")
	sb.set_target("player", "board")
	sb.add_picked("base:troll")
	sb.hotseat = false
	sb.seed_value = 3
	sb.start()
	check(ui.screen == "combat" and ui.game.sandbox, "Play starts a sandbox battle")
	check(ui.game.players[0]["hand"].has("base:bolt") and ui.game.players[0]["board"].size() == 1, "with the picked hand and board")
	sb.reset_config()
	completed = true
