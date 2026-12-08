extends "res://tests/suite.gd"
# Treasures you carry (Thomas, 2026-12-07): treasures are only collected (Treasure Vault), one is carried into each
# adventure, drawn by Round 3 and never removed, and each levels up to 10 (src/progression/treasure_levels.gd).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const TreasureLevels = preload("res://src/progression/treasure_levels.gd")

const SPELL = "base:loot_still_sea_shard"    # 4 mana: Frostbite all enemies. Draw 1.
const UNIT = "base:loot_hoarfrost_tyrant"    # 6 mana 5|6
const ADV = "base:adv_frostmere"
const CHAMP = "base:champ_kael"

func _prog():
	return Progression.new(db, SaveSystem.new("user://test_profiles_treasures").new_profile("t"))

func _rich(prog):
	for c in ["gemstones", "stardust", "star_crystals", "nova_crystals"]:
		prog.add_currency(c, 99999)

func test_levels_build_stronger_cards():
	check(db.materialize(UNIT + "^5") and db.materialize(UNIT + "^10") and db.materialize(UNIT + "^10c"), "levels build on demand")
	var base = db.cards[UNIT]
	var l5 = db.cards[UNIT + "^5"]
	check(int(l5["power"]) == int(base["power"]) + 4 and int(l5["health"]) == int(base["health"]) + 4, "+4|+4 at level 5")
	check(int(l5["cost"]) == int(base["cost"]) - 1 and l5["name"].ends_with(" V"), "costs 1 less from level 5")
	var top = db.cards[UNIT + "^10"]
	check(int(top["power"]) == int(base["power"]) + 9 and int(top["cost"]) == int(base["cost"]) - 2, "+9|+9 and 2 less at 10")
	check(top.get("echo", false) and str(top["text"]).contains("Echo"), "level 10 has Echo")
	check(not db.cards[UNIT + "^10c"].get("echo", false), "Echo's copy has no Echo of its own")
	check(not db.materialize(UNIT + "^11") and not db.materialize(UNIT + "^1") and not db.materialize("base:recruit^3"), "only loot, only levels 2 to 10")
	check(db.base_of(UNIT + "^7@" + "x") == UNIT and db.base_of(UNIT + "^7") == UNIT, "base_of drops the level")
	check(not db.content_card_ids().has(UNIT + "^5"), "levels are never content")
	# spell numbers grow (draw stays, it shapes the game more than its size)
	db.materialize("base:loot_stormcallers_conch^10")
	var conch = db.cards["base:loot_stormcallers_conch^10"]
	check(conch["effects"][0]["amount"] == 18 and str(conch["text"]).contains("18"), "Deal 3 becomes 18 at level 10: " + str(conch["text"]))
	check(conch["effects"].back()["op"] == "create" and conch["effects"].back()["card"] == "base:loot_stormcallers_conch^10c", "spell Echo makes the copy")
	completed = true

func test_vault_free_levels_and_upgrades():
	var prog = _prog()
	check(prog.win_treasure(SPELL) == {"new": true} and prog.owns_treasure(SPELL), "a new treasure joins the Vault")
	for lv in range(2, 6):
		check(prog.win_treasure(SPELL) == {"free_level": 1} and prog.treasure_level(SPELL) == lv, "won again: free level %d" % lv)
	var past = prog.win_treasure(SPELL)
	check(past.has("gemstones") and prog.treasure_level(SPELL) == 5, "past level 5 it turns into currencies: %s" % str(past))
	check(prog.why_cannot_upgrade_treasure(UNIT) != "", "can't level a treasure you don't own")
	prog.win_treasure(UNIT)
	check(not prog.upgrade_treasure(UNIT), "not enough currency")
	_rich(prog)
	var paid = {}
	for i in range(9):
		var cost = prog.treasure_upgrade_cost(UNIT)
		for k in cost:
			paid[k] = int(paid.get(k, 0)) + int(cost[k])
		check(prog.upgrade_treasure(UNIT), "level %d" % (i + 2))
	check(prog.treasure_level(UNIT) == 10 and not prog.upgrade_treasure(UNIT), "10 is the top")
	check(int(paid["gemstones"]) == 2860 and int(paid["stardust"]) == 4280, "epic relic prices: %s" % str(paid))
	check(prog.levelled_treasure(UNIT) == UNIT + "^10", "runs get the level 10 card")
	completed = true

