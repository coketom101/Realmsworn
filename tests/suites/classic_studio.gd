extends "res://tests/suite.gd"
# S. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.tudio
const Vocab = preload("res://src/content/vocabulary.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const StudioModel = preload("res://src/studio/studio_model.gd")

func test_studio_create_edit_undo_redo():
	var m = runner.fresh_studio("a")
	var id = m.create("cards", "Ember Imp")
	check(id == "custom:ember_imp", "id from name: " + id)
	check(m.validate_entry("cards", m.get_entry("cards", id)).is_empty(), "template card valid")
	var e = m.get_entry("cards", id).duplicate(true)
	e["power"] = 5
	e["abilities"] = [{"trigger": "on_play", "effects": [{"op": "damage", "target": "random_enemy", "amount": {"count": "allies"}}]}]
	check(m.update("cards", id, e), "updated")
	check(m.get_entry("cards", id)["power"] == 5, "power changed")
	check(m.undo() and m.get_entry("cards", id)["power"] == 2, "undo")
	check(m.redo() and m.get_entry("cards", id)["power"] == 5, "redo")
	var copy = m.duplicate_entry("cards", "base:troll")
	check(copy.begins_with("custom:") and m.get_entry("cards", copy)["health"] == 5, "base card duplicated into pack")
	check(m.search("cards", "ember").has(id) and not m.search("cards", "ember").has("base:troll"), "search")
	check(m.search("cards", "", "spell").has("base:bolt") and not m.search("cards", "", "spell").has(id), "type filter")
	check(m.delete("cards", copy) and m.get_entry("cards", copy) == null, "deleted")
	completed = true

func test_studio_save_reload_and_play():
	var m = runner.fresh_studio("b")
	var cid = m.create("cards", "Studio Brute")
	var card = m.get_entry("cards", cid).duplicate(true)
	card["power"] = 4
	card["health"] = 4
	m.update("cards", cid, card)
	var did = m.create("decks", "Studio Deck")
	var deck = m.get_entry("decks", did).duplicate(true)
	deck["cards"] = {cid: 3, "base:recruit": 3, "base:shieldbearer": 3, "base:troll": 3, "base:spark": 3, "base:bolt": 3,
		"base:leech": 3, "base:brute": 3, "base:scribe": 3, "base:mourner": 3}
	m.update("decks", did, deck)
	var eid = m.create("encounters", "Studio Fight")
	var enc = m.get_entry("encounters", eid).duplicate(true)
	enc["player"]["deck"] = did
	m.update("encounters", eid, enc)
	check(m.validate_all().is_empty(), "pack valid: " + str(m.validate_all()))
	check(m.save_pack(), "saved")
	var db2 = CardDB.new()
	db2.load_pack("res://content/base")
	var problems = db2.load_user_pack(m.dir())
	check(problems.is_empty() and db2.cards.has(cid) and db2.encounters.has(eid), "pack loads into the game: " + str(problems))
	var g = Combat.new(db2, 4)
	g.setup(db2.encounters[eid])
	var bot = AIPlayer.new("midrange")
	var steps = 0
	while g.phase != "over" and steps < 2000 and g.error == "":
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.apply(bot.choose(g, p)):
			break
	check(g.phase == "over" and g.error == "", "custom battle plays to the end")
	var m2 = StudioModel.new(db, m.root)
	check(m2.get_entry("cards", cid)["power"] == 4, "pack reloads in studio")
	completed = true

func test_studio_import_is_validated():
	var m = runner.fresh_studio("c")
	var path = "user://test_import_bundle.json"
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"format": "poc-pack", "schema_version": 1, "content": {
		"cards": [{"id": "custom:good", "name": "Good", "type": "unit", "cost": 1, "power": 1, "health": 1},
			{"id": "custom:evil", "name": "Evil", "type": "spell", "cost": 1, "speed": "fast", "effects": [{"op": "run_script", "code": "x"}]},
			{"id": "base:recruit", "name": "Hijack", "type": "unit", "cost": 0, "power": 9, "health": 9}]}}))
	f.close()
	var r = m.import_from(path)
	check(r["added"] == 1 and m.get_entry("cards", "custom:good") != null, "valid entry imported")
	check(m.get_entry("cards", "custom:evil") == null and not r["errors"].is_empty(), "invalid entry rejected")
	check(db.cards["base:recruit"]["power"] == 2, "base content cannot be overwritten by import")
	var out = "user://test_export_bundle.json"
	check(m.export_to(out), "exported")
	var m2 = runner.fresh_studio("d")
	var r2 = m2.import_from(out)
	check(r2["added"] == 1 and r2["errors"].is_empty(), "export/import round trip")
	check(m2.import_from(out)["skipped"] == 1, "duplicates skipped")
	var broken = m2.import_from("user://does_not_exist.json")
	check(not broken["errors"].is_empty(), "missing file reported")
	completed = true

