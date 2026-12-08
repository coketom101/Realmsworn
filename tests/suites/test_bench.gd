extends "res://tests/suite.gd"
# Champion test bench (Thomas, 2026-12-08): on the testing (sandbox) profile every champion's prestige tier, level,
# stars (one by one), relic and treasure levels and test items can be set, then played; normal profiles never change.
# Also the Testing (x50) economy (champion XP and currencies x50). src/progression/test_bench.gd, Progression
# "champion test bench", src/ui/test_bench_tab.gd (the adventure setup page's Test tab).
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const TestBench = preload("res://src/progression/test_bench.gd")
const ADV = "base:adv_ashen_road"
const VEYRA = "base:champ_veyra"
const CONST = "base:const_veyra"

func _sandbox() -> Dictionary:
	var p = SaveSystem.new().new_profile("bench")
	p["sandbox"] = true
	return p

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

# An item that fits the champion's own card on this profile ("" when none does).
func _fitting_item(prog, card) -> String:
	var ids = prog.db.items.keys()
	ids.sort()
	for iid in ids:
		if prog.why_no_bench_item(VEYRA, card, iid) == "":
			return iid
	return ""

func test_stars_and_tier_on_the_bench():
	var prog = Progression.new(db, _sandbox())
	check(prog.stars(VEYRA) == 6 and prog.prestige_tier(VEYRA) == 0, "the sandbox starts with every star, Normal tier")
	var all_on = prog.constellation_effects(VEYRA).size()
	check(prog.bench_set_stars(VEYRA, 3, false), "stars up to 3, bonus off")
	check(prog.stars(VEYRA) == 3, "three stars now (%d)" % prog.stars(VEYRA))
	check(not prog.node_unlocked(CONST, "s4") and prog.node_unlocked(CONST, "s3") and not prog.node_unlocked(CONST, "b_bounty"), "4-star and bonus stars off, 3-star on")
	check(not prog.bench_bonus_on(VEYRA), "bonus stars read as off")
	var three = prog.constellation_effects(VEYRA).size()
	check(three < all_on, "fewer star effects (%d < %d)" % [three, all_on])
	prog.bench_set_star(VEYRA, "s2", false)
	check(not prog.node_unlocked(CONST, "s2") and prog.node_unlocked(CONST, "s3"), "one star off on its own")
	check(prog.constellation_effects(VEYRA).size() < three, "its effect is gone")
	# prestige tier per champion; switched-off stars stay off at a tier (not kept at the tier below)
	check(prog.bench_set_tier(VEYRA, 2) and prog.prestige_tier(VEYRA) == 2, "Silver on the bench")
	var silver = prog.constellation_effects(VEYRA)
	check(silver.size() < all_on, "off stars stay off at Silver (%d)" % silver.size())
	check(prog.stars(VEYRA) == 3, "the star count follows the switched-off stars at a tier too")
	prog.bench_set_stars(VEYRA, 6, true)
	check(prog.stars(VEYRA) == 6 and prog.constellation_effects(VEYRA).size() == all_on, "all back on")
	check(JSON.stringify(prog.constellation_effects(VEYRA)).contains("^2"), "Silver tier versions of the stars")
	prog.bench_reset(VEYRA)
	check(prog.prestige_tier(VEYRA) == 0 and prog.stars(VEYRA) == 6, "Reset: usual tier, every star")
	completed = true