func test_carry_one_treasure_into_a_run():
	var prog = _prog()
	check(not prog.choose_treasure(CHAMP, UNIT), "only owned treasures can be chosen")
	prog.win_treasure(UNIT)
	prog.win_treasure(UNIT)   # level 2
	check(prog.choose_treasure(CHAMP, UNIT) and prog.chosen_treasure(CHAMP) == UNIT, "chosen for the champion")
	var b = prog.start_bonuses(CHAMP)
	check(b.get("treasure", "") == UNIT + "^2", "start bonuses carry the levelled treasure")
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, 5, b)
	check(run.state["treasure"] == UNIT + "^2" and run.state["deck"].count(UNIT + "^2") == 1, "one copy in the deck")
	for n in run.adventure()["nodes"]:
		if AdventureRun.COMBAT_TYPES.has(n["type"]):
			run.state["node"] = n["id"]
			break
	run.state["status"] = "combat"
	check(run.encounter_config()["player"]["treasure"] == UNIT + "^2", "battles know the treasure")
	var at = run.state["deck"].find(UNIT + "^2")
	run.state["status"] = "removal"
	run.state["offer"] = {"left": 1}
	check(run.why_cannot_purge(at).contains("treasure"), "removal stops can't take it")
	check(prog.choose_treasure(CHAMP, "") and prog.chosen_treasure(CHAMP) == "" and not prog.start_bonuses(CHAMP).has("treasure"), "and it can be taken off")
	# a fixed-stars trial leaves it out
	prog.choose_treasure(CHAMP, UNIT)
	check(not prog.start_bonuses(CHAMP, {"level": 10, "stars": 3}).has("treasure"), "trials with fixed stars carry none")
	completed = true

func _game(deck, treasure):
	var g = Combat.new(db, 11)
	g.setup({"rules": Combat.RULES, "player": {"cards": deck, "no_shuffle": true, "treasure": treasure}, "enemy": {"cards": deck.duplicate(), "nexus": 200}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _to_round(g, n):
	var steps = 0
	while g.round_num < n and g.phase != "over" and steps < 200:
		steps += 1
		g.apply({"type": "pass", "player": g.priority})

func test_treasure_is_drawn_by_round_three():
	var deck = []
	for i in range(30):
		deck.append("base:recruit")
	db.materialize(UNIT + "^3")
	deck.append(UNIT + "^3")   # at the very bottom: it would never be drawn by itself
	var g = _game(deck, UNIT + "^3")
	_to_round(g, 2)
	check(not g.players[0]["hand"].has(UNIT + "^3"), "not drawn in round 2")
	_to_round(g, 3)
	check(g.players[0]["hand"].has(UNIT + "^3") and not g.players[0]["deck"].has(UNIT + "^3"), "called at Round 3")
	var hand = g.players[0]["hand"].size()
	_to_round(g, 4)
	check(g.players[0]["hand"].count(UNIT + "^3") == 1, "only once")
	# without a treasure nothing changes
	var plain = _game(deck, "")
	_to_round(plain, 3)
	check(not plain.players[0]["hand"].has(UNIT + "^3"), "no treasure, no call")
	completed = true

func test_level_ten_echo_puts_a_copy_in_hand():
	var top = UNIT + "^10"
	db.materialize(top)
	var deck = []
	for i in range(30):
		deck.append("base:recruit")
	var g = _game(deck, "")
	g.players[0]["hand"] = [top]
	g.players[0]["gems"] = 10
	g.players[0]["mana"] = 10
	if g.priority != 0:
		g.apply({"type": "pass", "player": g.priority})
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played: " + g.error)
	g.apply({"type": "pass", "player": g.priority})
	check(g.players[0]["hand"].has(top + "c"), "Echo puts a copy in hand: %s" % str(g.players[0]["hand"]))
	check(g.players[0]["board"].any(func(u): return u["card"] == top), "the treasure is on the board")
	completed = true

func test_ui_slot_picker_and_vault():
	var ui = make_ui(5)
	var prog = ui.progression
	# the shared test profile may hold treasures from earlier tests: start this one from an empty Vault
	ui.profile["treasury"] = []
	ui.profile["treasure_levels"] = {}
	ui.profile["treasure_pick"] = {}
	prog.win_treasure(UNIT)
	prog.win_treasure(SPELL)
	_rich(prog)
	ui.menus.champion_tab = "relics"
	ui.menus.show_champions(CHAMP)
	var slot = ui.screen_root.find_child("TreasureSlot", true, false)
	check(slot != null, "the Relics tab has a treasure slot")
	var choose = ui.screen_root.find_child("ChooseTreasure", true, false)
	check(choose != null, "with a choose button")
	choose.pressed.emit()
	check(ui.screen_root.find_child("TreasurePicker", true, false) != null, "the picker opens")
	var tile = ui.screen_root.find_child("TreasureChoice_" + UNIT.replace(":", "_"), true, false)
	check(tile != null, "owned treasures are tiles")
	tile.pressed.emit()
	check(prog.chosen_treasure(CHAMP) == UNIT, "a tap chooses it")
	var up = ui.screen_root.find_child("UpgradeTreasure_" + UNIT.replace(":", "_"), true, false)
	check(up != null and not up.disabled, "level up from the slot")
	var before = prog.treasure_level(UNIT)
	check(before == 1, "a new treasure starts at level 1")
	up.pressed.emit()
	check(prog.treasure_level(UNIT) == before + 1, "levelled up")
	ui.menus.show_treasures()
	check(ui.screen == "treasures" and ui.screen_root.find_child("Treasure_" + SPELL.replace(":", "_"), true, false) != null, "the Vault lists treasures")
	var vup = ui.screen_root.find_child("UpgradeTreasure_" + SPELL.replace(":", "_"), true, false)
	check(vup != null, "and levels them up")
	var vbefore = prog.treasure_level(SPELL)
	vup.pressed.emit()
	check(prog.treasure_level(SPELL) == vbefore + 1, "from the Vault too")
	completed = true

# 2.4 froze on Collection > Treasures: the sorted list of every treasure was rebuilt (a walk over every card) inside
# sort comparisons. Screens now build it once per loaded content and sort with order_of.
func test_vault_builds_the_treasure_list_once():
	var ui = make_ui(5)
	var tu = ui.menus.treasures()
	ui.menus.show_treasures()
	var built = tu.rebuilds
	check(built >= 1, "the Vault built the list")
	ui.menus.show_treasures()
	tu.vault_owned_only = true
	ui.menus.show_treasures()
	tu.vault_owned_only = false
	check(tu.rebuilds == built, "opening and filtering the Vault again reuses it")
	var all = tu.all_treasures()
	check(all.size() >= 18, "every treasure is listed")
	var sorted_ok = true
	for i in range(all.size()):
		if tu.order_of(all[i]) != i:
			sorted_ok = false
		if i > 0:
			var a = [tu.region_of(all[i - 1]), str(ui.db.cards[all[i - 1]]["name"])]
			var b = [tu.region_of(all[i]), str(ui.db.cards[all[i]]["name"])]
			if a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]):
				sorted_ok = false
	check(sorted_ok, "sorted by region then name, and order_of matches")
	check(not all.any(func(id): return str(id).contains("^") or str(id).contains("@")), "no derived cards in the list")
	completed = true

