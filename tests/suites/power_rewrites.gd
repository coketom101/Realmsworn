extends "res://tests/suite.gd"
# Adventure power repeat clean-up (2026-12-07, Thomas's power direction 2; tools/power_rewrites.py): powers that
# read like another power, relic, item or Mark got an effect of their own. These play a few of the new ones.


func _game(powers, seed_value = 11):
	var d = runner.bundled_db()
	var g = Combat.new(d, seed_value)
	var cards = []
	while cards.size() < 30:
		cards.append("base:recruit")
	g.setup({"player": {"cards": cards, "powers": powers}, "enemy": {"cards": cards.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _fire(g, p, trigger, info):
	g._broadcast(p, trigger, info)
	g._resolve_events()

# The first follower card in the bundled content that passes `ok`.
func _find(g, ok: Callable) -> String:
	var ids = g.db.cards.keys()
	ids.sort()
	for id in ids:
		var c = g.db.cards[id]
		if c.get("type", "") == "unit" and not c.get("champion", false) and not c.get("token", false) and ok.call(c):
			return id
	return ""

func test_rewritten_powers_load_with_their_new_text():
	var d = runner.bundled_db()
	var want = {
		"base:power_blood_moon_pact": "double its Power",
		"base:power_trampling_hooves": "have Overwhelm",
		"astra_rev:power_revelation_eye": "Silence it",
		"base:power_echoing_choir": "free copy",
		"beyond:power_mountain_feast": "When a Drake attacks",
		"hellbreak:power_night_shift": "When an ally kills a unit",
		"beyond:power_fortune_tent": "Round End",
	}
	for id in want:
		check(d.powers.has(id), "%s loads" % id)
		if d.powers.has(id):
			check(str(d.powers[id].get("text", "")).contains(want[id]), "%s has its new text (%s)" % [id, d.powers[id].get("text", "")])
	var tent = d.powers.get("beyond:power_fortune_tent", {})
	check(tent.get("abilities", []).size() > 0 and tent["abilities"][0]["trigger"] == "round_end", "Fortune Tent moved to Round End")
	completed = true

func test_blood_moon_pact_doubles_the_survivor():
	var g = _game(["base:power_blood_moon_pact"])
	var u = g.summon(0, "base:recruit")
	u["power"] = 3
	_fire(g, 0, "ally_survives_damage", {"event_unit": u["uid"]})
	check(g.power_of(u) == 6, "Blood Moon Pact doubles its Power (3 -> %d)" % g.power_of(u))
	completed = true

func test_trampling_hooves_on_big_allies():
	var g = _game(["base:power_trampling_hooves"])
	var big = g.summon(0, "base:recruit")
	big["power"] = 6
	var small = g.summon(0, "base:recruit")
	small["power"] = 2
	_fire(g, 0, "ally_attacks", {"event_unit": big["uid"]})
	_fire(g, 0, "ally_attacks", {"event_unit": small["uid"]})
	check(g.has_kw(big, "overwhelm"), "a 6-Power attacker gets Overwhelm")
	check(not g.has_kw(small, "overwhelm"), "a 2-Power attacker doesn't")
	completed = true

func test_revelation_eye_silences_big_enemy_plays():
	var g = _game(["astra_rev:power_revelation_eye"])
	var id = _find(g, func(c): return int(c.get("cost", 0)) >= 4)
	check(id != "", "found a 4+ cost follower")
	var foe = g.summon(1, id)
	_fire(g, 0, "enemy_plays", {"event_unit": foe["uid"], "event_card": id})
	check(foe["silenced"], "Eye of Revelation silences an enemy unit that costs 4 or more")
	var cheap_id = _find(g, func(c): return int(c.get("cost", 0)) <= 2)
	var cheap = g.summon(1, cheap_id)
	_fire(g, 0, "enemy_plays", {"event_unit": cheap["uid"], "event_card": cheap_id})
	check(not cheap["silenced"], "but not a cheap one")
	completed = true

func test_echoing_choir_copy_is_free():
	var g = _game(["base:power_echoing_choir"])
	var spell = ""
	var ids = g.db.cards.keys()
	ids.sort()
	for id in ids:
		var c = g.db.cards[id]
		if c.get("type", "") == "spell" and int(c.get("cost", 0)) >= 3 and c.get("collectible", true):
			spell = id
			break
	var before = g.players[0]["hand"].size()
	_fire(g, 0, "spell_cast", {"event_card": spell})
	check(g.players[0]["hand"].size() == before + 1, "Echoing Choir adds a copy to hand")
	if g.players[0]["hand"].size() == before + 1:
		var copy = g.players[0]["hand"][-1]
		check(int(g.card(copy).get("cost", -1)) == 0, "the copy of %s costs 0 (%s)" % [spell, copy])
	completed = true

func test_hoarfrost_kin_on_rimeborn_attacks():
	var g = _game(["base:power_hoarfrost_kin"])
	var rime = _find(g, func(c): return c.get("subtypes", []).has("rimeborn"))
	check(rime != "", "found a Rimeborn follower")
	var ally = g.summon(0, rime)
	var foe = g.summon(1, "base:recruit")
	_fire(g, 0, "ally_attacks", {"event_unit": ally["uid"]})
	check(foe["frozen"], "a Rimeborn attacking Frostbites the strongest enemy")
	completed = true
