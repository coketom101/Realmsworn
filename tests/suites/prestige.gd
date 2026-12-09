extends "res://tests/suite.gd"
# Champion prestige tiers (Thomas, 2026-12-07; src/progression/prestige.gd, docs/designs/champion_prestige.md):
# Bronze to Diamond versions of star powers, bonus stars, Marks and signature items, the prestige action and its
# save, and tier versions in battle.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const Marks = preload("res://src/progression/marks.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const PrestigeBadgeScript = preload("res://src/ui/prestige_badge.gd")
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
	var gold = int(Prestige.DEFAULT_RULES["scale"][3])
	check(not dmg.is_empty() and dmg.all(func(e): return int(e["amount"]) == 1), "damage to your own allies is never raised: " + str(dmg))
	check(not buffs.is_empty() and buffs.all(func(e): return int(e["power"]) == gold), "a buff on your allies grows with the Gold scale: " + str(buffs))
	check(dmg.size() == 1 and buffs.size() == 2, "Gold triggers go off twice (the repeat leaves out the self-damage)")
	var p6 = d.ability_source("base:star_veyra_6^1")
	var hit = _ops(p6["abilities"], "round_end").filter(func(e): return e["op"] == "damage")[0]
	check(typeof(hit["amount"]) == TYPE_DICTIONARY and hit["amount"].has("mul") and int(hit["amount"]["mul"][1]) == 2, "a counted hit on the enemy Nexus doubles at Bronze: " + str(hit))
	check(p1["text"].contains("1 -> %d" % gold) and p1["text"].contains("Gold: goes off twice"), "the text shows the new numbers: " + p1["text"])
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

# Walks a run to its first battle (same choices for the same seed) and returns that stop.
func _enter_battle(run) -> Variant:
	var guard = 0
	while run.state["status"] != "combat" and guard < 20:
		guard += 1
		match run.state["status"]:
			"map":
				run.enter(run.available_nodes()[0])
			"reward":
				run.choose_reward(0)
			_:
				run.leave()
	return run.current_node() if run.state["status"] == "combat" else null

func test_prestige_adventures_raise_the_enemy():
	var d = fresh()
	var plain = AdventureRun.new(d)
	plain.start(ADV, VEYRA, 5)
	var hard = AdventureRun.new(d)
	hard.start(ADV, VEYRA, 5, {}, [], "", {"prestige": 3})
	check(plain.prestige_tier() == 0 and hard.prestige_tier() == 3, "the run keeps its prestige tier")
	var n1 = _enter_battle(plain)
	var n2 = _enter_battle(hard)
	check(n1 != null and n2 != null and n1["id"] == n2["id"], "same first battle")
	var a = plain.encounter_config()
	var b = hard.encounter_config()
	check(int(b["enemy"]["nexus"]) == int(round(float(a["enemy"]["nexus"]) * AdventureRun.PRESTIGE_ENEMY["nexus"][3])), "Gold enemy Nexus by its multiplier: %d -> %d" % [a["enemy"]["nexus"], b["enemy"]["nexus"]])
	var pm = b["enemy"].get("power_mult", {})
	var base_pm = a["enemy"].get("power_mult", {"unit_stats": 1.0, "effects": 1.0})
	check(is_equal_approx(float(pm.get("unit_stats", 0)), float(base_pm["unit_stats"]) * AdventureRun.PRESTIGE_ENEMY["stats"][3]), "Gold enemy stats: " + str(pm))
	check(is_equal_approx(float(pm.get("effects", 0)), float(base_pm["effects"]) * AdventureRun.PRESTIGE_ENEMY["effects"][3]), "Gold enemy effects")
	check(int(b["enemy"].get("gems", 1)) >= int(a["enemy"].get("gems", 1)) + 3, "Gold enemy starts with 3 more mana gems")
	var extra = hard.prestige_enemy_powers(n2)
	var want = int(AdventureRun.PRESTIGE_ENEMY[str(n2["type"]) + "_powers"][3])
	check(extra.size() == min(want, hard.node_effect_pool(n2["type"]).size()), "extra enemy powers for a Gold %s: %s" % [n2["type"], str(extra)])
	check(extra.all(func(pw): return b["enemy"]["powers"].has(pw)), "and the enemy has them")
	check(hard.prestige_enemy_powers(n2) == extra, "the same roll every time")
	var back = AdventureRun.new(d, JSON.parse_string(JSON.stringify(hard.state)))
	check(back.prestige_tier() == 3, "the tier survives save and load")
	completed = true

