extends "res://tests/suite.gd"
# Realmsworn 2.0 batch 5: the tutorial coach rings what it is talking about (astralab's tutorial highlight).
const Tutorial = preload("res://src/tutorial/tutorial.gd")

func _find(node, name) -> Variant:
	if node.is_queued_for_deletion():
		return null
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func test_points_follow_the_step():
	check(Tutorial.point_of({"wait": "play_unit", "text": "Summon it"}) == "hand", "playing a card points at the hand")
	check(Tutorial.point_of({"wait": "pass", "text": "Pass"}) == "ring", "passing points at the ring")
	check(Tutorial.point_of({"wait": "nexus_damage"}) == "enemy_nexus", "Nexus damage points at the enemy Nexus")
	check(Tutorial.point_of({"wait": "continue", "text": "The sword token beside YOU"}) == "token", "talk of the token points at it")
	check(Tutorial.point_of({"wait": "continue", "text": "Each round you gain a mana gem"}) == "mana", "talk of mana points at the gems")
	check(Tutorial.point_of({"wait": "win", "text": "Win the game"}) == "", "a plain goal points at nothing")
	check(Tutorial.point_of({"wait": "pass", "point": ""}) == "", "a step can turn its pointer off")
	check(Tutorial.point_of({"wait": "win", "point": "board"}) == "board", "or name it")
	for l in Tutorial.lessons():
		for s in l.get("steps", []):
			check(Tutorial.POINTS.has(Tutorial.point_of(s)), "%s: a known point" % l["id"])
	completed = true

func test_coach_ring_on_the_table():
	var ui = make_ui(3)
	ui.start_tutorial("summoning")
	check(ui.tutorial != null and ui.screen == "combat", "the first lesson starts")
	var ring = _find(ui.screen_root, "CoachPoint")
	check(ring != null and is_same(ring.target, ui.mana_widgets[ui.ME]), "the welcome step rings your mana")
	check(_find(ui.screen_root, "CoachPanel") != null and _find(ui.screen_root, "CoachPanel").position.x >= ui.LEFT_W, "the coach sits over the table, clear of the Nexus column")
	ui.on_tutorial_continue()
	var hand = _find(ui.screen_root, "CoachPoint")
	check(hand != null and hand.target is Array and hand.target.size() == ui.hand_widgets.size(), "the next step rings the hand")
	ui.tutorial = null
	completed = true
