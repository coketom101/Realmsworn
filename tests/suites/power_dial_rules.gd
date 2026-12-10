extends "res://tests/suite.gd"
# Power dial rule levers (Phase 2, 2026-12-09; power_dials.gd "rules"): below Power Fantasy the dials change how
# things work, not only their numbers: star/power mana gems arrive later, star head starts shrink, run bonuses from
# powers shrink, common reward units come without items, and the Balanced preset pays 25% more gold and XP.
const PowerDials = preload("res://src/engine/power_dials.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func _frozen(preset):
	return PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": preset}))

# The dials with the wake rules taken out (phase 5: on Balanced star powers sleep until Round 3), so each test here
# sees its own lever at work from Round 1; tests/suites/power_dial_tuning.gd tests the wake rules.
func _awake(fz):
	var out = fz.duplicate(true)
	for k in ["wake_round_star", "wake_round_power"]:
		out["player"].get("rules", {}).erase(k)
	return out

func _game(preset, powers = []):
	var g = Combat.new(db, 5)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "power_dials": _awake(_frozen(preset)), "player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})   # Game Start powers fire, Round 1 starts
	return g

func test_power_fantasy_and_up_carry_no_rules():
	for pre in ["base:preset_power_fantasy", "base:preset_heroic", "base:preset_mythic"]:
		var fz = _frozen(pre)
		check(not fz["player"].has("rules") and not fz["enemy"].has("rules"), "%s changes no rules" % pre)
		check(not PowerDials.side(fz, "player").has("rules"), "%s side block has no rules" % pre)
	var bal = _frozen(PowerDials.BALANCED_PRESET)
	var r = bal["player"].get("rules", {})
	for k in ["gems_round_star", "counters_star", "gems_round_power", "run_bonus", "unit_item_rarity"]:
		check(r.has(k), "Balanced sets " + k)
	# Each dial owns its rule keys: moving one dial changes only its own rules.
	var mixed = PowerDials.resolve(db, {"preset": PowerDials.CUSTOM, "steps": PowerDials.preset_steps(db, PowerDials.DEFAULT_PRESET).merged({"base:dial_stars": "balanced"}, true)})
	var mr = mixed["player"].get("rules", {})
	check(mr.has("gems_round_star") and not mr.has("gems_round_power") and not mr.has("unit_item_rarity"), "only the star rules: " + str(mr))
	completed = true

# A star's Game Start mana gem waits until Round 3 on Balanced; Power Fantasy gets it at once.
func test_balanced_star_gems_arrive_on_round_three():
	var pf = _game(PowerDials.DEFAULT_PRESET, ["base:star_veyra_2"])
	var bal = _game(PowerDials.BALANCED_PRESET, ["base:star_veyra_2"])
	var plain = _game(PowerDials.DEFAULT_PRESET)
	check(bal.players[0].get("pending_gems", []).size() == 1, "the gem is held: " + str(bal.players[0].get("pending_gems")))
	check(plain.round_num == 1, "Round 1 has started")
	var seen = [[pf.round_num, pf.players[0]["gems"], bal.players[0]["gems"], plain.players[0]["gems"]]]
	for i in range(2):
		for g in [pf, bal, plain]:
			g._start_round()
		seen.append([pf.round_num, pf.players[0]["gems"], bal.players[0]["gems"], plain.players[0]["gems"]])
	for s in seen:
		var r = s[0]
		check(s[1] == s[3] + 1, "Power Fantasy round %d: one gem ahead (%s)" % [r, str(s)])
		check(s[2] == (s[3] + 1 if r >= 3 else s[3]), "Balanced round %d: the gem only from Round 3 (%s)" % [r, str(s)])
	check(not bal.players[0].has("pending_gems"), "nothing left waiting")
	completed = true

func test_balanced_halves_star_head_starts():
	var pf = _game(PowerDials.DEFAULT_PRESET, ["base:star_veyra_1"])
	var bal = _game(PowerDials.BALANCED_PRESET, ["base:star_veyra_1"])
	var key = "allies_survived_damage"
	check(int(pf.players[0]["counters"].get(key, 0)) == 2, "Power Fantasy: head start 2 (%s)" % pf.players[0]["counters"].get(key))
	check(int(bal.players[0]["counters"].get(key, 0)) == 1, "Balanced: head start 1 (%s)" % bal.players[0]["counters"].get(key))
	completed = true

func _run():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 7)
	check(run.state.get("champion_id", "") == "base:champ_veyra", "a run starts")
	return run

