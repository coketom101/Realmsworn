extends "res://tests/suite.gd"
# Distinct items and relics, batch 1 (uniqueness report directions 7-10, tools/distinct_batch1.py): identity items
# (item field adds_subtypes), map relics (relic run / after_elite / after_boss blocks) and price-and-payoff pieces.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const CHAMP = "base:champ_veyra"

func _stop(run, type):
	for n in run.adventure()["nodes"]:
		if n.get("type", "") == type:
			return n["id"]
	return ""

func test_identity_item_adds_a_subtype():
	var d = runner.bundled_db()
	var with = d.with_item("base:recruit", "base:item_squires_tabard")
	check(with != "", "the tabard fits a plain unit")
	check(d.cards[with].get("subtypes", []).has("knight"), "the unit is a Knight too")
	check(not d.cards["base:recruit"].get("subtypes", []).has("knight"), "the plain card is unchanged")
	var many = d.with_item("base:recruit", "base:item_patchwork_heraldry")
	var subs = d.cards[many].get("subtypes", [])
	check(subs.has("knight") and subs.has("beast") and subs.has("soldier") and subs.has("pirate"), "Patchwork Heraldry adds four")
	# The battle sees it: a subtype filter finds the unit.
	var g = Combat.new(d, 3)
	var cards = []
	while cards.size() < 30:
		cards.append("base:recruit")
	g.setup({"player": {"cards": cards}, "enemy": {"cards": cards.duplicate()}})
	var u = g.summon(0, with)
	check(g.has_subtype(u, "knight"), "a Knight on the board")
	completed = true

func test_map_relics_pay_on_the_map():
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, 5)
	var base_price = run.run_rule("price_percent")
	var base_options = run.run_rule("reward_options")
	run.state["relics"].append("base:relic_peddlers_lantern")
	run.state["relics"].append("base:relic_cartographers_quill")
	check(run.run_rule("price_percent") == base_price - 15, "the Lantern lowers prices 15%%")
	check(run.run_rule("reward_options") == base_options + 1, "the Quill adds a reward option")
	run.state["relics"].append("base:relic_trophy_hook")
	run.state["relics"].append("base:relic_pathfinders_compass")
	var elite = _stop(run, "elite")
	check(elite != "", "Ashen Road has an elite")
	var max_before = int(run.state["max_nexus"])
	var rerolls = int(run.state.get("rerolls", 0))
	run.state["node"] = elite
	run.state["status"] = "combat"
	run.finish_combat(0, int(run.state["nexus"]))
	check(int(run.state["max_nexus"]) == max_before + 3, "Trophy Hook: +3 max Nexus after an elite (%d -> %d)" % [max_before, int(run.state["max_nexus"])])
	check(int(run.state.get("rerolls", 0)) >= rerolls + 1, "Pathfinder's Compass: a reroll after an elite")
	completed = true

func test_price_items_carry_their_price():
	var d = runner.bundled_db()
	var glass = d.with_item("base:recruit", "base:item_glass_cleaver")
	check(d.cards[glass]["keywords"].has("cant_block"), "Glass Cleaver: Can't Block")
	check(int(d.cards[glass]["power"]) == int(d.cards["base:recruit"]["power"]) + 4, "and +4 Power")
	var yoke = d.with_item("base:recruit", "base:item_titans_yoke")
	check(int(d.cards[yoke]["cost"]) == int(d.cards["base:recruit"]["cost"]) + 3, "Titan's Yoke costs 3 more")
	check(d.why_no_item("base:champ_veyra", "base:item_titans_yoke") != "", "the Yoke never goes on a champion")
	completed = true
