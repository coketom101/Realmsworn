extends "res://tests/suite.gd"
# C. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ontent packs
const SaveSystem = preload("res://src/save/save_system.gd")

func test_pack_manager_order_dependencies_and_overrides():
	var root = "user://test_packs_pm"
	runner.rm_tree(root)
	var PM = load("res://src/packs/pack_manager.gd")
	runner.make_pack(root, "alpha", [runner.pack_card("alpha:wolf", "Alpha Wolf"), runner.pack_card("wrong:id", "Stray")])
	runner.make_pack(root, "beta", [runner.pack_card("beta:bear", "Beta Bear")], ["base", "alpha"], {"cards": [{"id": "base:recruit", "power": 5}]})
	runner.make_pack(root, "gamma", [], ["base"], {"cards": [{"id": "base:recruit", "power": 7}, {"id": "base:recruit", "health": 0}, {"id": "base:nobody", "power": 1}]})
	var pm = PM.new(root)
	check(pm.pack_ids() == ["alpha", "beta", "gamma"], "packs listed")
	var r = runner.fresh_db(pm)
	var d = r[0]
	check(d.cards.has("alpha:wolf") and d.cards.has("beta:bear"), "enabled packs load")
	check(not d.cards.has("wrong:id") and r[1].any(func(p): return p.contains("must start with alpha:")), "ids outside the pack prefix rejected")
	check(d.cards["base:recruit"]["power"] == 7, "the later pack in the load order wins an override")
	check(pm.conflicts.size() == 1 and pm.conflicts[0].contains("power"), "override conflict reported")
	check(d.cards["base:recruit"]["health"] > 0 and r[1].any(func(p): return p.contains("rejected")), "invalid override rejected by validation")
	check(r[1].any(func(p): return p.contains("unknown cards base:nobody")), "override of unknown content skipped")
	check(pm.entry_counts("gamma")["overrides"] == 3 and pm.entry_counts("alpha")["cards"] == 2, "entry counts")
	check(pm.move("gamma", -1) and pm.ordered_ids() == ["alpha", "gamma", "beta"], "packs can be reordered")
	check(not pm.move("alpha", -1), "first pack cannot move earlier")
	d = runner.fresh_db(pm)[0]
	check(d.cards["base:recruit"]["power"] == 5, "new order changes which override wins")
	# Load order puts dependencies first even if the user ordered them later.
	pm.move("alpha", 1)
	pm.move("alpha", 1)
	check(pm.ordered_ids() == ["gamma", "beta", "alpha"] and pm.load_order() == ["gamma", "alpha", "beta"], "dependencies load first")
	pm.set_enabled("alpha", false)
	r = runner.fresh_db(pm)
	d = r[0]
	check(not d.cards.has("alpha:wolf") and not d.cards.has("beta:bear"), "disabling a pack also leaves out packs that need it")
	check(r[1].any(func(p): return p.contains("which is disabled")), "disabled dependency reported")
	check(d.cards.has("base:recruit") and d.cards["base:recruit"]["power"] == 7, "unrelated packs keep working")
	pm.set_enabled("alpha", true)
	runner.make_pack(root, "delta", [], ["base", "epsilon"])
	runner.make_pack(root, "epsilon", [], ["base", "delta"])
	runner.make_pack(root, "zeta", [], ["base", "missing_pack"])
	r = runner.fresh_db(pm)
	check(r[1].any(func(p): return p.contains("circular")), "circular dependency detected")
	check(r[1].any(func(p): return p.contains("not installed")), "missing dependency detected")
	check(not pm.load_order().has("zeta") and pm.load_order().has("beta"), "broken packs left out, others still load")
	runner.rm_tree(root)
	completed = true