func test_normal_profiles_never_change():
	var p = SaveSystem.new().new_profile("bench_normal")
	var prog = Progression.new(db, p)
	check(not prog.bench_set_tier(VEYRA, 3) and not prog.bench_set_star(VEYRA, "s1", false) and not prog.bench_set_stars(VEYRA, 6), "bench setters refuse a normal profile")
	check(not prog.set_relic_rank("base:relic_ember_heart", 5) and not prog.set_treasure_level("base:loot_x", 5), "relic and treasure levels can't be set there")
	check(not p.has(TestBench.KEY), "nothing written")
	# a bench entry copied into a normal save does nothing
	p[TestBench.KEY] = {VEYRA: {"tier": 4, "off": ["s1"], "items": [{"card": "x", "item": "y"}]}}
	check(prog.prestige_tier(VEYRA) == 0 and prog.stars(VEYRA) == 0 and prog.start_bonuses(VEYRA)["items"].is_empty(), "an entry outside the sandbox is ignored")
	check(prog.treasury().is_empty(), "a normal profile has no free treasures")
	completed = true

func test_test_items_reach_the_starting_deck():
	var prog = Progression.new(db, _sandbox())
	var card = str(db.champions[VEYRA]["card"])
	var iid = _fitting_item(prog, card)
	check(iid != "", "an item fits Veyra's card")
	check(prog.why_no_bench_item(VEYRA, card, "no:such_item") != "", "unknown items are refused")
	check(prog.bench_add_item(VEYRA, card, iid), "item added")
	check(prog.why_no_bench_item(VEYRA, card, iid) != "", "not twice on the same card")
	var b = prog.start_bonuses(VEYRA)
	check(b["items"].any(func(p): return p["card"] == card and p["item"] == iid), "it is a start bonus item")
	var run = AdventureRun.new(db)
	run.start(ADV, VEYRA, 4, b)
	var on = run.state["deck"].filter(func(c): return db.base_of(c) == card)
	check(not on.is_empty() and on.all(func(c): return db.items_on(c).has(iid)), "every copy in the run's deck wears it")
	check(prog.bench_remove_item(VEYRA, 0) and TestBench.items(prog.profile, VEYRA).is_empty(), "taken off again")
	completed = true

func test_relic_and_treasure_levels_and_free_treasures():
	var prog = Progression.new(db, _sandbox())
	var rid = ""
	for id in db.relics:
		if not str(id).contains("+") and not str(id).contains("^"):
			rid = id
			break
	check(prog.set_relic_rank(rid, 7) and prog.relic_rank(rid) == 7, "relic level set to 7")
	check(prog.set_relic_rank(rid, 1) and prog.relic_rank(rid) == 1, "and back down to 1")
	var vault = prog.treasury()
	check(vault.size() > 10, "the sandbox owns every treasure (%d)" % vault.size())
	var tr = vault[0]
	check(prog.owns_treasure(tr) and prog.choose_treasure(VEYRA, tr) and prog.chosen_treasure(VEYRA) == tr, "and can carry one")
	check(prog.set_treasure_level(tr, 10) and prog.treasure_level(tr) == 10, "treasure level 10")
	check(str(prog.start_bonuses(VEYRA).get("treasure", "")).ends_with("^10"), "it plays at level 10")
	completed = true

func test_testing_economy_pays_fifty_times():
	check(db.economy.has("base:economy_test") and int(db.economy["base:economy_test"]["multiplier"]) == 50, "Testing (x50) economy")
	var st = {"champion_id": VEYRA, "champion": VEYRA, "adventure": ADV, "status": "won", "xp": 300,
		"stats": {"wins": 4}, "relics_found": [], "completed": []}
	var plain = Progression.new(db, SaveSystem.new().new_profile("eco_plain")).apply_run(st.duplicate(true))
	var p = SaveSystem.new().new_profile("eco_test")
	p["settings"]["economy"] = "base:economy_test"
	var fast = Progression.new(db, p).apply_run(st.duplicate(true))
	check(int(fast["xp"]) == int(plain["xp"]) * 50, "XP x50 (%d vs %d)" % [fast["xp"], plain["xp"]])
	check(int(fast["currencies"].get("gemstones", 0)) == int(plain["currencies"].get("gemstones", 0)) * 50, "gemstones x50")
	completed = true

