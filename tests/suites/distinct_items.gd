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

# Quest relics (direction 11): a relic with "quest" counts the wins that meet its goal and turns into its finished
# version at the last one; a levelled one keeps its level.
func test_quest_relics_finish_and_turn():
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, 5)
	run.state["relics"].append("base:relic_unproven_blade")
	run.state["relics"].append("base:relic_hunters_tally")
	run.state["relics"].append("base:relic_untested_shield+3")
	check(run.quest_progress("base:relic_unproven_blade") == [0, 3], "a fresh quest is 0 of 3")
	var fight = _stop(run, "encounter")
	for i in range(3):
		run.state["node"] = fight
		run.state["status"] = "combat"
		# Nexus ends lower: a win, but not flawless.
		run.finish_combat(0, int(run.state["nexus"]) - 1)
		if i == 1:
			check(run.quest_progress("base:relic_unproven_blade") == [2, 3], "two wins counted")
	check(run.state["relics"].has("base:relic_proven_blade"), "the Blade is Proven after 3 wins")
	check(not run.state["relics"].has("base:relic_unproven_blade"), "the unproven one is gone")
	check(run.state["relics"].has("base:relic_hunters_tally"), "plain wins do not count for an elite quest")
	check(run.quest_progress("base:relic_hunters_tally") == [0, 2], "the Tally waits for elites")
	check(run.state["relics"].has("base:relic_untested_shield+3"), "wins that were not flawless do not count")
	for i in range(2):
		run.state["node"] = fight
		run.state["status"] = "combat"
		run.finish_combat(0, int(run.state["nexus"]))
	check(run.state["relics"].has("base:relic_unbroken_aegis+3"), "two flawless wins: the Aegis, still level 3")
	check(db.ability_source("base:relic_unbroken_aegis+3") != null, "the levelled finished relic builds")
	completed = true