func test_balanced_run_levers():
	var run = _run()
	run.state["powers"].append("base:power_hagglers_ledger")   # price -10%, gold +10%
	run.set_power_dials(_frozen(PowerDials.DEFAULT_PRESET))
	check(run.run_rule("price_percent") == -10 and run.run_rule("gold_percent") == 10, "Power Fantasy: the power's bonuses in full")
	run.set_power_dials(_frozen(PowerDials.BALANCED_PRESET))
	check(run.run_rule("price_percent") == -5 and run.run_rule("gold_percent") == 5, "Balanced: half (%d, %d)" % [run.run_rule("price_percent"), run.run_rule("gold_percent")])
	# common reward units arrive without an item on Balanced, rare ones still may
	var common = ""
	var rare = ""
	for id in db.content_card_ids():
		var c = db.cards[id]
		if c.get("type", "") != "unit" or c.get("champion", false) or not c.get("reward_pool", false):
			continue
		if common == "" and c.get("rarity", "common") == "common":
			common = id
		if rare == "" and c.get("rarity", "") == "rare":
			rare = id
	check(common != "" and rare != "", "units to try")
	run.set_power_dials(_frozen(PowerDials.DEFAULT_PRESET))
	check(run.roll_unit_item(common, "t") != "", "Power Fantasy: a common unit comes with an item")
	run.set_power_dials(_frozen(PowerDials.BALANCED_PRESET))
	check(run.roll_unit_item(common, "t") == "", "Balanced: a common unit comes plain")
	check(run.roll_unit_item(rare, "t") != "", "Balanced: a rare unit still comes with an item")
	run.set_power_dials({})
	check(not run.state.has("power_dials"), "classic settings: no dials on the run")
	completed = true

# Balanced (reward_bonus 0.25): a win pays 25% more gold, and the run's XP grows by the average bonus of its wins.
func test_balanced_pays_more_gold_and_xp():
	var golds = {}
	for pre in [PowerDials.DEFAULT_PRESET, PowerDials.BALANCED_PRESET]:
		var run = _run()
		run.state["status"] = "combat"
		for n in run.adventure()["nodes"]:
			if n.get("type", "") == "encounter":
				run.state["node"] = n["id"]
				break
		run.state["combat"] = {"power_dials": _frozen(pre)}
		run.state["persist"] = {"counters": {"gold_won": 40}, "uses": {}}
		var before = int(run.state["gold"])
		run.finish_combat(0, run.state["nexus"])
		golds[pre] = int(run.state["gold"]) - before
		if pre == PowerDials.BALANCED_PRESET:
			check(is_equal_approx(float(run.state["stats"].get("dial_bonus", 0.0)), 0.25), "the win's bonus is noted")
	check(golds[PowerDials.DEFAULT_PRESET] >= 40, "Power Fantasy pays the bounty: %d" % golds[PowerDials.DEFAULT_PRESET])
	check(golds[PowerDials.BALANCED_PRESET] == golds[PowerDials.DEFAULT_PRESET] + int(round(golds[PowerDials.DEFAULT_PRESET] * 0.25)),
		"Balanced pays 25%% more: %s" % str(golds))
	var prog = Progression.new(db, SaveSystem.new().new_profile("dials"))
	var st = {"adventure": "base:adv_ashen_road", "champion_id": "base:champ_veyra", "status": "won", "xp": 100,
		"stats": {"wins": 4, "dial_bonus": 0.5}}
	var res = prog.apply_run(st)
	check(int(res.get("dial_bonus", 0.0) * 1000) == 125, "two of four wins on Balanced: +12.5%% XP (%s)" % str(res.get("dial_bonus")))
	completed = true

# Star powers add at most one card a round on Balanced (star_cards_round): a Game Start "create 2" makes one.
func test_balanced_star_cards_per_round():
	var pf = _game(PowerDials.DEFAULT_PRESET, ["base:star_caius_1"])
	var bal = _game(PowerDials.BALANCED_PRESET, ["base:star_caius_1"])
	var darts = func(g): return g.players[0]["hand"].filter(func(id): return g.db.base_of(id) == "base:glint_dart").size()
	check(darts.call(pf) == 2, "Power Fantasy: two cards (%d)" % darts.call(pf))
	check(darts.call(bal) == 1, "Balanced: one card (%d)" % darts.call(bal))
	bal._start_round()
	check(bal.star_cards_left(0) == 1 and pf.star_cards_left(0) == -1, "the limit resets each round; none at Power Fantasy")
	completed = true

