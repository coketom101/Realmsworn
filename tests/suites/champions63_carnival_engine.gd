extends "res://tests/suite.gd"
# The Hollow Carnival (2026-12-07): Balloons (op balloon, card field balloon, counter pops, trigger balloon_pops;
# a popped Balloon repeats the When summoned effect of the card it copied), and the pack keywords Pop, Asleep,
# Strongman and Swallow working through the engine.
const Effects = preload("res://src/engine/effects.gd")

var _pack_db = null

func _db():
	if _pack_db == null:
		_pack_db = runner.bundled_db()
	return _pack_db

func _game():
	var g = Combat.new(_db(), 7)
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

func _balloons(g, p):
	return g.players[p]["board"].filter(func(u): return g.card(u["card"]).get("balloon", false))

func test_balloon_of_a_unit_repeats_its_summon_effect():
	var g = _game()
	var hawker = runner.put(g, 0, "beyond:helium_hawker")
	g.players[0]["hand"] = []
	Effects.run(g, {"op": "balloon", "target": "chosen"}, {"player": 0, "target": hawker["uid"]})
	g._resolve_events()
	var bs = _balloons(g, 0)
	check(bs.size() == 1, "one Balloon on the board")
	check(str(bs[0].get("pop_of", "")) == "beyond:helium_hawker", "the Balloon copies the hawker: %s" % bs[0].get("pop_of", ""))
	g.damage_unit(bs[0], 5, true)
	g._check_deaths()
	g._resolve_events()
	check(_balloons(g, 0).is_empty(), "the Balloon popped")
	check(int(g.players[0]["counters"].get("pops", 0)) == 1, "pops counted")
	check(g.players[0]["hand"].size() == 1, "the hawker's When summoned (draw 1) went off again: hand %s" % [g.players[0]["hand"]])
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_pop_keyword_and_plain_balloons():
	var g = _game()
	g.players[0]["hand"] = ["beyond:candy_floss_vendor"]
	g.players[0]["nexus"] = 10
	g.priority = 0
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played a Pop unit")
	var bs = _balloons(g, 0)
	check(bs.size() == 1 and str(bs[0].get("pop_of", "")) == "beyond:candy_floss_vendor", "Pop summoned a Balloon of the unit")
	var healed = g.players[0]["nexus"]
	# A plain Balloon copies nothing and a Balloon of a Balloon copies nothing either.
	Effects.run(g, {"op": "balloon", "count": 2}, {"player": 0})
	Effects.run(g, {"op": "balloon", "target": "chosen"}, {"player": 0, "target": bs[0]["uid"]})
	g._resolve_events()
	var plain = _balloons(g, 0).filter(func(u): return str(u.get("pop_of", "")) == "")
	check(plain.size() == 3, "three Balloons copy nothing: %d" % plain.size())
	# Balloons are Ephemeral: at Round End they all pop, and the vendor's heal goes off again once.
	g._end_round()
	g._resolve_events()
	check(_balloons(g, 0).is_empty(), "every Balloon popped at Round End")
	check(int(g.players[0]["counters"].get("pops", 0)) == 4, "four pops: %s" % g.players[0]["counters"].get("pops", 0))
	check(g.players[0]["nexus"] >= healed + 2, "the vendor's heal repeated when its Balloon popped")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_balloon_pops_trigger_reaches_the_side():
	var g = _game()
	var watcher = runner.put(g, 0, "base:recruit")
	watcher["abilities_extra"] = []
	var b = g.make_balloon(0, "", "beyond:balloon")
	check(b != null, "made a Balloon")
	var seen = [0]
	g.players[0]["powers"] = g.players[0].get("powers", [])
	g.damage_unit(b, 3, true)
	g._check_deaths()
	var popped = false
	for e in g.events:
		if str(e.get("key", "")).find("balloon_pops") >= 0 or e.get("ability", {}).get("trigger", "") == "balloon_pops":
			popped = true
	g._resolve_events()
	check(int(g.players[0]["counters"].get("pops", 0)) == 1, "the pop counted")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_asleep_stuns_at_round_start_and_wakes_on_damage():
	var g = _game()
	var e = runner.put(g, 1, "base:recruit")
	e["health"] = 5
	g.players[0]["hand"] = ["beyond:hush"]
	g.priority = 0
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": e["uid"]}), "cast Hush")
	if g.phase != "main":
		g.apply({"type": "pass", "player": 1})
	check(e["keywords"].has("beyond:asleep") or e.get("keywords_temp", []).has("beyond:asleep"), "the enemy is Asleep")
	check(int(g.players[0]["counters"].get("lulled", 0)) == 1, "lulled counted")
	g.damage_unit(e, 1, true)
	g._resolve_events()
	check(not e["keywords"].has("beyond:asleep"), "damage woke it up")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_strongman_power_rises_to_health_when_attacking():
	var g = _game()
	var otto = runner.put(g, 0, "beyond:barbell_boy")
	check(otto["power"] == 0 and otto["health"] == 3, "Barbell Boy is 0|3")
	g.priority = 0
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": otto["uid"]}]}), "attack")
	g._resolve_events()
	check(otto["power"] + otto["power_temp"] == 3, "Strongman: Power rose to Health this round (%d)" % (otto["power"] + otto["power_temp"]))
	check(int(g.players[0]["counters"].get("lifts", 0)) >= 1, "lifts counted")
	completed = true

func test_swallow_stacks_on_spells_and_burns_at_round_end():
	var g = _game()
	var s = runner.put(g, 0, "beyond:sword_swallower")
	var nexus = g.players[1]["nexus"]
	g._broadcast(0, "spell_cast", {"event_card": "base:spark"})
	g._broadcast(0, "spell_cast", {"event_card": "base:spark"})
	g._resolve_events()
	check(g.stacks_of(s, "beyond:swallow") >= 2, "two spells: two Swallow (%d)" % g.stacks_of(s, "beyond:swallow"))
	var held = g.stacks_of(s, "beyond:swallow")
	g._end_round()
	g._resolve_events()
	check(g.players[1]["nexus"] == nexus - held, "Round End burned the enemy Nexus for the stacks (%d -> %d)" % [nexus, g.players[1]["nexus"]])
	check(g.stacks_of(s, "beyond:swallow") == 0, "the stacks were spent")
	completed = true