# Treasures batch 2 (tools/treasures_batch2.py): 140 treasures over every bundled pack, each with a playstyle, six per
# region or set, and every one (level 1 and level 10) has a legal play on a plain board and lets the round turn over.
func test_every_treasure_has_a_style_and_a_home():
	var d = runner.bundled_db()
	var per_region = {}
	var no_style = []
	var total = 0
	for id in d.cards:
		var c = d.cards[id]
		if not c.get("loot", false) or TreasureLevels.is_level_id(id) or str(id).contains("@"):
			continue
		total += 1
		if not TreasureLevels.STYLES.has(str(c.get("treasure_style", ""))):
			no_style.append(id)
		var r = str(c.get("region", ""))
		per_region[r] = per_region.get(r, 0) + 1
	check(total >= 140, "140 treasures (%d)" % total)
	check(no_style.is_empty(), "every treasure has a playstyle: " + str(no_style))
	var thin = []
	for r in per_region:
		if per_region[r] < 6:
			thin.append("%s %d" % [r, per_region[r]])
	check(thin.is_empty() and per_region.size() >= 23, "six or more in each of 22 regions and sets plus the regionless: " + str(per_region))
	completed = true

func test_every_treasure_plays_at_level_one_and_ten():
	var d = runner.bundled_db()
	var ids = []
	for id in d.cards:
		if d.cards[id].get("loot", false) and not TreasureLevels.is_level_id(id) and not str(id).contains("@"):
			ids.append(id)
	ids.sort()
	var unplayable = []
	var broken = []
	var no_echo = []
	for base_id in ids:
		for lv in [1, 10]:
			var id = TreasureLevels.level_id(base_id, lv)
			if not d.materialize(id):
				unplayable.append(id)
				continue
			var gm = Combat.new(d, 11)
			var filler = []
			for i in range(30):
				filler.append("base:recruit")
			gm.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler, "nexus": 200}})
			gm.apply({"type": "mulligan", "player": 0, "indices": []})
			gm.apply({"type": "mulligan", "player": 1, "indices": []})
			for pl in gm.players:
				pl["hand"] = []
				pl["gems"] = 10
				pl["mana"] = 10
			for i in range(2):
				gm.summon(0, "base:recruit")
				gm.summon(1, "base:recruit")
			gm.players[0]["hand"] = [id, "base:recruit"]
			gm.players[1]["hand"] = ["base:recruit"]
			var plays = gm.legal_actions(0).filter(func(a): return a["type"] == "play" and a["index"] == 0)
			if plays.is_empty() or not gm.apply(plays[0]):
				unplayable.append(id)
				continue
			var round_now = gm.round_num
			var guard = 0
			var saw_echo = gm.players[0]["hand"].has(base_id + "^10c")
			while gm.winner < 0 and gm.round_num == round_now and guard < 40:
				var p = gm.priority
				var choices = gm.legal_actions(p).filter(func(a): return a["type"] == "choose")
				if not choices.is_empty():
					gm.apply(choices[0])
				elif not gm.apply({"type": "pass", "player": p}):
					var other = gm.legal_actions(p).filter(func(a): return a["type"] != "play")
					if not other.is_empty():
						gm.apply(other[0])
				saw_echo = saw_echo or gm.players[0]["hand"].has(base_id + "^10c")
				guard += 1
			if guard >= 40:
				broken.append(id)
			if lv == 10 and not saw_echo:
				no_echo.append(id)
	check(unplayable.is_empty(), "every treasure has a legal play: " + str(unplayable))
	check(broken.is_empty(), "every treasure lets the round turn over: " + str(broken))
	check(no_echo.is_empty(), "level 10 treasures put their Echo copy in hand: " + str(no_echo))
	completed = true