func test_prestige_runs_pay_more_and_need_the_tier():
	var d = fresh()
	var profile = lit_profile(d)
	var prog = Progression.new(d, profile)
	check(prog.why_no_prestige_run(VEYRA, 0) == "" and prog.why_no_prestige_run(VEYRA, 1) != "", "a Normal champion can't take a Bronze adventure")
	profile["prestige"] = {VEYRA: {"tier": 2, "lit": []}}
	check(prog.why_no_prestige_run(VEYRA, 2) == "" and prog.why_no_prestige_run(VEYRA, 3) != "", "a Silver champion takes Bronze and Silver adventures")
	var state = {"champion_id": VEYRA, "status": "won", "adventure": "base:adv_nightmare_ashen_road", "xp": 100, "stats": {"wins": 0}}
	var plain = prog.apply_run(state.duplicate(true))
	var silver_state = state.duplicate(true)
	silver_state["prestige"] = 2
	var silver = prog.apply_run(silver_state)
	check(int(silver["currencies"].get("gemstones", 0)) == int(round(plain["currencies"].get("gemstones", 0) * 2.0)), "Silver pays x2: " + str(silver["currencies"]))
	check(int(silver["currencies"].get("nova_crystals", 0)) > int(plain["currencies"].get("nova_crystals", 0)), "a won prestige Nightmare adds nova crystals")
	check(int(silver["xp"]) == 200 and int(silver.get("prestige", 0)) == 2, "and twice the XP")
	completed = true

func _named(n, name) -> Variant:
	if n.is_queued_for_deletion():
		return null
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _named(c, name)
		if f != null:
			return f
	return null

func test_setup_page_dial_starts_a_prestige_run():
	var ui = make_ui(61)
	ui.saves.save("prestige_test", ui.saves.new_profile("prestige_test"))
	ui.use_profile("prestige_test")
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.chosen_curses = []
	ui.menus.duo_on = false
	ui.menus.adventure_setup().open(ADV, "", VEYRA, "")
	check(_named(ui.screen_root, "PrestigeDial") == null, "no dial before the champion prestiges")
	ui.profile["prestige"] = {VEYRA: {"tier": 2, "lit": []}}
	ui.menus.setup.show()
	check(_named(ui.screen_root, "PrestigeTier_2") != null and _named(ui.screen_root, "PrestigeTier_3") == null, "the dial goes up to the champion's tier")
	ui.menus.setup.set_prestige(2)
	ui.menus.setup.embark()
	check(ui.run != null and ui.run.prestige_tier() == 2, "EMBARK starts a Silver prestige run")
	ui.abandon_run()
	completed = true

# Part 3, the look: the constellation page offers PRESTIGE once every star is lit, asks first, then shows the tier
# (rings on stars, tier colours on the star rows, the region-crest badge on portraits and the champion page).
func test_constellation_page_prestige_button_and_look():
	var ui = make_ui(62)
	ui.saves.save("prestige_look", ui.saves.new_profile("prestige_look"))
	ui.use_profile("prestige_look")
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.show_constellation(VEYRA)
	check(_named(ui.screen_root, "PrestigeButton") == null, "no Prestige button while stars are dark")
	var ids = []
	for n in ui.db.constellations[CONST]["nodes"]:
		ids.append(n["id"])
	ui.profile["constellations"][CONST] = ids
	ui.menus.show_constellation(VEYRA)
	var b = _named(ui.screen_root, "PrestigeButton")
	check(b != null and not b.disabled, "every star lit: PRESTIGE is offered")
	ui.menus.open_prestige_confirm(VEYRA)
	check(_named(ui.screen_root, "PrestigeConfirm") != null, "it asks first")
	check(ui.menus.prog().prestige_tier(VEYRA) == 0, "nothing happens before the answer")
	_named(ui.screen_root, "PrestigeGo").pressed.emit()
	check(ui.menus.prog().prestige_tier(VEYRA) == 1, "PRESTIGE moves the champion to Bronze")
	check(int(ui.saves.load_profile("prestige_look").get("prestige", {}).get(VEYRA, {}).get("tier", 0)) == 1, "and saves it")
	var chart = _named(ui.screen_root, "StarChart")
	check(chart != null and chart.champ_tier == 1 and int(chart.tiers.get("s1", -1)) == 0, "the chart shows Bronze; unbought stars play at Normal")
	var badge = _named(ui.screen_root, "PrestigeButton")
	check(badge != null and badge.disabled and badge.text.begins_with("BRONZE"), "the button turns into the tier badge")
	check(ui.menus._star_text(CONST, ui.menus.prog().const_node(CONST, "s2")).contains("Until you light it again"), "star words say which tier plays now")
	check(ui.menus._star_text(CONST, ui.menus.prog().const_node(CONST, "s1")).contains("Cost: 15 "), "star costs show the tier price")
	ui.profile["currencies"]["fragments:" + VEYRA] = 1000
	ui.menus._unlock_star(VEYRA, CONST, "s1")
	chart = _named(ui.screen_root, "StarChart")
	check(int(chart.tiers.get("s1", -1)) == 1 and chart.lit_stars == 1, "the bought star wears the Bronze ring and lights a Bronze pip")
	ui.menus.show_champions(VEYRA)
	var row = _named(ui.screen_root, "PrestigeStars")
	check(row != null and row.tier == 1 and row.filled == 1, "the champion page star row counts Bronze stars")
	check(_named(ui.screen_root, "PrestigeBadge") != null, "and shows the prestige badge")
	completed = true

