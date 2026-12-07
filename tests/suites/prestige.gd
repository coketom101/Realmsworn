extends "res://tests/suite.gd"
# Champion prestige tiers (Thomas, 2026-12-07; src/progression/prestige.gd, docs/designs/champion_prestige.md):
# Bronze to Diamond versions of star powers, bonus stars, Marks and signature items, the prestige action and its
# save, and tier versions in battle.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const Marks = preload("res://src/progression/marks.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const ADV = "base:adv_ashen_road"
const VEYRA = "base:champ_veyra"
const CONST = "base:const_veyra"

# A content db of its own: tier versions are built into the db they are asked of.
func fresh():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	return d

func lit_profile(d):
	var profile = SaveSystem.new().new_profile("t")
	var ids = []
	for n in d.constellations[CONST]["nodes"]:
		ids.append(n["id"])
	profile["constellations"][CONST] = ids
	return profile

func _ops(abilities, trigger) -> Array:
	var out = []
	for a in abilities:
		if a["trigger"] == trigger:
			for e in a["effects"]:
				out.append(e)
	return out

func test_tier_ids_round_trip():
	check(Prestige.tiered_id("base:star_veyra_1", 3) == "base:star_veyra_1^3", "tier id")
	check(Prestige.base_of("base:star_veyra_1^3") == "base:star_veyra_1" and Prestige.tier_of("base:star_veyra_1^3") == 3, "base and tier")
	check(Prestige.tiered_id("base:star_veyra_1^3", 0) == "base:star_veyra_1", "tier 0 is the plain id")
	check(Prestige.tier_of("base:star_veyra_1") == 0 and not Prestige.is_tiered("base:star_veyra_1"), "plain ids have no tier")
	check(Prestige.tier_cost({"fragments": 10, "star_crystals": 1}, 1, Prestige.DEFAULT_RULES) == {"fragments": 15, "star_crystals": 2}, "Bronze prices x1.5, rounded up")
	completed = true

func test_numbers_that_help_grow_and_harmful_ones_stay():
	var d = fresh()
	var p1 = d.ability_source("base:star_veyra_1^3")
	check(p1 != null and p1["prestige"] == 3 and p1["base_power"] == "base:star_veyra_1", "Gold Red Oath builds")
	var rs = _ops(p1["abilities"], "round_start")
	var dmg = rs.filter(func(e): return e["op"] == "damage")
	var buffs = rs.filter(func(e): return e["op"] == "buff")
	check(not dmg.is_empty() and dmg.all(func(e): return int(e["amount"]) == 1), "damage to your own allies is never raised: " + str(dmg))
	check(not buffs.is_empty() and buffs.all(func(e): return int(e["power"]) == 4), "a buff on your allies grows x4 at Gold: " + str(buffs))
	check(dmg.size() == 2 and buffs.size() == 2, "Gold triggers go off twice (two copies of the ability)")
	var p6 = d.ability_source("base:star_veyra_6^1")
	var hit = _ops(p6["abilities"], "round_end").filter(func(e): return e["op"] == "damage")[0]
	check(typeof(hit["amount"]) == TYPE_DICTIONARY and hit["amount"].has("mul") and int(hit["amount"]["mul"][1]) == 2, "a counted hit on the enemy Nexus doubles at Bronze: " + str(hit))
	check(p1["text"].contains("4") and p1["text"].contains("Gold: goes off twice"), "the text shows the new numbers: " + p1["text"])
	check(not p1.has("universal") and int(p1["weight"]) == 0, "a tier version is never offered by itself")
	completed = true

func test_draws_and_cards_in_hand_never_repeat():
	var power = {"id": "x:p", "name": "P", "text": "Round Start: Draw 1. Deal 2 to the enemy Nexus.", "abilities": [
		{"trigger": "round_start", "effects": [{"op": "draw", "amount": 1}], "restriction": {"per_round": 1}},
		{"trigger": "round_start", "effects": [{"op": "create", "card": "base:recruit", "count": 1}]},
		{"trigger": "round_start", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 2}]}]}
	var t = Prestige.build_power(power, 4, Prestige.DEFAULT_RULES)
	var draws = _ops(t["abilities"], "round_start").filter(func(e): return e["op"] == "draw")
	var makes = _ops(t["abilities"], "round_start").filter(func(e): return e["op"] == "create")
	var hits = _ops(t["abilities"], "round_start").filter(func(e): return e["op"] == "damage")
	check(draws.size() == 1 and int(draws[0]["amount"]) == 1, "a draw stays once (Thomas: triggered draws once a round)")
	check(makes.size() == 1 and int(makes[0]["count"]) == 1, "cards made in hand stay as printed (no hand clog)")
	check(hits.size() == 3 and hits.all(func(e): return int(e["amount"]) == 12), "Diamond: x6 and three times: " + str(hits))
	var summon = Prestige.build_power({"id": "x:s", "name": "S", "text": "", "abilities": [{"trigger": "round_start", "effects": [{"op": "summon", "card": "base:recruit"}]}]}, 3, Prestige.DEFAULT_RULES)
	check(_ops(summon["abilities"], "round_start").all(func(e): return int(e["count"]) == 2), "Gold summons bring one more unit")
	completed = true

