extends "res://tests/suite.gd"
# The Relic Forge (22 Dec 2026): src/progression/relic_forge.gd (parts, rules, materials) and its page and pictures.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const Validator = preload("res://src/content/validator.gd")
const Codex = preload("res://src/content/codex.gd")

const ForgeArt = preload("res://src/ui/forge_art.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const XpResults = preload("res://src/ui/xp_results.gd")

const CHAMP = "base:champ_veyra"
const DESIGN = {"moment": "horn", "rune": "flame", "binding": "plain", "second": ""}

func _prog(amount = 30):
	var p = runner.fresh_profile()
	for key in RelicForge.MATERIALS:
		p["currencies"][key] = amount
	return Progression.new(db, p)

func _clean():
	for id in db.relics.keys():
		if RelicForge.is_forged(id):
			db.relics.erase(id)

func test_every_design_is_a_sound_relic():
	var v = Validator.new(db)
	var texts = {}
	var designs = RelicForge.all_designs()
	check(designs.size() > 900, "many designs (%d)" % designs.size())
	var bad = []
	for parts in designs:
		var r = RelicForge.build(parts)
		if RelicForge.parts_of(r["id"]) != parts:
			bad.append("%s doesn't read back" % r["id"])
		if texts.has(r["text"]):
			bad.append("%s says the same as %s" % [r["id"], texts[r["text"]]])
		texts[r["text"]] = r["id"]
		if r["text"].length() > 135 or r["text"].contains("%") or r["text"].contains("  "):
			bad.append("%s text: %s" % [r["id"], r["text"]])
		var plain = r.duplicate(true)
		plain.erase("forged")
		plain["id"] = "base:relic_forge_check"
		for e in plain["abilities"][0]["effects"]:
			e.erase("price")
		var errs = v.validate("relics", plain)
		if not errs.is_empty():
			bad.append("%s: %s" % [r["id"], str(errs)])
	check(bad.is_empty(), "every design builds a valid relic: " + str(bad.slice(0, 5)))
	completed = true

func test_a_binding_and_a_rare_moment_are_worth_it():
	for rune in RelicForge.RUNES:
		var last = ""
		for step in range(1, RelicForge.STEPS):
			var said = RelicForge.rune_effect(rune, step, false)[0]
			check(said != last and said != "", "%s grows at step %d: %s" % [rune, step, said])
			last = said
	check(RelicForge.step_of({"moment": "horn", "rune": "flame", "binding": "plain", "second": ""}) == 0, "often and unbound: weakest")
	check(RelicForge.step_of({"moment": "chalice", "rune": "flame", "binding": "blood", "second": ""}) == 5, "once a battle and paid for: strongest")
	check(RelicForge.step_of({"moment": "horn", "rune": "storm", "binding": "plain", "second": ""}) == 1, "a slow rune works once a round")
	check(RelicForge.build({"moment": "horn", "rune": "storm", "binding": "plain", "second": ""})["abilities"][0]["restriction"] == {"per_round": 1}, "and says so to the engine")
	completed = true

func test_parts_that_do_not_go_together():
	check(RelicForge.why_not({"moment": "standard", "rune": "brood", "binding": "plain", "second": ""}) != "", "summoning on a summon is refused")
	check(RelicForge.why_not({"moment": "horn", "rune": "flame", "binding": "token", "second": ""}) != "", "attacking always has the token")
	check(RelicForge.why_not({"moment": "horn", "rune": "flame", "binding": "plain", "second": "flame"}) != "", "two of one rune are refused")
	check(RelicForge.parts_of("forge:horn.nothing.plain").is_empty() and RelicForge.parts_of("base:relic_x").is_empty(), "other ids are not designs")
	check(db.ability_source("forge:horn.nothing.plain") == null, "an unknown design is no relic")
	for m in RelicForge.MOMENTS:
		check(RelicForge.BINDS.has(m), m + " lists its bindings")
	completed = true

func test_crowned_relics():
	var crowned = RelicForge.all_designs(true).filter(func(p): return p["second"] != "" and p["binding"] in ["champion", "lone", "blood"])   # the longest tails
	var longest = ""
	for parts in crowned:
		var t = RelicForge.build(parts)["text"]
		if t.length() > longest.length():
			longest = t
	check(longest.length() <= 190, "longest text of %d: %s" % [crowned.size(), longest])
	var r = RelicForge.build({"moment": "hourglass", "rune": "flame", "binding": "plain", "second": "mending"})
	check(r["rarity"] == "legendary" and r["text"] == "Round Start: Deal 1 to the strongest enemy and heal your Nexus 1.", "a second rune beside the first: " + r["text"])
	check(r["name"] == "Hourglass of Flame and Mending", r["name"])
	check(RelicForge.cost_of(RelicForge.parts_of(r["id"]))[RelicForge.CROWN] == 1, "it needs a Crown Shard")
	completed = true

func test_forging_naming_and_melting():
	var prog = _prog()
	var id = RelicForge.forge(prog, DESIGN, "  [b]Old Smoky[/b]\n")
	check(id == "forge:horn.flame.plain" and prog.owned(id) == 1, "forged and owned")
	check(db.relics[id]["name"] == "bOld Smoky/b", "its own name, without brackets: " + db.relics[id]["name"])
	check(prog.currency("forge_cinder") == 30 - 9, "paid for its parts")
	check(RelicForge.why_cannot_forge(prog, DESIGN).contains("already"), "one of each design")
	prog.equip_relic(CHAMP, 0, id)
	check(prog.loadout(CHAMP).has(id), "worn: " + str(prog.loadout(CHAMP)))
	RelicForge.rename(db, prog.profile, id, "Ember Call")
	check(db.ability_source(id + "+2")["name"] == "Ember Call II", "a levelled one follows the name")
	var again = Progression.new(db, prog.profile)
	check(db.relics[id]["name"] == "Ember Call" and again.owned(id) == 1, "still there after loading")
	RelicForge.rename(db, prog.profile, id, "")
	check(db.relics[id]["name"] == "Horn of Flame" and prog.profile["forged"].is_empty(), "an empty name gives the plain one")
	var back = RelicForge.melt(prog, id)
	check(back == {"forge_cinder": 4} and prog.currency("forge_cinder") == 25, "melting gives back a part: " + str(back))
	check(prog.owned(id) == 0 and not prog.loadout(CHAMP).has(id), "gone from the collection and the champion")
	check(RelicForge.melt(prog, "base:relic_whetstone").is_empty(), "only forged relics melt")
	var poor = _prog(3)
	check(RelicForge.forge(poor, DESIGN) == "" and poor.currency("forge_cinder") == 3, "no materials, no relic")
	check(RelicForge.trade(poor, "forge_rime", "forge_cinder") and poor.currency("forge_rime") == 1 and poor.currency("forge_cinder") == 4, "two for one")
	check(not RelicForge.trade(poor, "forge_rime", "forge_cinder") and not RelicForge.trade(poor, "forge_amber", RelicForge.CROWN), "no trade without enough, none for a Crown Shard")
	_clean()
	completed = true

func test_levels_leave_the_price_alone():
	var id = RelicForge.make_id("hourglass", "siege", "blood")
	check(db.ability_source(id)["text"] == "Round Start: Deal 2 to the enemy Nexus. Costs your Nexus 1.", db.ability_source(id)["text"])
	var up = db.ability_source(id + "+3")
	check(up["text"] == "Round Start: Deal 4 to the enemy Nexus. Costs your Nexus 1." and up["abilities"][0]["effects"][1]["amount"] == 1, "level 3: " + up["text"])
	_clean()
	completed = true

func test_forged_relics_work_in_battle():
	var id = RelicForge.make_id("hourglass", "siege", "blood")
	var g = make_game([id])
	var mine = g.players[0]["nexus"]
	var theirs = g.players[1]["nexus"]
	runner.end_round(g)
	check(theirs - g.players[1]["nexus"] == 2, "it strikes the enemy Nexus (%d to %d)" % [theirs, g.players[1]["nexus"]])
	check(mine - g.players[0]["nexus"] == 1, "and is paid for (%d to %d)" % [mine, g.players[0]["nexus"]])
	g.players[0]["nexus"] = 1
	runner.end_round(g)
	check(g.players[0]["nexus"] == 1 and g.winner == -1, "never with your last health")
	_clean()
	completed = true

func test_forged_relics_stay_out_of_every_offer():
	var prog = _prog()
	for parts in [{"moment": "horn", "rune": "flame", "binding": "plain", "second": "mending"}, {"moment": "key", "rune": "siege", "binding": "plain", "second": ""}]:
		RelicForge.forge(prog, parts)
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", CHAMP, 5)
	check(run.legendary_relics().filter(RelicForge.is_forged).is_empty(), "no legendary offer names one")
	var codex = Codex.new(db)
	check(codex.entries("relics").filter(func(e): return RelicForge.is_forged(e["id"])).is_empty(), "the Codex lists none")
	_clean()
	completed = true

func test_bosses_drop_materials():
	var regions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/region_icons/regions.json"))["regions"]
	var listed = []
	for key in RelicForge.LANDS:
		listed.append_array(RelicForge.LANDS[key])
	for region in regions:
		check(listed.count(region) == 1, "%s has one material" % region)
	check(listed.size() == regions.size(), "no unknown land is listed")
	var prog = _prog(0)
	var run = AdventureRun.new(db)
	run.start("base:adv_nightmare_crown", CHAMP, 5)
	var seen = {"mid": 0, "last": 0}
	for n in run.adventure()["nodes"]:
		var got = RelicForge.drop_of(run, n)
		if n["type"] != "boss":
			check(got.is_empty(), "only bosses drop: " + n["id"])
			continue
		check(got == RelicForge.drop_of(run, n), "the same on every look")
		if run.is_midboss(n):
			seen["mid"] += 1
			check(got == {"forge_iron": 3}, "a mid-boss of the Iron Dominion: " + str(got))
		else:
			seen["last"] += 1
			check(int(got.get("forge_iron", 0)) >= 9 and got.get(RelicForge.CROWN, 0) == 1, "a Nightmare's last boss: " + str(got))
	check(seen["mid"] > 0 and seen["last"] > 0, "both kinds were met")
	var boss = run.adventure()["nodes"].filter(func(n): return run.is_midboss(n))[0]
	run.state["node"] = boss["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1, "history": []}
	run.finish_combat(0, 20)
	check(run.state["forge_mats"] == {"forge_iron": 3}, "kept in the run: " + str(run.state.get("forge_mats")))
	run.state["status"] = "lost"
	var result = prog.apply_run(run.state)
	check(prog.currency("forge_iron") == 3 and result["currencies"]["forge_iron"] == 3, "paid even when the run is lost")
	completed = true

func test_battles_and_runs_keep_a_forged_relic():
	var prog = _prog()
	var id = RelicForge.forge(prog, {"moment": "key", "rune": "siege", "binding": "plain", "second": ""}, "Doorbreaker")
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", CHAMP, 5, {}, [id])
	check(run.state["relics"].has(id), "it goes on the road")
	RelicForge.melt(prog, id)
	_clean()
	var back = AdventureRun.new(db, run.state)
	check(db.relics.has(id) and back.state["relics"].has(id), "a run in progress keeps a relic melted since")
	_clean()
	completed = true

func test_the_picture_of_a_forged_relic():
	var kept = ForgeArt.folder
	ForgeArt.folder = "user://test_forged_art"
	var id = "forge:crown.flame.blood.spark"
	var path = ArtFolder.find("relics", id)
	check(path.begins_with("user://test_forged_art/") and FileAccess.file_exists(path), "every page finds a picture: " + path)
	var img = Image.load_from_file(path)
	check(img != null and img.get_width() == ForgeArt.SIDE and img.get_pixel(5, 5).a > 0.99, "a whole picture")
	check(ArtFolder.find("relics", id) == path, "made once")
	check(ArtFolder.find("relics", "forge:no.such.relic") == "", "none for an unknown design")
	for m in RelicForge.MOMENTS:
		check(ResourceLoader.exists(ForgeArt.vessel(m)) and ForgeArt.socket(m)[2] > 0.04, m + " has a vessel")
	for r in RelicForge.RUNES:
		check(ResourceLoader.exists(ForgeArt.gem(r)) and ForgeArt.GLOW.has(r), r + " has a gem")
	for b in RelicForge.BINDINGS:
		check(ResourceLoader.exists(ForgeArt.chain(b)), b + " has a wreath")
	for key in RelicForge.MATERIALS:
		check(ResourceLoader.exists(ForgeArt.piece(RelicForge.MATERIALS[key]["art"])), key + " has a picture")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(ForgeArt.folder)
	ForgeArt.folder = kept
	var tiles = XpResults.currency_tiles({"forge_iron": 4, "stardust": 10})
	check(tiles.size() == 2 and tiles[1][1] == 4 and tiles[1][2] == "Titan Iron" and tiles[1][3].contains("mat_"), "the end page shows a material as itself: " + str(tiles))
	completed = true

func test_the_forge_page():
	var ui = make_ui(7)
	ui.profile = runner.fresh_profile()
	ui.progression = Progression.new(ui.db, ui.profile)
	for key in RelicForge.MATERIALS:
		ui.profile["currencies"][key] = 12
	ui.menus.show_forge()
	var page = ui.menus.forge_screen
	check(ui.screen == "forge" and ui.screen_root.find_child("ForgeGo", true, false) != null, "the page opens")
	var last = func(node_name):   # the newest control of that name (redrawn parts keep the old ones for a moment)
		return ui.screen_root.find_children(node_name, "", true, false).filter(func(c): return not c.is_queued_for_deletion()).back()
	for t in ["moment", "rune", "binding", "second", "yours"]:
		page.set_tab(t)
		check(page._list.get_child_count() > 0, t + " lists something")
	page.set_tab("moment")
	page.choose("hourglass")
	page.set_tab("rune")
	page.choose("brood")
	page.set_tab("binding")
	page.choose("first" if not last.call("ForgePart_first").disabled else "blood")
	check(RelicForge.why_not(page.parts) == "", "whole: " + str(page.parts))
	page.set_tab("moment")
	page.choose("standard")
	check(page.parts["moment"] == "standard" and page.parts["rune"] != "brood" and RelicForge.why_not(page.parts) == "", "a new moment changes what no longer fits: " + str(page.parts))
	for i in range(20):
		page._on_surprise()
		check(RelicForge.why_not(page.parts) == "", "a surprise is always whole: " + str(page.parts))
	page.parts = DESIGN.duplicate()
	page.own_name = "Old Smoky"
	page.refresh()
	check(not last.call("ForgeGo").disabled, "it can be paid for")
	last.call("ForgeGo").pressed.emit()
	var id = "forge:horn.flame.plain"
	check(ui.progression.owned(id) == 1 and ui.db.relics[id]["name"] == "Old Smoky" and ui.progression.currency("forge_cinder") == 3, "forged from the page")
	check(last.call("ForgeGo").disabled and last.call("ForgeWhy").text.begins_with("Yours. "), "not twice")
	page._on_material("forge_rime")
	last.call("TradeFor_forge_cinder").pressed.emit()
	check(ui.progression.currency("forge_rime") == 10 and ui.progression.currency("forge_cinder") == 4, "a trade")
	page.set_tab("yours")
	last.call("ForgeRenameButton").pressed.emit()
	last.call("ForgeRename").text = "Smokier"
	last.call("ForgeRenameButton").pressed.emit()
	check(ui.db.relics[id]["name"] == "Smokier", "renamed: " + ui.db.relics[id]["name"])
	last.call("ForgeMelt").pressed.emit()
	check(ui.progression.owned(id) == 1, "one press only asks")
	last.call("ForgeMelt").pressed.emit()
	check(ui.progression.owned(id) == 0 and last.call("ForgeNone") != null, "melted")
	check(RelicForge.shown_name(ui.db, id) == "Horn of Flame", "old records still name it")
	completed = true
