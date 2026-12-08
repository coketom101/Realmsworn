extends "res://tests/suite.gd"
# Annis Blackmere, the Drowned Mirror (tools/champions63/annis.py, 2026-12-08): op discord (the strongest enemy makes
# a free attack on another random enemy, which strikes back; kills count discord_kills and fire discord_kill; no
# card of hers uses it since the 2026-12-08 rework), op distort (a copy of an enemy card wearing the Distorted item:
# +2|+2, a random keyword, and it attacks its original at once) onto the board, onto the unit itself or onto your
# chosen follower; trigger enemy_attacks (Annis copies every enemy that attacks you); target copied_enemy.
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

func distorted_on_board(gm):
	return gm.players[0]["board"].filter(func(u): return gm.db.items_on(u["card"]).has(X + "item_distorted"))

func test_distorted_copy_lands_on_the_board_and_attacks_its_original():
	var gm = game(bdb())
	var orig = foe(gm, 3, 3)
	Effects.run_list(gm, [{"op": "distort", "item": X + "item_distorted", "onto": "board"}], {"player": 0, "source": -1})
	gm._resolve_events()
	check(gm.players[0]["hand"].is_empty(), "nothing goes to hand")
	var copies = distorted_on_board(gm)
	check(copies.size() == 1, "a Distorted copy on the board: %s" % [gm.players[0]["board"]])
	if copies.size() == 1:
		var copy = copies[0]
		check(gm.db.base_of(copy["card"]) == "base:recruit", "a copy of the enemy card")
		var base = gm.card("base:recruit")
		check(int(gm.card(copy["card"])["power"]) == int(base["power"]) + 2, "+2 Power")
		var gained = 0
		for k in ["overwhelm", "quick_attack", "tough", "challenger", "lifesteal", "regeneration", "fearsome"]:
			if gm.has_kw(copy, k):
				gained += 1
		check(gained >= 1, "a random keyword")
		check(gm.has_kw(copy, X + "distorted"), "marked Distorted")
	gm._check_deaths()
	check(gm.find_unit(orig["uid"]) == null, "the copy attacked and killed its original")
	check(ctr(gm, "annis_distorted") == 1, "Distorted copy counted for Annis")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	# ephemeral: the copy strikes, then fades at once (Thomas: copies take no board space)
	var gm2 = game(bdb())
	var orig2 = foe(gm2, 0, 20)
	Effects.run_list(gm2, [{"op": "distort", "item": X + "item_distorted", "onto": "board", "ephemeral": true}], {"player": 0, "source": -1})
	gm2._resolve_events()
	gm2._check_deaths()
	check(gm2.health_of(orig2) < 20, "the Ephemeral copy struck its original (%d)" % gm2.health_of(orig2))
	check(gm2.players[0]["board"].is_empty(), "and faded: the board is empty")
	completed = true

func test_your_followers_turn_into_copies_but_champions_never_do():
	var gm = game(bdb())
	var orig = foe(gm, 1, 9)
	var mine = runner.put(gm, 0, "base:recruit")
	var uid = mine["uid"]
	# Black Water: your chosen follower becomes the copy, keeps its place and attacks the original
	foe(gm, 0, 1)
	check(play(gm, X + "black_water", uid), "cast Black Water on my follower")
	gm._resolve_events()
	var me = gm.find_unit(uid)
	check(me != null and gm.db.items_on(me["card"]).has(X + "item_distorted"), "my follower is now a Distorted copy")
	check(me != null and gm.db.base_of(me["card"]) == "base:recruit", "of the strongest enemy")
	check(gm.health_of(orig) < 9, "and attacked its original")
	check(gm.fx.any(func(e): return e.get("t") == "turn" and e.get("uid") == uid and e.get("how") == "distort"), "the screen shows the turn (fx turn, how distort)")
	# a champion is never turned
	var gm2 = game(bdb())
	foe(gm2, 3, 3)
	var champ = runner.put(gm2, 0, X + "annis")
	Effects.run_list(gm2, [{"op": "distort", "item": X + "item_distorted", "onto": "unit", "into": "chosen"}],
		{"player": 0, "source": -1, "target": champ["uid"]})
	check(gm2.find_unit(champ["uid"])["card"] == X + "annis", "Annis stays herself")
	# Changeling: the unit itself becomes the copy
	var gm3 = game(bdb())
	var orig3 = foe(gm3, 1, 9)
	check(play(gm3, X + "mere_changeling"), "play Mere Changeling")
	gm3._resolve_events()
	var ch = gm3.players[0]["board"].back() if not gm3.players[0]["board"].is_empty() else null
	check(ch != null and gm3.db.base_of(ch["card"]) == "base:recruit", "it became a copy of the enemy")
	check(gm3.health_of(orig3) < 9, "and attacked its original")
	check(str(gm.error) == "" and str(gm2.error) == "" and str(gm3.error) == "", "no engine errors")
	completed = true