# Ascended relics (level 10) fire once on Balanced: they play as level 9.
func test_balanced_ascended_relics_fire_once():
	var top = "base:relic_ember_coal+10"
	check(db.ability_source(top) != null and db.ability_source(top).get("ascended", false), "an Ascended relic")
	var pf = _game(PowerDials.DEFAULT_PRESET, [top])
	var bal = _game(PowerDials.BALANCED_PRESET, [top])
	check(pf.players[0]["powers"].has(top), "Power Fantasy keeps it Ascended")
	check(bal.players[0]["powers"].has("base:relic_ember_coal+9") and not bal.players[0]["powers"].has(top), "Balanced plays it at level 9: " + str(bal.players[0]["powers"]))
	completed = true

# The Hard enemy step plays at least Normal AI (rule ai_level; the Balanced step leaves the AI setting alone: the
# first sims fell from 76% to 42% of max-star runs won with Normal AI on top of printed enemies).
func test_hard_enemies_play_at_least_normal_ai():
	var ui = make_ui(14)
	ui.profile["settings"]["ai_difficulty"] = "easy"
	ui.profile["settings"]["power_preset"] = PowerDials.CUSTOM
	ui.profile["settings"]["power_dials"] = PowerDials.preset_steps(db, PowerDials.BALANCED_PRESET).merged({"base:dial_enemies": "hard"}, true)
	ui.start_game("base:enc_hours", 21)
	check(ui.ai_level({}) == "normal", "Hard enemies: Easy is raised to Normal (%s)" % ui.ai_level({}))
	check(ui.ai_level({"ai_level": "easy"}) == "easy", "a battle that names its AI level keeps it")
	ui.profile["settings"]["ai_difficulty"] = "hard"
	check(ui.ai_level({}) == "hard", "a harder setting stays")
	ui.profile["settings"]["power_preset"] = PowerDials.BALANCED_PRESET
	ui.profile["settings"]["ai_difficulty"] = "easy"
	ui.start_game("base:enc_hours", 21)
	check(ui.ai_level({}) == "easy", "Balanced: the setting as before")
	completed = true

func test_balanced_items_and_legendaries():
	var run = _run()
	var leg = ""
	for id in db.powers:
		var pw = db.powers[id]
		if pw.get("rarity", "") == "legendary" and pw.get("universal", false) and not pw.get("boss_offer", false):
			leg = id
			break
	check(leg != "", "a legendary power")
	var w = {"common": 6, "rare": 3, "epic": 1, "legendary": 1}
	run.set_power_dials(_frozen(PowerDials.DEFAULT_PRESET))
	var full = run.power_weight(leg, w)
	check(run.items_on_all_copies(), "Power Fantasy: items on every copy")
	run.set_power_dials(_frozen(PowerDials.BALANCED_PRESET))
	check(run.power_weight(leg, w) == int(round(full * 0.5)), "Balanced: legendary powers half as often (%d vs %d)" % [run.power_weight(leg, w), full])
	check(not run.items_on_all_copies(), "Balanced: a new item goes on the copy picked")
	# a card with two items takes no more on Balanced
	var fit = []
	for i in db.items:
		if fit.size() < 3 and db.why_no_item("base:recruit", i) == "" and run.item_offered(i):
			var with = "base:recruit" if fit.is_empty() else db.with_item("base:recruit", fit[0])
			if fit.size() < 2 or (db.why_no_item(db.with_item(with, fit[1]), i) == ""):
				fit.append(i)
	check(fit.size() == 3, "three items that fit a follower: " + str(fit))
	if fit.size() < 3:
		completed = true
		return
	var item = fit[2]
	var two = db.with_item(db.with_item("base:recruit", fit[0]), fit[1])
	run.state["deck"] = [two, "base:recruit"]
	var targets = run.item_targets(item)
	check(targets == [1], "the card with two items is not offered (%s)" % str(targets))
	run.set_power_dials(_frozen(PowerDials.DEFAULT_PRESET))
	check(run.item_targets(item).size() == 2, "Power Fantasy offers both")
	completed = true