func test_faster_economy_pays_ten_times():
	check(db.economy.has("base:economy_x10") and int(db.economy["base:economy_x10"]["multiplier"]) == 10, "Faster (x10) economy")
	var st = {"champion_id": VEYRA, "champion": VEYRA, "adventure": ADV, "status": "won", "xp": 300,
		"stats": {"wins": 4}, "relics_found": [], "completed": []}
	var plain = Progression.new(db, SaveSystem.new().new_profile("eco_plain10")).apply_run(st.duplicate(true))
	var p = SaveSystem.new().new_profile("eco_x10")
	p["settings"]["economy"] = "base:economy_x10"
	var fast = Progression.new(db, p).apply_run(st.duplicate(true))
	check(int(fast["xp"]) == int(plain["xp"]) * 10, "XP x10 (%d vs %d)" % [fast["xp"], plain["xp"]])
	check(int(fast["currencies"].get("gemstones", 0)) == int(plain["currencies"].get("gemstones", 0)) * 10, "gemstones x10")
	completed = true

func test_test_tab_on_the_setup_page():
	var ui = make_ui(71)
	ui.saves.save("bench_ui", ui.saves.new_profile("bench_ui"))
	ui.use_profile("bench_ui")
	ui.profile["settings"]["text_size"] = "large"
	var fresh = ui.saves.new_profile("sandbox")
	fresh["sandbox"] = true
	ui.saves.save("sandbox", fresh)
	var setup = ui.menus.adventure_setup()
	setup.open_champion(VEYRA, "home", "options")
	check(_named(ui.screen_root, "SetupTab_test") == null, "no Test tab on a normal profile")
	var go = _named(ui.screen_root, "TestingProfile")
	check(go != null, "Options has the way into the testing profile")
	go.pressed.emit()
	check(ui.PROFILE == "sandbox" and setup.testing() and setup.tab == "test", "on the testing profile's Test tab (%s, %s)" % [ui.PROFILE, setup.tab])
	check(str(ui.profile["settings"].get("text_size", "")) == "large", "the device's settings came along")
	check(_named(ui.screen_root, "SetupTab_test") != null and _named(ui.screen_root, "TestBenchHead") != null, "Test tab drawn")
	_named(ui.screen_root, "TestTier_3").pressed.emit()
	check(ui.progression.prestige_tier(VEYRA) == 3, "Gold tier chip")
	_named(ui.screen_root, "TestStars_2").pressed.emit()
	check(ui.progression.stars(VEYRA) == 2, "2 STARS chip (%d)" % ui.progression.stars(VEYRA))
	_named(ui.screen_root, "TestStar_s1").pressed.emit()
	check(not ui.progression.node_unlocked(CONST, "s1"), "a star switched off by tapping it")
	_named(ui.screen_root, "TestLevelTo30").pressed.emit()
	check(ui.progression.level(VEYRA) == 30, "level 30 chip")
	var add = null
	var results = _named(ui.screen_root, "TestItemResults")
	if results != null and results.get_child_count() > 0:
		add = results.get_child(0)
	check(add != null, "item search shows items that fit")
	if add != null:
		add.pressed.emit()
		check(TestBench.items(ui.profile, VEYRA).size() == 1 and _named(ui.screen_root, "TestItemOn_0") != null, "a test item added and listed")
	check(_named(ui.screen_root, "PrestigeDial") != null, "EMBARK offers prestige adventures up to the bench tier")
	var saved = ui.saves.load_profile("sandbox")
	check(int(saved.get(TestBench.KEY, {}).get(VEYRA, {}).get("tier", -1)) == 3, "the bench is saved in the testing profile")
	_named(ui.screen_root, "TestLeave").pressed.emit()
	check(ui.PROFILE == "default" and not setup.testing() and setup.tab != "test", "back on the normal profile")
	check(not ui.profile.has(TestBench.KEY) and ui.progression.prestige_tier(VEYRA) == 0, "the real save has no bench")
	ui.free()
	completed = true