func test_slot_extras_by_tier():
	var d = fresh()
	var two = d.ability_source("base:star_veyra_2^2")
	check(_ops(two["abilities"], "round_start").any(func(e): return e["op"] == "gain_spell_mana"), "Silver 2-star: spell mana each Round Start")
	var gems = _ops(two["abilities"], "game_start").filter(func(e): return e["op"] == "gain_gem")
	check(gems.size() == 3, "Silver 2-star: its own gem twice plus the Bronze gem: %d" % gems.size())
	check(two["text"].contains("Bronze:") and two["text"].contains("Silver:"), "the extras are written on the star")
	var bronze = d.ability_source("base:star_veyra_2^1")
	check(not _ops(bronze["abilities"], "round_start").any(func(e): return e["op"] == "gain_spell_mana"), "Bronze has no spell mana extra yet")
	var four = d.ability_source("base:star_veyra_4^3")
	check(_ops(four["abilities"], "game_start").any(func(e): return e["op"] == "draw" and e.get("card", "") == "base:veyra"), "Gold 4-star draws the champion")
	var six = d.ability_source("base:star_veyra_6^4")
	var form = Prestige._level_form(d, "base:veyra")
	check(form != "" and _ops(six["abilities"], "game_start").any(func(e): return e["op"] == "summon" and e["card"] == form), "Diamond 6-star summons the levelled champion")
	completed = true

func test_items_grow_with_the_tier():
	var d = fresh()
	var base = d.items["base:sig_veyra"]
	check(Prestige.materialize(d, "base:sig_veyra^4"), "Diamond signature item builds")
	var it = d.items["base:sig_veyra^4"]
	check(int(it.get("power", 0)) == Prestige.scaled(int(base.get("power", 0)), 6.0) and int(it.get("weight", 1)) == 0, "stats x6, never offered")
	var card = d.with_item("base:veyra", "base:sig_veyra^4")
	check(card != "" and int(d.cards[card]["power"]) > int(d.cards[d.with_item("base:veyra", "base:sig_veyra")]["power"]), "the card wears the stronger item")
	completed = true

func test_prestige_keeps_every_power_and_climbs_again():
	var d = fresh()
	var profile = lit_profile(d)
	var prog = Progression.new(d, profile)
	check(prog.prestige_tier(VEYRA) == 0 and prog.why_cannot_prestige(VEYRA) == "", "all stars lit: ready to prestige")
	var before = prog.start_bonuses(VEYRA)
	check(prog.prestige(VEYRA), "prestige to Bronze")
	check(prog.prestige_tier(VEYRA) == 1 and prog.prestige_stars(VEYRA) == 0 and prog.stars(VEYRA) == 6, "Bronze, 0 tier stars, still a 6-star champion")
	var after = prog.start_bonuses(VEYRA)
	check(after["powers"] == before["powers"], "nothing is lost: the same powers until each is bought at Bronze")
	check(prog.why_cannot_prestige(VEYRA) != "", "the next prestige waits for the Bronze stars")
	profile["currencies"]["fragments:" + VEYRA] = 10000
	for k in ["star_crystals", "nova_crystals", "gemstones"]:
		profile["currencies"][k] = 1000
	var cost = prog.node_cost(CONST, "s1")
	check(int(cost["fragments"]) == 15, "Bronze 1-star costs 1.5x: " + str(cost))
	check(prog.unlock_node(CONST, "s1") and prog.prestige_stars(VEYRA) == 1, "buy the Bronze 1-star")
	check(int(profile["currencies"]["fragments:" + VEYRA]) == 10000 - 15, "paid at the tier price")
	check(prog.unlock_node(CONST, "s2"), "buy the Bronze 2-star")
	var b = prog.start_bonuses(VEYRA)
	check(b["powers"].has("base:star_veyra_2^1") and not b["powers"].has("base:star_veyra_2"), "the 2-star plays its Bronze version")
	check(b["powers"].has("base:star_veyra_4"), "stars not yet bought at Bronze keep their Normal version")
	check(profile["constellations"][CONST].size() == d.constellations[CONST]["nodes"].size(), "Normal unlocks are kept")
	completed = true