func test_pack_import_export_duplicate_backup_restore():
	var root = "user://test_packs_io"
	runner.rm_tree(root)
	var PM = load("res://src/packs/pack_manager.gd")
	runner.make_pack(root, "alpha", [runner.pack_card("alpha:wolf", "Alpha Wolf")], ["base"], null,
		{"decks": [{"id": "alpha:deck", "name": "Wolves", "cards": {"alpha:wolf": 6, "base:recruit": 6}}]})
	var pm = PM.new(root)
	var file = root + "_exports/alpha.json"
	check(pm.export_pack("alpha", file), "pack exported")
	check(not pm.import_pack(file)["ok"] and pm.import_pack(file)["error"].contains("Update"), "installing over an existing pack is refused")
	check(pm.duplicate_pack("alpha", "alpha_copy"), "pack duplicated")
	var d = runner.fresh_db(pm)[0]
	var dr = runner.fresh_db(pm)
	check(d.cards.has("alpha_copy:wolf") and d.decks.has("alpha_copy:deck") and d.decks["alpha_copy:deck"]["cards"].has("alpha_copy:wolf"), "copy has its own ids and references: " + str(dr[1]))
	check(pm.manifest("alpha_copy")["name"].ends_with("(copy)"), "copy named")
	check(not pm.duplicate_pack("alpha", "alpha_copy") and not pm.duplicate_pack("alpha", "Bad Id"), "duplicate refuses taken or invalid ids")
	check(pm.delete_pack("alpha") and not pm.pack_ids().has("alpha"), "pack deleted")
	check(pm.backups("alpha").size() == 1, "delete keeps a backup")
	var r = pm.import_pack(file)
	check(r["ok"] and r["id"] == "alpha" and runner.fresh_db(pm)[0].cards.has("alpha:wolf"), "pack installed from file")
	# Update with a new version: the old one is backed up and can be restored.
	var bundle = JSON.parse_string(FileAccess.get_file_as_string(file))
	bundle["manifest"]["version"] = "2.0.0"
	bundle["content"]["cards"][0]["name"] = "Dire Wolf"
	runner.write_json(file, bundle)
	check(pm.import_pack(file, true)["ok"], "pack updated")
	check(pm.manifest("alpha")["version"] == "2.0.0" and runner.fresh_db(pm)[0].cards["alpha:wolf"]["name"] == "Dire Wolf", "update applied")
	var bks = pm.backups("alpha")
	check(bks.size() == 2 and bks[-1].contains("v1.0.0"), "update backed up the old version")
	check(pm.restore("alpha", bks[-1]), "restore accepted")
	check(pm.manifest("alpha")["version"] == "1.0.0" and runner.fresh_db(pm)[0].cards["alpha:wolf"]["name"] == "Alpha Wolf", "old version restored")
	check(pm.backups("alpha").size() == 3, "restore backed up the replaced version first")
	check(not pm.restore("alpha", "nope"), "unknown backup refused")
	for i in range(12):
		pm.backup("alpha")
	check(pm.backups("alpha").size() == PM.MAX_BACKUPS, "old backups pruned")
	runner.write_json(root + "_exports/junk.json", {"hello": 1})
	check(pm.import_pack(root + "_exports/junk.json")["error"] == "Not a pack file.", "junk file refused")
	runner.write_json(root + "_exports/bad.json", {"format": "poc-pack", "id": "../evil", "content": {}})
	check(not pm.import_pack(root + "_exports/bad.json")["ok"] and not DirAccess.dir_exists_absolute("user://evil"), "unsafe pack id refused")
	runner.write_json(root + "_exports/base.json", {"format": "poc-pack", "id": "base", "content": {}})
	check(not pm.import_pack(root + "_exports/base.json")["ok"], "a pack cannot claim the base id")
	runner.rm_tree(root)
	runner.rm_tree(root + "_exports")
	completed = true