func test_user_pack_loader_rejects_bad_entries():
	var root = "user://test_bad_pack"
	DirAccess.make_dir_recursive_absolute(root)
	var f = FileAccess.open(root + "/cards.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"cards": [{"id": "custom:bad", "name": "Bad", "type": "unit", "cost": 1, "power": 1, "health": 0}]}))
	f.close()
	f = FileAccess.open(root + "/decks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"decks": [{"id": "custom:deck", "name": "D", "cards": {"custom:bad": 3, "base:recruit": 9}}]}))
	f.close()
	var db2 = CardDB.new()
	db2.load_pack("res://content/base")
	var problems = db2.load_user_pack(root)
	check(not db2.cards.has("custom:bad") and not db2.decks.has("custom:deck"), "bad card and the deck using it are skipped")
	check(problems.size() >= 2, "problems reported")
	completed = true

func test_studio_screen_edit_save_playtest():
	var ui = runner.make_studio_ui("a")
	ui.show_studio()
	var s = ui.studio
	check(ui.screen == "studio", "studio opens")
	var drawn = ui.render_count
	s.on_new()
	check(ui.render_count == drawn + 1 and s.selected.begins_with("custom:"), "new card drawn and selected")
	var cid = s.selected
	s.working["name"] = "Studio Hero"
	s.working["power"] = 6
	s.commit()
	cid = s.selected
	check(s.model.get_entry("cards", cid)["power"] == 6, "form edit reaches the model")
	s.on_undo()
	check(s.model.get_entry("cards", s.selected)["power"] == 2 and s.selected != cid, "undo from the screen (the rename moved the id back)")
	s.on_redo()
	check(s.working["power"] == 6 and s.selected == cid, "redo resyncs the form")
	s.working["type"] = "spell"
	s.commit()
	check(s.working.get("speed", "") == "fast" and not s.working.has("power"), "changing type reshapes the card")
	s.working["type"] = "unit"
	s.commit()
	s.on_save()
	check(ui.db.cards.has(cid) and ui.content_problems.is_empty(), "saved card loads into the game: " + str(ui.content_problems))
	check(not ui.base_db.cards.has(cid) and s.model.db == ui.base_db, "studio edits on top of base content")
	s.on_playtest()
	check(ui.screen == "combat" and ui.battle_name.begins_with("Playtest"), "card playtest starts a battle")
	var in_deck = 0
	for p in ui.game.players[0]["deck"] + ui.game.players[0]["hand"]:
		in_deck += 1 if p == cid else 0
	check(in_deck == 6, "playtest deck holds the new card")
	ui.show_studio()
	check(ui.screen == "studio" and s.selected == cid, "studio keeps its place")
	completed = true

func test_studio_screen_renders_every_kind_and_op():
	var ui = runner.make_studio_ui("b")
	ui.show_studio()
	var s = ui.studio
	for k in StudioModel.KINDS:
		s.select_kind(k)
		var before = ui.render_count
		s.on_new()
		check(ui.render_count == before + 1, "form renders: " + k)
		check(s.model.validate_entry(k, s.model.get_entry(k, s.selected)).is_empty(), "template valid: " + k)
		s.on_duplicate()
		check(ui.render_count == before + 2 and s.model.is_custom(k, s.selected), "duplicate renders: " + k)
		s.on_delete()
		check(s.selected == "", "delete clears selection: " + k)
	completed = true

# Split from the test above (2026-12-18): pages redrawn outside the scene tree are only freed between tests, and the
# two halves together peaked at 2.8 GB in one CI part.
func test_studio_rule_builder_draws_every_op_and_condition():
	var ui = runner.make_studio_ui("b")
	ui.show_studio()
	var s = ui.studio
	# One ability holding every effect and every condition, so each parameter editor is drawn.
	s.select_kind("powers")
	s.on_new()
	var effects = []
	for op in Vocab.OPS:
		effects.append(Vocab.default_effect(op))
	var conds = []
	for t in Vocab.CONDITIONS:
		conds.append(Vocab.default_condition(t))
	s.working["abilities"] = [{"trigger": "round_start", "conditions": conds, "effects": effects, "restriction": {"per_round": 1}}]
	var before = ui.render_count
	s.commit()
	check(ui.render_count == before + 1, "rule builder draws every op and condition")
	s.select_kind("cards")
	s.select_entry("base:troll")
	check(not s.model.is_custom("cards", "base:troll") and ui.render_count == before + 3, "base entries open read-only")
	s.search_text = "troll"
	s.filter = "unit"
	s.show()
	check(s.model.search("cards", "troll", "unit").has("base:troll"), "search and filter")
	completed = true

func test_studio_bad_pack_is_reported_not_fatal():
	var ui = runner.make_studio_ui("c")
	var root = ui.packs_root + "/custom"
	DirAccess.make_dir_recursive_absolute(root)
	var f = FileAccess.open(root + "/cards.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"cards": [{"id": "custom:broken", "name": "Broken", "type": "unit", "cost": 1, "power": 1, "health": 0}]}))
	f.close()
	var problems = ui.reload_content()
	check(not problems.is_empty() and not ui.db.cards.has("custom:broken"), "broken entry left out")
	ui.show_menu()
	check(ui.screen == "menu", "menu still works with a broken pack")
	ui.show_studio()
	ui.studio.model.load_pack()
	check(ui.studio.model.get_entry("cards", "custom:broken") != null, "studio still opens the broken entry so it can be fixed")
	completed = true

func test_every_screen_draws_in_the_new_style():
	var ui = runner.make_studio_ui("screens")
	var before = ui.render_count
	ui.menus.show_menu()
	ui.menus.show_adventures()
	ui.menus.show_battles()
	for tab in ["relics", "rewards", "deck"]:
		ui.menus._on_champion_tab("base:champ_veyra", tab)
	ui.menus.show_constellation("base:champ_veyra")
	check(ui.render_count == before + 7, "menu, adventures, battles, 3 champion tabs and constellation draw: %d" % (ui.render_count - before))
	check(ui.CardWidget != null and UITheme.display(700, 2) != null, "display font loads from assets/fonts")
	ui.start_game("base:enc_hours", 5)
	check(ui._primary()[0] == "READY", "ring offers to keep the opening hand")
	ui._on_hand(0)
	check(ui._primary()[0] == "SWAP 1", "ring counts mulligan swaps")
	ui._on_hand(0)
	ui._on_confirm_mulligan()
	check(ui._primary()[0] in ["PASS", "END ROUND", "ENEMY TURN"], "ring shows pass during the main phase: " + ui._primary()[0])
	var drawn = ui.render_count
	ui._on_toggle_log()
	check(ui.show_log and ui.render_count == drawn + 1, "battle log opens")
	ui._on_toggle_log()
	completed = true
