extends "res://tests/suite.gd"
# Rule-breaking legendaries (2026-12-07, Thomas's power direction 4; tools/power_rewrites.py): plain-number
# legendaries kept their numbers and gained a rule of their own. Engine rules: keyword_rule buffs.stay,
# spells.double and nexus.shield (vocabulary.gd KEYWORD_RULES), plus a first-play copy and a first-death revive.
const Effects = preload("res://src/engine/effects.gd")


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

func test_thousand_banners_round_buffs_stay():
	var g = _game(["base:power_thousand_banners"])
	check(int(g.players[0]["kw_rules"]["allies"].get("buffs.stay", 0)) == 1, "Thousand Banners sets buffs.stay at Game Start")
	var u = g.summon(0, "base:recruit")
	var before = g.power_of(u)
	Effects.run(g, {"op": "buff", "target": "all_allies", "power": 2, "health": 1, "duration": "round"}, {"player": 0, "source": -1})
	Effects.run(g, {"op": "grant_keyword", "target": "all_allies", "keyword": "quick_attack", "duration": "round"}, {"player": 0, "source": -1})
	check(int(u["power_temp"]) == 0 and g.power_of(u) == before + 2, "a round buff went on for good (+%d)" % (g.power_of(u) - before))
	check(u["keywords"].has("quick_attack"), "a round keyword went on for good")
	# A lowering 'this round' effect is still only for the round.
	Effects.run(g, {"op": "buff", "target": "all_allies", "power": -1, "health": 0, "duration": "round"}, {"player": 0, "source": -1})
	check(int(u["power_temp"]) == -1, "a round debuff still fades")
	# The enemy side has no such rule.
	var foe = g.summon(1, "base:recruit")
	Effects.run(g, {"op": "buff", "target": "all_allies", "power": 2, "health": 0, "duration": "round"}, {"player": 1, "source": -1})
	check(int(foe["power_temp"]) == 2, "the enemy's round buffs still fade")
	completed = true

func test_mana_wellspring_doubles_spell_damage():
	var g = _game(["base:power_mana_wellspring"])
	var foe = g.summon(1, "base:recruit")
	foe["health"] = 20
	Effects.run(g, {"op": "damage", "target": "all_enemies", "amount": 2}, {"player": 0, "source": -1, "spell": true})
	check(int(foe["damage"]) == 4, "a 2-damage spell deals 4 (dealt %d)" % int(foe["damage"]))
	Effects.run(g, {"op": "damage", "target": "all_enemies", "amount": 2}, {"player": 0, "source": -1})
	check(int(foe["damage"]) == 6, "damage that isn't a spell stays 2")
	completed = true

func test_undying_ember_nexus_holds_once():
	var g = _game(["base:power_undying_ember"])
	check(int(g.players[0].get("heart_shield", 0)) == 1, "Undying Ember gives one shield")
	g.damage_nexus(0, 999)
	check(int(g.players[0]["nexus"]) == 1, "the killing blow leaves the Nexus at 1")
	g.damage_nexus(0, 5)
	check(int(g.players[0]["nexus"]) == 0, "the next one lands")
	completed = true

func test_gravekeepers_lantern_first_death_returns():
	var g = _game(["base:power_gravekeepers_lantern"])
	var u = g.summon(0, "base:recruit")
	var n = g.players[0]["board"].size()
	Effects.run(g, {"op": "kill", "target": "all_allies"}, {"player": 0, "source": -1})
	g._check_deaths()
	g._resolve_events()
	check(g.players[0]["board"].size() == n, "the first ally to die comes straight back (%d on board)" % g.players[0]["board"].size())
	Effects.run(g, {"op": "kill", "target": "all_allies"}, {"player": 0, "source": -1})
	g._check_deaths()
	g._resolve_events()
	check(g.players[0]["board"].size() == n - 1, "a second death the same round stays dead")
	completed = true

func test_infinite_library_copies_the_first_play():
	var g = _game(["base:power_infinite_library"])
	var hand = g.players[0]["hand"].size()
	g._count(0, "cards_played_round", 1)
	_fire(g, 0, "card_played", {"event_unit": -1, "event_card": "base:recruit"})
	check(g.players[0]["hand"].size() == hand + 1, "the first card played comes back as a copy")
	g._count(0, "cards_played_round", 1)
	_fire(g, 0, "card_played", {"event_unit": -1, "event_card": "base:recruit"})
	check(g.players[0]["hand"].size() == hand + 1, "the second doesn't")
	completed = true

func test_eternal_light_nexus_tough():
	var g = _game(["astra_elight:power_eternal_light"])
	var before = int(g.players[0]["nexus"])
	g.damage_nexus(0, 3)
	check(int(g.players[0]["nexus"]) == before - 2, "a 3-damage hit takes 2 (%d -> %d)" % [before, int(g.players[0]["nexus"])])
	g.damage_nexus(0, 1)
	check(int(g.players[0]["nexus"]) == before - 2, "a 1-damage hit does nothing")
	var foe = int(g.players[1]["nexus"])
	g.damage_nexus(1, 3)
	check(int(g.players[1]["nexus"]) == foe - 3, "the enemy Nexus takes the full hit")
	completed = true

func test_sun_god_round_start_twice():
	var g = _game(["beyond:power_sun_god_ascendant"])
	check(int(g.players[0].get("echo", {}).get("round_start", 0)) == 1, "Sun God Ascendant echoes Round Start")
	var u = g.summon(0, "base:recruit")
	var before = g.power_of(u)
	g._broadcast(0, "round_start", {})
	g._resolve_events()
	check(g.power_of(u) == before + 4, "its own +2|+2 lands twice (+%d)" % (g.power_of(u) - before))
	completed = true

func test_giants_footfall_overwhelm_rule():
	var g = _game(["base:power_giants_footfall"])
	check(int(g.players[0]["kw_rules"]["allies"].get("overwhelm.extra", 0)) == 2, "Giant's Footfall makes Overwhelm 2 stronger")
	completed = true

func test_vein_of_plenty_pays_more_gold():
	var d = runner.bundled_db()
	var pw = d.powers.get("beyond:power_mother_lode", {})
	check(int(pw.get("run", {}).get("gold_percent", 0)) == 50, "Vein of Plenty adds 50% battle gold")
	completed = true