func test_disabled_pack_keeps_saves_safe():
	var root = "user://test_studio_ui_packsafe"
	runner.rm_tree(root)
	SaveSystem.new("user://test_pack_profiles").delete_run("default")
	runner.make_pack(root, "extra", [runner.pack_card("extra:wolf", "Extra Wolf")], ["base"], null,
		{"relics": [{"id": "extra:charm", "name": "Extra Charm", "rarity": "common", "text": "Game Start: Create a Recruit in hand.", "abilities": [{"trigger": "game_start", "effects": [{"op": "create", "card": "base:recruit"}]}]}]})
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_pack_profiles"
	ui.packs_root = root
	ui._ready()
	check(ui.db.cards.has("extra:wolf") and ui.db.relics.has("extra:charm"), "pack content in the game: " + str(ui.content_problems))
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 314)
	ui.run.state["deck"].append("extra:wolf")
	ui.save_run()
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 315)
	check(ui.message.contains("Finish or abandon") and ui.screen_root.find_child("RunInProgress", true, false) != null, "a new adventure never overwrites a saved run")
	ui.message = ""
	# Relic loadout with a pack relic.
	var champ = ui.db.champions.keys()[0]
	ui.progression.profile["loadouts"][champ] = ["extra:charm", "", "", "", ""]
	ui.packs.set_enabled("extra", false)
	ui.reload_content()
	check(not ui.db.cards.has("extra:wolf"), "pack disabled")
	ui.resume_adventure()
	check(ui.screen == "menu" and ui.message.contains("not loaded") and ui.saves.load_run("default") != null, "resume refused but the save is kept")
	ui.message = ""
	ui.show_menu()
	check(ui.screen == "menu", "menu draws with a run that needs a disabled pack")
	var lo = ui.progression.loadout(champ)
	check(lo.size() == 0 or lo[0] == "", "missing relic shows as an empty slot")
	check(ui.progression.profile["loadouts"][champ][0] == "extra:charm", "save still holds the relic")
	if lo.size() > 1:
		ui.progression.profile["sandbox"] = true
		var other = ui.db.relics.keys().filter(func(id): return ui.db.relics[id].get("champion", "") in ["", champ])[0]
		check(ui.progression.equip_relic(champ, 1, other), "can equip another slot")
		check(ui.progression.profile["loadouts"][champ][0] == "extra:charm", "equipping another slot keeps the hidden relic")
		ui.progression.profile.erase("sandbox")
	ui.packs.set_enabled("extra", true)
	ui.reload_content()
	check(lo.size() == 0 or ui.progression.loadout(champ)[0] == "extra:charm", "relic back when the pack returns")
	ui.resume_adventure()
	check(ui.run != null and ui.screen == "adventure" and ui.run.state["deck"].has("extra:wolf"), "run resumes once the pack is enabled")
	ui.abandon_run()
	runner.rm_tree(root)
	completed = true

func test_packs_screen():
	var root = "user://test_studio_ui_packscreen"
	runner.rm_tree(root)
	runner.make_pack(root, "alpha", [runner.pack_card("alpha:wolf", "Alpha Wolf")])
	runner.make_pack(root, "beta", [], ["base", "alpha"], {"cards": [{"id": "base:recruit", "power": 4}]})
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_studio_profiles"
	ui.packs_root = root
	ui._ready()
	var before = ui.render_count
	ui.show_packs()
	check(ui.screen == "packs" and ui.render_count == before + 1, "packs screen opens")
	var p = ui.packs_ui
	p.io_path = root + "_x/alpha.json"
	check(ui.packs.export_pack("alpha", p.io_path), "export from the screen's path")
	ui.packs.delete_pack("alpha")
	ui.reload_content()
	check(ui.content_problems.any(func(x): return x.contains("not installed")), "missing dependency shown as a problem")
	p.on_install()
	check(p.note.contains("Installed") and ui.db.cards.has("alpha:wolf") and ui.db.cards["base:recruit"]["power"] == 4, "install from the screen reloads the game")
	p.on_install()
	check(p.note.contains("Update"), "second install explains Update")
	p.on_update()
	check(p.note.contains("Updated"), "update from the screen")
	ui.packs.set_enabled("beta", false)
	p._changed("x")
	check(ui.db.cards["base:recruit"]["power"] != 4, "disabling from the screen removes its overrides")
	check(ui.render_count > before + 3, "screen redrawn after each change")
	ui.show_menu()
	runner.rm_tree(root)
	runner.rm_tree(root + "_x")
	completed = true
