extends "res://tests/suite.gd"
# Hellbreak (2026-12-07): Hellforged Arms engine words. Op throw_equipment (an ally throws its equipment at an enemy
# for the equipment's Power, `then` on each hit, back to hand unless kept or return_on_throw), op equip_from_hand (Hot
# Swap: equip a card from hand for free, the old one goes back, counter equip_swaps), and event_card on on_equip /
# ally_equipped. Base cards only, so the suite runs without the pack.
const Effects = preload("res://src/engine/effects.gd")

func _game():
	var g = Combat.new(db, 11)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func test_throw_hits_for_the_equipment_power_and_goes_back_to_hand():
	var g = _game()
	var me = runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:recruit")
	var big = runner.put(g, 1, "base:recruit")
	big["health"] = 9
	g.equip(me, "base:dueling_sabre")
	g.events.clear()
	Effects.run(g, {"op": "throw_equipment", "target": "chosen", "bonus": 1,
		"then": [{"op": "stun", "target": "event_unit"}]}, {"player": 0, "source": me["uid"], "target": big["uid"]})
	g._resolve_events()
	check(big["damage"] == 3, "the sabre (2 Power) + bonus 1 hit for 3: %d" % big["damage"])
	check(big["stunned"], "the `then` effects ran on the unit hit")
	check(foe["damage"] == 0, "only the target was hit")
	check(me["equip"] == "", "the thrower no longer carries it")
	check(g.players[0]["hand"].has("base:dueling_sabre"), "it went back to hand: %s" % [g.players[0]["hand"]])
	check(int(g.players[0]["counters"].get("throws", 0)) == 1, "throws counted")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_throw_keep_and_nothing_to_throw():
	var g = _game()
	var me = runner.put(g, 0, "base:recruit")
	var bare = runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:recruit")
	foe["health"] = 9
	g.equip(me, "base:iron_edge")
	Effects.run(g, {"op": "throw_equipment", "keep": true}, {"player": 0, "source": me["uid"]})
	check(foe["damage"] == 2, "thrown at the strongest enemy by default: %d" % foe["damage"])
	check(me["equip"] == "base:iron_edge", "keep: it flew back to the thrower")
	Effects.run(g, {"op": "throw_equipment"}, {"player": 0, "source": bare["uid"]})
	check(foe["damage"] == 2, "a unit without equipment throws nothing")
	check(int(g.players[0]["counters"].get("throws", 0)) == 1, "only the real throw counted")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_throw_trigger_and_kill():
	var g = _game()
	var me = runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:recruit")
	g.players[0]["powers"].append("t_throw")
	g.db.powers["t_throw"] = {"id": "t_throw", "name": "Throw test", "text": "", "abilities": [
		{"trigger": "ally_throws", "effects": [{"op": "add_counter", "counter": "seen_throws", "amount": 1}],
		 "conditions": [{"type": "event_card_is", "card": "base:fang"}]}]}
	g.equip(me, "base:fang")
	Effects.run(g, {"op": "throw_equipment", "into": "destroy"}, {"player": 0, "source": me["uid"]})
	g._check_deaths()
	g._resolve_events()
	check(g.find_unit(foe["uid"]) == null, "the 1-Health enemy died to the throw")
	check(int(g.players[0]["counters"].get("seen_throws", 0)) == 1, "ally_throws carries the equipment as event_card")
	check(not g.players[0]["hand"].has("base:fang"), "into destroy: gone for good")
	g.db.powers.erase("t_throw")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_equip_from_hand_swaps_and_counts():
	var g = _game()
	var me = runner.put(g, 0, "base:recruit")
	g.players[0]["hand"] = ["base:iron_edge", "base:spark", "base:fang", "base:grappling_hook"]
	Effects.run(g, {"op": "equip_from_hand"}, {"player": 0, "source": me["uid"]})
	check(me["equip"] == "base:fang", "the costliest equipment went on: %s" % me["equip"])
	check(int(g.players[0]["counters"].get("equip_swaps", 0)) == 0, "a first equip is not a swap")
	Effects.run(g, {"op": "equip_from_hand", "pick": "cheapest"}, {"player": 0, "source": me["uid"]})
	check(me["equip"] == "base:iron_edge", "then the cheapest: %s" % me["equip"])
	check(g.players[0]["hand"].has("base:fang"), "the old one went back to hand")
	check(int(g.players[0]["counters"].get("equip_swaps", 0)) == 1, "the swap counted")
	# The fang came back this round, so it is locked: the next swap takes the grappling hook.
	Effects.run(g, {"op": "equip_from_hand"}, {"player": 0, "source": me["uid"]})
	check(me["equip"] == "base:grappling_hook", "a copy played this round is skipped: %s" % me["equip"])
	g.players[0]["hand"] = ["base:spark"]
	Effects.run(g, {"op": "equip_from_hand"}, {"player": 0, "source": me["uid"]})
	check(me["equip"] == "base:grappling_hook", "no equipment in hand: nothing changes")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_ally_equipped_carries_the_equipment():
	var g = _game()
	var me = runner.put(g, 0, "base:recruit")
	g.players[0]["powers"].append("t_equip")
	g.db.powers["t_equip"] = {"id": "t_equip", "name": "Equip test", "text": "", "abilities": [
		{"trigger": "ally_equipped", "effects": [{"op": "add_counter", "counter": "sabres", "amount": 1}],
		 "conditions": [{"type": "event_card_is", "card": "base:dueling_sabre"}]}]}
	g.equip(me, "base:iron_edge")
	g._resolve_events()
	g.equip(me, "base:dueling_sabre")
	g._resolve_events()
	check(int(g.players[0]["counters"].get("sabres", 0)) == 1, "event_card is the equipment just put on")
	g.db.powers.erase("t_equip")
	completed = true

func test_stat_equipped_value():
	var g = _game()
	var me = runner.put(g, 0, "base:recruit")
	var v = {"stat": "equipped", "of": "self"}
	check(Effects.value(g, v, {"player": 0, "source": me["uid"]}) == 0, "bare unit reads 0")
	g.equip(me, "base:iron_edge")
	check(Effects.value(g, v, {"player": 0, "source": me["uid"]}) == 1, "equipped unit reads 1")
	completed = true
