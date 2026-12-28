extends "res://tests/suite.gd"
# The ten weakest champions reworked (tools/champion_rework_list.py and tools/star_dynamic/rework_ten.py, 2026-12-28):
# one test per new rule, and one for the first stars that put somebody on the board.

const FIRST_STARS = {"expansion1:star_hulda_1": "expansion1:smelting_apprentice", "hellbreak:star_bridget_1": "hellbreak:range_officer",
	"beyond:star_thorvaxis_1": "beyond:ridge_whelp", "beyond:star_ulshen_1": "beyond:probe_drone", "expansion1:star_cyrene_1": "expansion1:silent_clerk",
	"base:star_orla_1": "base:kiln_guard", "voidwar:star_draxon_1": "voidwar:calibration_bot", "expansion1:star_pascal_1": "expansion1:deckhand_drummer",
	"astra_torment:star_dreadmaw_1": "astra_torment:shadow_jackal"}

func game(powers = []):
	var g = Combat.new(runner.bundled_db(), 11)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}, "rules": Combat.RULES})
	for p in range(2):
		g.apply({"type": "mulligan", "player": p, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["board"].clear()
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func put(g, p, id, health = 0):
	var u = runner.put(g, p, id)
	if health > 0:
		u["health"] = health
	return u

func next_round(g):
	runner.end_round(g)
	g._settle()

func board_of(g, p, id):
	return g.players[p]["board"].filter(func(u): return g.db.base_of(g.db.strip_mods(str(u["card"]))) == id)

func hand_of(g, p, id):
	return g.players[p]["hand"].filter(func(c): return g.db.base_of(g.db.strip_mods(str(c))) == id)

func test_hulda_ingots_call_smiths():
	var g = game()
	var h = put(g, 0, "expansion1:hulda")
	g.equip(h, "expansion1:ingot")
	g._settle()
	check(board_of(g, 0, "expansion1:smelting_apprentice").size() == 1, "an equipped Ingot calls an apprentice")
	g.equip(h, "base:iron_edge")
	g._settle()
	check(board_of(g, 0, "expansion1:smelting_apprentice").size() == 1, "another weapon calls nobody")
	completed = true

func test_bridget_arms_the_weakest():
	var g = game()
	var b = put(g, 0, "hellbreak:bridget")
	var small = put(g, 0, "base:recruit")
	var foe = put(g, 1, "base:recruit", 20)
	g.players[0]["hand"] = ["base:iron_edge", "hellbreak:twinbore_pistols"]
	next_round(g)
	check(g.db.base_of(str(small["equip"])) == "hellbreak:twinbore_pistols" and b["equip"] == "", "the weakest ally takes the gun, not the sword")
	check(int(g.players[0]["counters"].get("guns_equipped", 0)) == 1, "it counts toward her level-up")
	check(g.health_of(foe) < 20, "and it fires at the strongest enemy (%d)" % g.health_of(foe))
	completed = true

func test_thorvaxis_landing_hits_everybody():
	var g = game()
	var a = put(g, 1, "base:recruit", 5)
	var b = put(g, 1, "base:recruit", 6)
	g.summon(0, "beyond:thorvaxis")
	g._settle()
	check(g.health_of(a) == 3 and g.health_of(b) == 4, "2 to all enemies (%d, %d)" % [g.health_of(a), g.health_of(b)])
	g.players[0]["board"].clear()
	put(g, 0, "beyond:thorvaxis_2")
	next_round(g)
	check(board_of(g, 0, "beyond:ridge_drake").size() == 1, "his second form brings a Ridge Drake each Round Start")
	completed = true

func test_ulshen_shrinks_what_he_studies():
	var g = game()
	put(g, 0, "beyond:ulshen_2")
	var foe = put(g, 1, "base:recruit", 9)
	foe["power"] = 9
	next_round(g)
	check(g.power_of(foe) == 7 and g.health_of(foe) == 7, "-2|-2 on the enemy he Studied (%d|%d)" % [g.power_of(foe), g.health_of(foe)])
	var copies = hand_of(g, 0, "base:recruit")
	check(copies.any(func(c): return int(g.card(c)["cost"]) <= max(0, int(g.db.cards["base:recruit"]["cost"]) - 2)), "the copy costs 2 less: " + str(copies))
	completed = true

func test_cyrene_sentences_the_strongest():
	var g = game()
	put(g, 0, "expansion1:cyrene")
	var foe = put(g, 1, "base:recruit", 9)
	foe["power"] = 9
	var other = put(g, 1, "base:recruit", 3)
	var before = g.power_of(other)
	next_round(g)
	check(g.power_of(foe) < 9 and int(g.players[0]["counters"].get("unwoven", 0)) == 1, "Round Start: Silenced, weaker and counted (%d|%d)" % [g.power_of(foe), g.health_of(foe)])
	check(g.power_of(other) == before, "nobody else is touched")
	completed = true

func test_ysmeine_crescendo_hits_everybody():
	var g = game()
	put(g, 0, "astra_elight:ysmeine")
	var foe = put(g, 1, "base:recruit", 9)
	g.players[0]["counters"]["verse"] = 2
	g.players[0]["hand"] = ["astra_elight:crescendo"]
	g.priority = 0
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": -1}), "Crescendo cast")
	g.apply({"type": "pass", "player": 1})
	g._settle()
	check(int(g.players[0]["counters"].get("crescendos", 0)) == 1, "a Crescendo was sung")
	check(g.health_of(foe) == 7, "it deals 2 to all enemies (%d)" % g.health_of(foe))
	completed = true

func test_orla_arms_two():
	var g = game()
	var o = put(g, 0, "base:orla_2")
	var small = put(g, 0, "base:recruit")
	next_round(g)
	check(o["equip"] != "" and small["equip"] != "", "the strongest and the weakest ally are both armed")
	g = game()
	o = put(g, 0, "base:orla_2")
	next_round(g)
	check(o["equip"] != "" and g.players[0]["hand"].filter(func(c): return g.card(c)["type"] == "equipment").is_empty(), "alone she takes one weapon and keeps none in hand")
	completed = true

func test_draxon_line_goes_on():
	var g = game()
	var d = put(g, 0, "voidwar:draxon")
	for i in range(2):
		put(g, 0, "voidwar:scrap_drone")
	for u in board_of(g, 0, "voidwar:scrap_drone"):
		g.graft(u, d)
	g._settle()
	check(board_of(g, 0, "voidwar:scrap_drone").size() == 2, "every Graft brings a new drone")
	completed = true

func test_pascal_every_spell_stings():
	var g = game()
	put(g, 0, "expansion1:pascal")
	var foe = put(g, 1, "base:recruit", 9)
	g._broadcast(0, "spell_cast", {})
	g._settle()
	check(g.health_of(foe) == 7, "2 to the weakest enemy (%d)" % g.health_of(foe))
	completed = true

func test_dreadmaw_feeds():
	var g = game()
	var d = put(g, 0, "astra_torment:dreadmaw")
	g.players[0]["nexus"] = 5
	g._broadcast(0, "ally_strikes_nexus", {"event_unit": d["uid"]})
	g._settle()
	check(int(g.players[0]["nexus"]) >= 7, "a hit on their Nexus heals yours 2 (%d)" % int(g.players[0]["nexus"]))
	completed = true

func test_first_stars_put_somebody_in_the_way():
	for star in FIRST_STARS:
		var g = game([star])
		next_round(g)
		check(board_of(g, 0, FIRST_STARS[star]).size() >= 1, star + ": a " + FIRST_STARS[star])
		if "or fewer allies" in str(g.db.powers[star]["text"]):
			g = game([star])
			for i in range(4):
				put(g, 0, "base:recruit")
			next_round(g)
			check(board_of(g, 0, FIRST_STARS[star]).is_empty(), star + ": nobody more on a full board")
	completed = true
