extends "res://tests/suite.gd"
# Playable openings (engagement round 13, 2026-12-12): a third of battles on low-star roads opened with nothing you
# could play in round 1. Adventure battles under the boosted presets now give your side Combat config "open_play":
# an opening hand with nothing at or under the round-1 mana swaps its costliest card for the first such card from
# the top of the deck (Combat._playable_opening, RunPacing.playable_open, enemy rules 9).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunPacing = preload("res://src/adventure/run_pacing.gd")

func _deck() -> Array:
	var deck = ["base:bolt", "base:bolt", "base:bolt", "base:bolt", "base:recruit"]
	for i in range(15):
		deck.append("base:bolt")
	return deck

func test_an_opening_hand_with_no_play_takes_one_from_the_deck():
	var g = Combat.new(db)
	g.setup({"seed": 3, "player": {"cards": _deck(), "no_shuffle": true, "open_play": true}, "enemy": {"cards": _deck(), "no_shuffle": true}})
	var hand = g.players[0]["hand"]
	check(hand.size() == 4 and hand.has("base:recruit"), "the 1-cost card came up (%s)" % str(hand))
	check(g.players[0]["deck"].size() == 16 and g.players[0]["deck"][0] == "base:bolt", "the swapped card went back where it was")
	check(not g.players[1]["hand"].has("base:recruit"), "the enemy's hand is left alone")
	var keep = Combat.new(db)
	var ok = _deck()
	ok[1] = "base:recruit"
	keep.setup({"seed": 3, "player": {"cards": ok, "no_shuffle": true, "open_play": true}, "enemy": {"cards": ok, "no_shuffle": true}})
	check(keep.players[0]["hand"] == ["base:bolt", "base:recruit", "base:bolt", "base:bolt"], "a hand with a play keeps its cards (%s)" % str(keep.players[0]["hand"]))
	completed = true

func test_adventure_battles_turn_it_on_under_power_fantasy():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 11)
	var enc = null
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			enc = n
			break
	run.state["node"] = enc["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	run.state["power_dials"] = {"preset": "base:preset_power_fantasy", "steps": {"base:dial_champions": "power_fantasy"}}
	check(run.encounter_config()["player"].get("open_play", false), "Power Fantasy: playable openings on")
	run.state["power_dials"] = {"preset": "base:preset_balanced", "steps": {"base:dial_champions": "balanced"}}
	check(not run.encounter_config()["player"].get("open_play", false), "Balanced is left alone")
	run.state["power_dials"] = {"preset": "base:preset_power_fantasy", "steps": {"base:dial_champions": "power_fantasy"}}
	run.state["combat"]["enemy_tuning"] = 8
	check(not run.encounter_config()["player"].get("open_play", false), "a battle saved under enemy rules 8 keeps its old deal")
	completed = true

# Round 20 (enemy rules 10): elites and bosses get the same round-1 play; plain fights keep their gentle openings.
func test_elites_and_bosses_open_with_a_play():
	var g = Combat.new(db)
	g.setup({"seed": 3, "player": {"cards": _deck(), "no_shuffle": true}, "enemy": {"cards": _deck(), "no_shuffle": true, "open_play": true}})
	check(g.players[1]["hand"].has("base:recruit"), "the enemy side swaps too (%s)" % str(g.players[1]["hand"]))
	var run = AdventureRun.new(db)
	run.start("base:adv_frostmere", "base:champ_veyra", 11)
	run.state["power_dials"] = {"preset": "base:preset_power_fantasy", "steps": {"base:dial_champions": "power_fantasy"}}
	for kind in ["elite", "boss", "encounter"]:
		var n = null
		for node in run.adventure()["nodes"]:
			if node["type"] == kind and not node.has("secret") and not node.get("enemy", {}).has("hand"):
				n = node
				break
		run.state["node"] = n["id"]
		run.state["status"] = "combat"
		run.state["combat"] = {"seed": 5, "history": []}
		var on = run.encounter_config()["enemy"].get("open_play", false)
		check(on == (kind != "encounter"), "%s: enemy round-1 play %s" % [kind, str(on)])
	run.state["combat"]["enemy_tuning"] = 9
	check(not run.encounter_config()["enemy"].get("open_play", false), "a battle saved under enemy rules 9 keeps its old deal")
	completed = true