func test_bonus_stars_and_marks_power_up():
	var d = fresh()
	var profile = lit_profile(d)
	var prog = Progression.new(d, profile)
	var m = Marks.new(d, prog)
	var mark = m.own_mark(VEYRA)
	var mark_power = d.marks[mark]["power"] if mark != "" else ""
	profile["prestige"] = {VEYRA: {"tier": 2, "lit": []}}
	for n in d.constellations[CONST]["nodes"]:
		profile["prestige"][VEYRA]["lit"].append(n["id"])
	var b = prog.start_bonuses(VEYRA)
	check(b["powers"].has("base:star_veyra_6^2"), "Silver 6-star in play")
	check(b["rerolls"] >= 1 + 2, "Silver Bounty Star: +2 rerolls: %d" % b["rerolls"])
	check(int(b["perks"].get("shop_discount", 0)) == 45, "Silver Bounty Star: shop discount 25 -> 45: " + str(b["perks"]))
	check(b["support_items"].all(func(i): return str(i).ends_with("^2")), "Legend Star support items at Silver: " + str(b["support_items"]))
	check(b["items"].all(func(pair): return str(pair["item"]).ends_with("^2")), "star items at Silver: " + str(b["items"]))
	var wonder = []
	for n in d.constellations[CONST]["nodes"]:
		if n["id"] == "b_wonder":
			wonder = n["effect"]["powers"]
	check(not wonder.is_empty() and b["powers"].has(wonder[0] + "^2"), "the Wonder Star power at Silver")
	if mark_power != "":
		profile["currencies"]["stardust"] = 10000
		profile["currencies"]["gemstones"] = 10000
		check(m.buy(mark) and m.bind(VEYRA, mark), "buy and bind Veyra's Mark")
		check(prog.start_bonuses(VEYRA)["powers"].has(mark_power + "^2"), "the bound Mark plays its Silver version")
	check(Prestige.tier_effect(d, {"powers": [mark_power]}, 2)["powers"] == [mark_power + "^2"], "a Mark's power has a Silver version")
	completed = true

func test_runs_keep_tier_powers_through_save_and_load():
	var d = fresh()
	var profile = lit_profile(d)
	profile["prestige"] = {VEYRA: {"tier": 4, "lit": ["s1", "s2", "s3", "s4", "s5", "s6", "b_blessing"]}}
	var prog = Progression.new(d, profile)
	var run = AdventureRun.new(d)
	run.start(ADV, VEYRA, 3, prog.start_bonuses(VEYRA))
	check(run.state["powers"].has("base:star_veyra_6^4"), "the run holds the Diamond 6-star")
	check(run.state["deck"].any(func(id): return str(id).contains("base:sig_veyra^4")), "the champion wears the Diamond signature item")
	var d2 = fresh()
	var back = AdventureRun.new(d2, JSON.parse_string(JSON.stringify(run.state)))
	check(d2.powers.has("base:star_veyra_6^4") and d2.items.has("base:sig_veyra^4"), "a fresh game rebuilds the tier versions on load")
	check(back.state["deck"].all(func(id): return d2.cards.has(id)), "every deck card builds after load")
	completed = true

func test_tier_powers_play_in_battle():
	var d = fresh()
	var form = Prestige._level_form(d, "base:veyra")
	var g = Combat.new(d, 11)
	g.setup({"player": {"deck": "base:starter_veyra", "powers": ["base:star_veyra_6^4", "base:star_veyra_2^2", "base:star_veyra_1^3"]},
		"enemy": {"deck": "base:starter_veyra"}, "rules": Combat.RULES})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g.error == "", "no engine error: " + g.error)
	check(g.players[0]["board"].any(func(u): return d.base_of(u["card"]) == form), "Diamond: the levelled champion is on the board at the start")
	check(g.players[0]["gems"] >= 3, "Silver 2-star gems: %d" % g.players[0]["gems"])
	completed = true

func test_free_stars_pick_a_test_tier():
	var d = fresh()
	var profile = SaveSystem.new().new_profile("t")
	profile["sandbox"] = true
	profile["settings"]["prestige_test_tier"] = 3
	var prog = Progression.new(d, profile)
	check(prog.prestige_tier(VEYRA) == 3 and prog.prestige_stars(VEYRA) == 6, "sandbox tests Gold with every star")
	check(prog.start_bonuses(VEYRA)["powers"].has("base:star_veyra_6^3"), "and plays the Gold stars")
	check(prog.why_cannot_prestige(VEYRA) != "", "no real prestige from free stars")
	completed = true