func test_badge_without_a_crest_still_draws():
	var b = PrestigeBadgeScript.make(3, "No Such Region", 28.0)
	check(b.tier == 3 and not b.has_crest(), "a region without a crest gets the drawn shield")
	b.free()
	completed = true

func test_tier_words_keep_numbers_that_stay():
	var d = fresh()
	check(Prestige.materialize(d, "base:star_veyra_1^4"), "Diamond Red Oath builds")
	var text = str(d.powers["base:star_veyra_1^4"]["text"])
	check(text.contains("Deal 1 to all allies"), "damage to your own side keeps its number in the words: " + text)
	check(text.contains("1 -> 6"), "and a line says what grows")
	completed = true

func test_repeats_never_hurt_your_own_side_again():
	var d = fresh()
	check(Prestige.materialize(d, "base:star_veyra_1^4"), "Diamond Red Oath builds")
	var hits = 0
	var buffs = 0
	for a in d.powers["base:star_veyra_1^4"]["abilities"]:
		if a["trigger"] != "round_start":
			continue
		for e in a["effects"]:
			if e["op"] == "damage":
				hits += 1
				check(int(e["amount"]) == 1, "the self-damage keeps its number")
			if e["op"] == "buff":
				buffs += 1
	check(hits == 1 and buffs == 3, "allies are hit once and buffed three times: %d hits, %d buffs" % [hits, buffs])
	completed = true

# Badges on the adventure title bar and the battle name plates: the run's prestige difficulty (else the champion's
# tier) beside Back with the tier named in the adventure line, YOU shows the champion's tier, ENEMY the difficulty.
func test_title_bar_and_name_plates_show_prestige():
	var ui = make_ui(63)
	ui.saves.save("prestige_bar", ui.saves.new_profile("prestige_bar"))
	ui.use_profile("prestige_bar")
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.chosen_curses = []
	ui.menus.duo_on = false
	ui.start_adventure(ADV, VEYRA)
	ui.show_run()
	check(_named(ui.screen_root, "TitlePrestige") == null, "a Normal champion's run shows no badge")
	var row = HBoxContainer.new()
	ui.run.state["status"] = "combat"
	ui._plate_prestige(row, 0)
	ui._plate_prestige(row, 1)
	check(row.get_child_count() == 0, "and no plate badges")
	ui.run.state["status"] = "map"
	ui.abandon_run()
	ui.profile["prestige"] = {VEYRA: {"tier": 3, "lit": []}}
	ui.start_adventure(ADV, VEYRA, -1, "", [], 2)
	check(ui.run != null and ui.run.prestige_tier() == 2, "a Gold champion starts a Silver prestige run")
	ui.show_run()
	var bar = _named(ui.screen_root, "TitleBar")
	var badge = _named(bar, "TitlePrestige") if bar != null else null
	check(badge != null and badge.tier == 2, "the title bar shows the run's Silver difficulty")
	check(badge != null and badge.tooltip_text.contains("Silver prestige adventure") and badge.tooltip_text.contains("Gold"), "its tooltip names both tiers: " + (badge.tooltip_text if badge != null else ""))
	var caption_ok = false
	for l in bar.find_children("*", "Label", true, false):
		if l.text.contains("SILVER PRESTIGE"):
			caption_ok = true
	check(caption_ok, "the adventure line says SILVER PRESTIGE")
	ui.run.state["status"] = "combat"
	ui._plate_prestige(row, 0)
	ui._plate_prestige(row, 1)
	var you = row.get_node_or_null("PlatePrestige0")
	var foe = row.get_node_or_null("PlatePrestige1")
	check(you != null and you.tier == 3, "YOU wears the champion's Gold badge")
	check(foe != null and foe.tier == 2 and not foe.has_crest(), "ENEMY shows the Silver difficulty without a crest")
	row.free()
	ui.run.state["status"] = "map"
	ui.abandon_run()
	ui.free()
	completed = true
