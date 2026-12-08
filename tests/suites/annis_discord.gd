extends "res://tests/suite.gd"
# Annis Blackmere, the Drowned Mirror (tools/champions63/annis.py, 2026-12-08): op discord (the strongest enemy makes
# a free attack on another random enemy, which strikes back; Mirror Law doubles the first strike; kills count
# discord_kills and fire discord_kill), op distort (a copy of an enemy card wearing the Distorted item: +2|+2, a random
# keyword, and it fights its original when summoned), target copied_enemy.
const Effects = preload("res://src/engine/effects.gd")
const X = "expansion1:"

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game(d):
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func play(gm, id, target = -1):
	gm.players[0]["hand"] = [id]
	gm.priority = 0
	var ok = gm.apply({"type": "play", "player": 0, "index": 0, "target": target})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func foe(gm, p, h):
	var u = runner.put(gm, 1, "base:recruit")
	u["power"] = p
	u["health"] = h
	return u

func ctr(gm, name):
	return int(gm.players[0]["counters"].get(name, 0))

func test_discord_makes_the_strongest_enemy_fight_another():
	var gm = game(bdb())
	var big = foe(gm, 5, 9)
	var small = foe(gm, 2, 3)
	var token = gm.players[0]["attack_token"]
	Effects.run_list(gm, [{"op": "discord"}], {"player": 0, "source": -1})
	gm._check_deaths()
	check(gm.find_unit(small["uid"]) == null, "the strongest enemy killed the other enemy")
	check(gm.find_unit(big["uid"]) != null and gm.health_of(big) == 9, "a dead victim strikes nothing back")
	check(ctr(gm, "discord_kills") == 1, "the kill counts (%d)" % ctr(gm, "discord_kills"))
	check(gm.players[0]["attack_token"] == token, "Discord is the enemies' attack, not yours")
	# a survivor strikes back
	var gm2 = game(bdb())
	var a = foe(gm2, 3, 9)
	var b = foe(gm2, 2, 9)
	Effects.run_list(gm2, [{"op": "discord"}], {"player": 0, "source": -1})
	check(gm2.health_of(b) == 6 and gm2.health_of(a) == 7, "struck and struck back (%d, %d)" % [gm2.health_of(b), gm2.health_of(a)])
	# a lone enemy has nobody to fight; your own units are never touched
	var gm3 = game(bdb())
	var lone = foe(gm3, 4, 4)
	var mine = runner.put(gm3, 0, "base:recruit")
	var mh = gm3.health_of(mine)
	Effects.run_list(gm3, [{"op": "discord"}], {"player": 0, "source": -1})
	check(gm3.health_of(lone) == 4 and gm3.health_of(mine) == mh, "nothing happens with one enemy")
	check(str(gm.error) == "" and str(gm2.error) == "" and str(gm3.error) == "", "no engine errors")
	completed = true

func test_mirror_law_strikes_twice_and_feud_hits_everyone():
	var gm = game(bdb())
	gm.players[0]["counters"]["discord_double"] = 1
	var a = foe(gm, 3, 20)
	var b = foe(gm, 1, 20)
	Effects.run_list(gm, [{"op": "discord"}], {"player": 0, "source": -1})
	check(gm.health_of(b) == 14, "Mirror Law: two strikes (%d)" % gm.health_of(b))
	var gm2 = game(bdb())
	var units = [foe(gm2, 2, 20), foe(gm2, 2, 20), foe(gm2, 2, 20)]
	Effects.run_list(gm2, [{"op": "discord", "fighter": "all_enemies"}], {"player": 0, "source": -1})
	var lost = 0
	for u in units:
		lost += 20 - gm2.health_of(u)
	check(lost == 6, "every enemy strikes once, no strike back (%d)" % lost)
	completed = true

func test_distorted_copy_is_stronger_and_fights_its_original():
	var gm = game(bdb())
	var orig = foe(gm, 3, 3)
	Effects.run_list(gm, [{"op": "distort", "item": X + "item_distorted"}], {"player": 0, "source": -1})
	var hand = gm.players[0]["hand"]
	check(hand.size() == 1 and gm.db.base_of(hand[0]) == "base:recruit", "a copy of the enemy card in hand: %s" % [hand])
	check(hand.size() == 1 and gm.db.items_on(hand[0]).has(X + "item_distorted"), "it wears Distorted")
	if hand.size() == 1:
		var info = gm.card(hand[0])
		var base = gm.card("base:recruit")
		check(int(info["power"]) == int(base["power"]) + 2 and int(info["health"]) == int(base["health"]) + 2, "+2|+2")
	gm.priority = 0
	check(gm.apply({"type": "play", "player": 0, "index": 0, "target": -1}), "play the copy")
	var copy = gm.players[0]["board"].back() if not gm.players[0]["board"].is_empty() else null
	check(copy != null, "the copy is on the board")
	if copy != null:
		var gained = 0
		for k in ["overwhelm", "quick_attack", "tough", "challenger", "lifesteal", "regeneration", "fearsome"]:
			if gm.has_kw(copy, k):
				gained += 1
		check(gained >= 1, "a random keyword")
		check(gm.has_kw(copy, X + "distorted"), "marked Distorted")
	gm._check_deaths()
	check(gm.find_unit(orig["uid"]) == null, "the copy fought and killed its original")
	check(ctr(gm, "annis_distorted") == 1, "Distorted card counted for Annis")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_changeling_becomes_the_strongest_enemy():
	var gm = game(bdb())
	var orig = foe(gm, 1, 9)
	check(play(gm, X + "mere_changeling"), "play Mere Changeling")
	var me = gm.players[0]["board"].back() if not gm.players[0]["board"].is_empty() else null
	check(me != null and gm.db.base_of(me["card"]) == "base:recruit", "it became a copy of the enemy")
	check(gm.health_of(orig) < 9, "and fought its original")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_annis_levels_and_spoils_of_spite():
	var gm = game(bdb())
	foe(gm, 2, 2)
	foe(gm, 9, 9)
	check(play(gm, X + "annis"), "play Annis")
	var hand = gm.players[0]["hand"]
	check(hand.size() == 1 and gm.db.items_on(hand[0]).has(X + "item_distorted"), "she creates a Distorted copy: %s" % [hand])
	check(ctr(gm, "discord_kills") == 1, "then Sows Discord (%d)" % ctr(gm, "discord_kills"))
	# discord_kill carries the dead card: Spoils of Spite copies it
	var gm2 = game(bdb())
	gm2.players[0]["powers"].append("expansion1:star_annis_3")
	var dead = foe(gm2, 1, 1)
	foe(gm2, 6, 6)
	Effects.run_list(gm2, [{"op": "discord"}], {"player": 0, "source": -1})
	gm2._resolve_events()
	gm2._check_deaths()
	var copies = gm2.players[0]["hand"].filter(func(cid): return gm2.db.items_on(cid).has(X + "item_distorted"))
	check(gm2.find_unit(dead["uid"]) == null and copies.size() == 1, "a Distorted copy of the dead enemy: %s" % [gm2.players[0]["hand"]])
	check(str(gm.error) == "" and str(gm2.error) == "", "no engine errors: %s %s" % [gm.error, gm2.error])
	completed = true
