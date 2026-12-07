extends "res://tests/suite.gd"
# Relic levels 1 to 10 (Thomas, 2026-12-07: "upgraded up to 10 making them silly powerful"): numbers grow each level,
# level 10 is Ascended (every effect happens twice), duplicates give free levels up to 5, prices from economy.json.
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func _fresh_db():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	return d

func _prog(d):
	return Progression.new(d, SaveSystem.new("user://test_profiles_relic_levels").new_profile("lv"))

func test_levels_scale_to_ten_and_ascend():
	var d = _fresh_db()
	var base = d.relics["base:relic_ember_coal"]   # Round Start: Deal 2 to the enemy Nexus.
	var amounts = []
	for rank in range(2, 11):
		var r = d.ability_source("base:relic_ember_coal+%d" % rank)
		check(r != null, "level %d is built" % rank)
		amounts.append(int(r["abilities"][0]["effects"][0]["amount"]))
	check(amounts == [3, 4, 5, 6, 7, 8, 9, 10, 12], "numbers grow every level, never shrink: %s" % str(amounts))
	var top = d.ability_source("base:relic_ember_coal+10")
	check(top.get("ascended", false) and top["name"].begins_with("Ascended"), "level 10 is Ascended")
	check(top["abilities"][0]["effects"].size() == 2 * base["abilities"][0]["effects"].size(), "Ascended runs its effects twice")
	check(str(top["text"]).contains("happen twice"), "and says so")
	check(not d.ability_source("base:relic_ember_coal+9").get("ascended", false), "level 9 is not Ascended")
	check(d.ability_source("base:relic_ember_coal+11") == null, "nothing past 10")
	# old ranks keep their numbers (nothing gets weaker)
	check(int(d.ability_source("base:relic_ember_coal+2")["abilities"][0]["effects"][0]["amount"]) == 3, "level II as before")
	check(int(d.ability_source("base:relic_ember_coal+3")["abilities"][0]["effects"][0]["amount"]) == 4, "level III as before")
	# number-less relics keep growing their start bonus
	var w = d.ability_source("base:relic_glacier_shard+10")
	check(int(w.get("start_bonus", {}).get("max_nexus", 0)) == 20 and int(w["start_bonus"].get("gold", 0)) == 50, "fallback bonus at 10")
	completed = true

func test_ascended_relic_fires_twice_in_combat():
	db.ability_source("base:relic_ember_coal+10")
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler, "powers": ["base:relic_ember_coal+10"]}, "enemy": {"cards": filler, "nexus": 200}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	var before = g.players[1]["nexus"]
	var start_round = g.round_num
	var steps = 0
	while g.round_num == start_round and g.phase != "over" and steps < 40:
		steps += 1
		g.apply({"type": "pass", "player": g.priority})
	check(before - g.players[1]["nexus"] == 24, "Ascended Ember Coal deals 12 twice at Round Start (got %d)" % (before - g.players[1]["nexus"]))
	completed = true

func test_upgrade_all_the_way_with_economy_prices():
	var d = _fresh_db()
	var prog = _prog(d)
	var rid = "base:relic_ember_coal"   # common
	prog.grant_relic(rid)
	check(prog.max_relic_rank() == 10, "relics level to 10")
	var paid = {}
	for c in ["gemstones", "stardust", "star_crystals", "nova_crystals"]:
		prog.add_currency(c, 99999)
	for i in range(9):
		var cost = prog.relic_upgrade_cost(rid)
		for k in cost:
			paid[k] = int(paid.get(k, 0)) + int(cost[k])
		check(prog.upgrade_relic(rid), "level %d" % (i + 2))
	check(prog.relic_rank(rid) == 10 and prog.relic_ascended(rid), "level 10, Ascended")
	check(paid == {"gemstones": 1270, "stardust": 1905, "star_crystals": 2, "nova_crystals": 2}, "common 1->10 price: %s" % str(paid))
	check(not prog.upgrade_relic(rid) and prog.why_cannot_upgrade_relic(rid).contains("highest"), "10 is the top")
	check(prog.ranked_relic(rid) == rid + "+10", "runs get the Ascended relic")
	# rarer relics cost more, the fast profile half
	check(int(prog.relic_upgrade_cost("base:relic_war_horn").get("gemstones", 0)) == 60, "rare level 2 price as before")
	completed = true

func test_duplicates_give_free_levels_up_to_five():
	var d = _fresh_db()
	var prog = _prog(d)
	var rid = "base:relic_war_horn"
	prog.grant_relic(rid)
	for lv in range(2, 6):
		var got = prog.grant_relic(rid)
		check(got == {"free_level": 1} and prog.relic_rank(rid) == lv, "copy %d raises it to level %d" % [lv - 1, lv])
	var past = prog.grant_relic(rid)
	check(past.has("gemstones") and prog.relic_rank(rid) == 5, "past level 5 a copy converts: %s" % str(past))
	check(prog.owned(rid) == 1, "still one copy owned")
	completed = true

func test_level_mark_on_relic_pictures():
	var ui = make_ui(5)
	var rid = "base:relic_ember_coal"
	ui.progression.grant_relic(rid)
	ui.profile["relic_ranks"] = {rid: 10}
	var holder = Control.new()
	var icon = ui.menus._relic_icon(holder, rid, 64)
	check(icon.get_node_or_null("LevelRim") != null, "gold rim from level 5")
	var badge = icon.get_node_or_null("LevelBadge")
	check(badge != null and badge.text == "ASC", "Ascended badge")
	ui.profile["relic_ranks"] = {rid: 3}
	var icon3 = ui.menus._relic_icon(holder, rid, 64)
	check(icon3.get_node_or_null("LevelRim") == null and icon3.get_node("LevelBadge").text == "III", "level III: badge, no rim")
	holder.free()
	completed = true

# Ascended doubles damage and buffs but never draws or made cards (the prestige tiers' rule, RelicRanks.ASCEND_ONCE).
func test_ascended_keeps_draws_single():
	var rules = RelicRanks.DEFAULT_RULES
	var drawer = {"id": "test:drawer", "name": "Drawer", "rarity": "common", "text": "Round Start: Draw 1.",
		"abilities": [{"trigger": "round_start", "effects": [{"op": "draw", "amount": 1}]}]}
	var top = RelicRanks.build(drawer, 10, rules)
	check(top["abilities"][0]["effects"].size() == 1, "a draw stays single at level 10")
	check(not str(top["text"]).contains("twice"), "and the text does not promise twice")
	var hitter = {"id": "test:hitter", "name": "Hitter", "rarity": "common", "text": "Round Start: Deal 1 to the enemy Nexus. Draw 1.",
		"abilities": [{"trigger": "round_start", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 1}]},
			{"trigger": "round_end", "effects": [{"op": "draw", "amount": 1}]}]}
	var both = RelicRanks.build(hitter, 10, rules)
	check(both["abilities"][0]["effects"].size() == 2 and both["abilities"][1]["effects"].size() == 1, "damage twice, draw once")
	check(str(both["text"]).contains("Deal 6") and str(both["text"]).contains("Draw 1"), "level 10 text: " + str(both["text"]))
	completed = true