# The Balanced card sheet (tools/card_sheet.py): cards above the power curve come down, weaker cards keep their numbers.
func test_balanced_card_sheet():
	var sheet = db.power_dials.get("base:sheet_balanced_cards", {}).get("sheet", {})
	check(sheet.size() > 500, "a sheet of many cards: %d" % sheet.size())
	var unit = ""
	var spell = ""
	for id in sheet:
		if not db.cards.has(id):
			continue
		var c = db.cards[id]
		if unit == "" and c.get("type", "") == "unit" and sheet[id].has("power") and not c.get("champion", false):
			unit = id
		if spell == "" and c.get("type", "") == "spell" and sheet[id].has("effects"):
			spell = id
	check(unit != "" and spell != "", "a unit and a spell on the sheet")
	var pf = _game(PowerDials.DEFAULT_PRESET)
	var bal = _game(PowerDials.BALANCED_PRESET)
	var u = bal.summon(0, unit)
	check(u != null and u["power"] == int(sheet[unit]["power"]) and u["health"] == int(sheet[unit]["health"]),
		"Balanced summons the sheet's stats: %s vs %s" % [str([u["power"], u["health"]]) if u != null else "none", str(sheet[unit])])
	check(bal.shown_stats(0, unit) == [int(sheet[unit]["power"]), int(sheet[unit]["health"])], "the hand shows them too")
	var v = pf.summon(0, unit)
	check(v["power"] == PowerFantasy.scale(int(db.cards[unit]["power"]), 1.37) or v["power"] >= int(db.cards[unit]["power"]), "Power Fantasy ignores the sheet")
	check(bal.effect_amount(0, 10, {"sheet_card": spell}) == PowerFantasy.scale(10, float(sheet[spell]["effects"])), "a sheet spell's effects shrink")
	check(bal.effect_amount(0, 10, {"sheet_card": "base:recruit"}) == 10, "a card off the sheet keeps its numbers")
	check(pf.effect_amount(0, 10, {"sheet_card": spell}) == 13, "Power Fantasy: x1.25 as before")
	# halfway step: halfway between printed and the sheet
	var half = PowerDials.resolve(db, {"preset": PowerDials.CUSTOM, "steps": PowerDials.preset_steps(db, PowerDials.BALANCED_PRESET).merged({"base:dial_cards": "strong"}, true)})
	check(is_equal_approx(float(half["player"].get("sheet_weight", 0)), 0.5), "the Keen step applies half the sheet")
	completed = true

# Card text shows the dialled numbers below Power Fantasy (src/ui/dial_text.gd), never at Power Fantasy.
func test_card_text_shows_dialled_numbers():
	var DialText = load("res://src/ui/dial_text.gd")
	check(DialText.rewrite("When summoned: Deal 3 to an enemy.", 0.6) == "When summoned: Deal 2 (3) to an enemy.", DialText.rewrite("When summoned: Deal 3 to an enemy.", 0.6))
	check(DialText.rewrite("Grant an ally +2|+2. Heal 4.", 0.5) == "Grant an ally +1|+1 (+2|+2). Heal 2 (4).", DialText.rewrite("Grant an ally +2|+2. Heal 4.", 0.5))
	check(DialText.rewrite("Deal 1 to all enemies.", 0.6) == "Deal 1 to all enemies.", "numbers that stay the same are left alone")
	check(DialText.rewrite("Deal 3.", 1.0) == "Deal 3.", "x1: as printed")
	var ui = make_ui(15)
	var spell = ""
	var sheet = db.power_dials["base:sheet_balanced_cards"]["sheet"]
	for id in sheet:
		if db.cards.has(id) and str(db.cards[id].get("text", "")).begins_with("Deal ") and float(sheet[id].get("effects", 1.0)) < 0.7:
			spell = id
			break
	check(spell != "", "a sheet card that deals damage")
	ui.profile["settings"]["power_preset"] = PowerDials.BALANCED_PRESET
	ui.start_game("base:enc_hours", 21)
	var info = ui._with_power_fantasy(ui._card_info(spell), 0)
	check(str(info["text"]).contains("("), "Balanced: the hand shows the real number beside the printed one: " + str(info["text"]))
	ui.profile["settings"]["power_preset"] = PowerDials.DEFAULT_PRESET
	ui.start_game("base:enc_hours", 21)
	info = ui._with_power_fantasy(ui._card_info(spell), 0)
	check(info["text"] == db.cards[spell]["text"], "Power Fantasy: the printed text")
	completed = true