func test_annis_copies_her_target_and_every_attacking_enemy():
	var gm = game(bdb())
	var big = foe(gm, 2, 20)
	check(play(gm, X + "annis"), "play Annis")
	gm._resolve_events()
	check(gm.players[0]["hand"].is_empty(), "no copies in hand")
	check(ctr(gm, "annis_distorted") == 1, "she summons a Distorted copy of the strongest enemy")
	check(gm.health_of(big) < 20, "which attacks it")
	gm._check_deaths()
	check(distorted_on_board(gm).is_empty(), "then the Ephemeral copy fades: no board slot taken (%d)" % distorted_on_board(gm).size())
	check(gm.players[0]["board"].size() == 1, "only Annis stays")
	var annis = gm.players[0]["board"][0]
	check(int(annis["power"]) >= int(gm.card(annis["card"])["power"]) + 2, "the fading copy gave Annis +2|+2 (%d)" % int(annis["power"]))
	# an enemy that attacks you is copied
	var big_hp = gm.health_of(big)
	var att = foe(gm, 1, 30)   # same card as `big`: the copy must still find the attacker itself
	gm.players[1]["attack_token"] = true
	gm.priority = 1
	check(gm.apply({"type": "attack", "player": 1, "attackers": [{"attacker": att["uid"]}]}), "the enemy attacks: %s" % gm.error)
	gm._resolve_events()
	check(ctr(gm, "annis_distorted") == 2, "a copy of the attacker (%d)" % ctr(gm, "annis_distorted"))
	check(gm.health_of(att) < 30, "the copy attacked the attacker (%d)" % gm.health_of(att))
	check(gm.health_of(big) == big_hp, "not the other enemy with the same card (%d)" % gm.health_of(big))
	gm._check_deaths()
	check(distorted_on_board(gm).is_empty(), "and faded too")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_changeling_tide_turns_your_weakest_follower():
	var gm = game(bdb())
	gm.players[0]["powers"].append(X + "star_annis_3")
	foe(gm, 1, 9)
	var weak = runner.put(gm, 0, "base:recruit")
	weak["power"] = 0
	weak["health"] = 1
	var champ = runner.put(gm, 0, X + "annis")
	gm._fire_powers(0, "round_start", {})
	gm._resolve_events()
	var w = gm.find_unit(weak["uid"])
	check(w != null and gm.db.items_on(w["card"]).has(X + "item_distorted"), "the weakest follower became a copy")
	check(gm.find_unit(champ["uid"])["card"] == X + "annis", "never Annis herself")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_copies_never_copy_and_champions_are_never_copied():
	# a copy's own copy effects (When summoned, Last Breath) do nothing, so Annis mirror matches end
	var gm = game(bdb())
	foe(gm, 0, 9)
	Effects.run_list(gm, [{"op": "distort", "item": X + "item_distorted", "onto": "board"}], {"player": 0, "source": -1})
	gm._resolve_events()
	var copy = distorted_on_board(gm)[0]
	var n = gm.players[0]["board"].size()
	Effects.run_list(gm, [{"op": "distort", "item": X + "item_distorted", "onto": "board"}], {"player": 0, "source": copy["uid"]})
	check(gm.players[0]["board"].size() == n, "a copy makes no copies")
	var gm2 = game(bdb())
	runner.put(gm2, 1, X + "annis")
	Effects.run_list(gm2, [{"op": "distort", "item": X + "item_distorted", "onto": "board", "of": "all_enemies"}], {"player": 0, "source": -1})
	check(gm2.players[0]["board"].is_empty(), "an enemy champion is not copied")
	var d = bdb()
	var deck = d.deck_list(d.champions[X + "champ_annis"]["starter_deck"])
	for s in [3, 11, 29]:
		var g = Combat.new(d, s)
		g.setup({"rules": Combat.RULES, "player": {"cards": deck}, "enemy": {"cards": deck}})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
		var steps = 0
		while g.phase != "over" and steps < 1500 and g.error == "":
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[p].choose(g, p)):
				break
		check(g.error == "", "Annis mirror match, seed %d: %s" % [s, g.error])
	completed = true
