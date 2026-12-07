extends "res://tests/suite.gd"
# The studio leftovers from the 2026-12-06 gap check: a form for subtype counts and "the <subtype> cards in your
# hand", the reward profile blocks that were JSON only (comeback, curses, revive, relic rank numbers) plus an
# adventure's own payout, and pack export that carries every kind, its pictures and its music.
const StudioScreen = preload("res://src/ui/studio_screen.gd")
const Describe = preload("res://src/content/describe.gd")
const Validator = preload("res://src/content/validator.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")

func _studio(name):
	var ui = runner.make_studio_ui("gaps3_" + name)
	ui.show_studio()
	return ui

# Finds a control on the page now shown (redrawn pages stay in the tree, hidden, until the next frame frees them).
func _find(root, name) -> Variant:
	if root is Node and root.get("screen_root") != null:
		for page in root.screen_root.get_children():
			if not page.is_queued_for_deletion():
				var hit = page.find_child(name, true, false)
				if hit != null:
					return hit
		return null
	return root.find_child(name, true, false)

func _new_spell(s):
	s.select_kind("cards")
	s.on_new()
	s.working["type"] = "spell"
	s.working["speed"] = "burst"
	s.working["effects"] = [{"op": "draw", "amount": {"subtype_count": "soldier", "in": "hand"}},
		{"op": "reduce_cost", "cards": "hand_subtype:soldier", "amount": 1}]
	s.commit()

func test_subtype_count_value_has_a_form():
	check(StudioScreen.value_parts({"subtype_count": "soldier"})[0] == "subtype", "a plain subtype count is the subtype mode")
	var p = StudioScreen.value_parts({"add": [{"mul": [{"subtype_count": "beast", "in": "deck"}, 2]}, 1]})
	check(p[0] == "subtype" and p[1] == {"subtype_count": "beast", "in": "deck"} and p[2] == 2 and p[3] == 1, "times and plus around it: " + str(p))
	check(StudioScreen.value_parts({"subtype_count": "beast", "in": "space"})[0] == "advanced", "an unknown place stays advanced")
	check(Describe.value(db, {"subtype_count": "soldier", "in": "deck"}).contains("cards in deck"), "the words name the place: " + Describe.value(db, {"subtype_count": "soldier", "in": "deck"}))
	var ui = _studio("value")
	var s = ui.studio
	s.select_kind("cards")
	s.on_new()
	var row = HBoxContainer.new()
	var d = {"amount": 1}
	s._value_editor(row, d, "amount", true)
	var mode = row.get_child(0) as OptionButton
	var at = -1
	for i in mode.item_count:
		if mode.get_item_metadata(i) == "subtype":
			at = i
	check(at >= 0, "the value modes offer Subtype count")
	mode.item_selected.emit(at)
	check(typeof(d["amount"]) == TYPE_DICTIONARY and d["amount"].has("subtype_count") and db.subtypes.has(d["amount"]["subtype_count"]), "picking it writes a real subtype: " + str(d["amount"]))
	row.free()
	row = HBoxContainer.new()
	d = {"amount": {"subtype_count": "soldier"}}
	s._value_editor(row, d, "amount", true)
	var place = _find(row, "SubtypeCountPlace") as OptionButton
	var pick = _find(row, "SubtypeCountPick") as OptionButton
	check(place != null and pick != null, "the form has a subtype and a place")
	for i in place.item_count:
		if place.get_item_metadata(i) == "hand":
			place.item_selected.emit(i)
	check(d["amount"] == {"subtype_count": "soldier", "in": "hand"}, "the place is written: " + str(d["amount"]))
	row.free()
	ui.free()
	completed = true

func test_hand_pick_offers_every_subtype():
	var ui = _studio("hand")
	var s = ui.studio
	var picks = s.hand_picks()
	for sub in db.subtypes:
		check(picks.has("hand_subtype:" + sub), "the hand pick lists " + sub)
	check(Describe.hand(db, "hand_subtype:soldier").contains(db.subtypes["soldier"]["name"]), "named by the subtype: " + Describe.hand(db, "hand_subtype:soldier"))
	check(Describe.effect(db, {"op": "reduce_cost", "cards": "hand_subtype:soldier", "amount": 1}).find("?") == -1, "no '?' in the effect's words")
	_new_spell(s)
	var e = s.model.get_entry("cards", s.selected)
	check(s.model.validate_entry("cards", e).is_empty(), "a spell using both validates: " + str(s.model.validate_entry("cards", e)))
	var hp = _find(ui, "HandPick") as OptionButton
	check(hp != null and hp.get_item_metadata(hp.selected) == "hand_subtype:soldier", "the form shows the subtype pick that is set")
	ui.free()
	completed = true

func test_reward_profile_blocks_and_adventure_payout_have_forms():
	var ui = _studio("eco")
	var s = ui.studio
	s.select_kind("economy")
	s.on_new()
	var id = s.selected
	var v = Validator.new(db)
	check(_find(ui, "ComebackOn") != null and _find(ui, "ReviveFull") != null and _find(ui, "CursePay_partner_xp_percent") != null, "comeback, revive and curse pay are on the form")
	(_find(ui, "ComebackOn") as CheckBox).toggled.emit(true)
	check(s.working.get("comeback", {}).get("count", 0) == 3, "turning the comeback boon on writes its block")
	(_find(ui, "ReviveFull") as CheckBox).toggled.emit(true)
	# (a SpinBox outside the scene tree sends no signal when its value is set, so the test sends it)
	(_find(ui, "CursePay_gold_per_win_per_heat") as SpinBox).value_changed.emit(7)
	(_find(ui, "RankScale3") as SpinBox).value_changed.emit(2.5)
	var e = s.model.get_entry("economy", s.selected)
	check(e.get("revive_full_health", false) == true and int(e["curses"]["gold_per_win_per_heat"]) == 7 and is_equal_approx(float(e["relic_upgrades"]["scale"][2]), 2.5), "the edits are saved: " + str(e.get("curses")))
	check(s.model.validate_entry("economy", e).is_empty(), "the profile validates: " + str(s.model.validate_entry("economy", e)))
	# A copy of the bundled profile (it has a curses block) is valid in the studio too.
	var copy = db.economy["base:economy_normal"].duplicate(true)
	check(v.validate("economy", copy).is_empty(), "the bundled profile validates: " + str(v.validate("economy", copy)))
	copy["curses"]["oops"] = 1
	check(not v.validate("economy", copy).is_empty(), "unknown curse pay fields are refused")
	copy = db.economy["base:economy_normal"].duplicate(true)
	copy["relic_upgrades"]["scale"] = [1, 11]
	check(not v.validate("economy", copy).is_empty(), "a rank scale above 10 is refused")
	# An adventure's own payout.
	s.select_kind("adventures")
	s.on_new()
	var own = _find(ui, "OwnRewards") as CheckBox
	check(own != null and not own.button_pressed, "own rewards start off")
	own.toggled.emit(true)
	var adv = s.model.get_entry("adventures", s.selected)
	check(adv.has("rewards") and adv["rewards"].has("win"), "turning them on writes win and loss: " + str(adv.get("rewards")))
	(_find(ui, "OwnRewards") as CheckBox).toggled.emit(false)
	check(not s.model.get_entry("adventures", s.selected).has("rewards"), "and off removes them")
	ui.free()
	completed = true

func test_pack_export_carries_every_kind_pictures_and_music():
	var root = "user://test_gaps3_packs"
	var art = "user://test_gaps3_art"
	var out = "user://test_gaps3_out"
	for dir in [root, art, out, root + "_b"]:
		runner.rm_tree(dir)
	runner.make_pack(root, "omega", [runner.pack_card("omega:wolf", "Omega Wolf")], ["base"], null,
		{"relics": [{"id": "omega:charm", "name": "Omega Charm", "rarity": "common", "text": "Game Start: draw a card.",
			"abilities": [{"trigger": "game_start", "effects": [{"op": "draw", "amount": 1}]}]}]})
	# a fragment file, a second kind beyond the old list (subtypes) and music
	runner.write_json(root + "/omega/cards/more.json", {"schema_version": 1, "cards": [runner.pack_card("omega:cub", "Omega Cub")]})
	var ogg = FileAccess.get_file_as_bytes("res://assets/music/alternates/stinger_victory_fanfare.ogg")
	check(ogg.size() > 4, "test music read")
	DirAccess.make_dir_recursive_absolute(root + "/omega/music")
	var f = FileAccess.open(root + "/omega/music/howl.ogg", FileAccess.WRITE)
	f.store_buffer(ogg)
	f.close()
	runner.write_json(root + "/omega/music.json", {"schema_version": 1, "music": [{"id": "omega:howl", "name": "Howl", "file": "music/howl.ogg", "author": "Test", "license": "CC0", "slots": ["menu"]}]})
	# drop-in art for the cub and the charm (as bundled packs keep theirs in the game's art/)
	var img = Image.create(32, 24, false, Image.FORMAT_RGB8)
	img.fill(Color(0.8, 0.2, 0.1))
	DirAccess.make_dir_recursive_absolute(art + "/cards")
	DirAccess.make_dir_recursive_absolute(art + "/relics")
	img.save_png(art + "/cards/omega--cub.png")
	img.save_jpg(art + "/relics/omega--charm.jpg")
	ArtFolder.roots_override = [art]
	ArtFolder.reset()
	var pm = PackManager.new(root)
	check(pm.entry_counts("omega").get("cards", 0) == 2, "fragment files are counted: " + str(pm.entry_counts("omega")))
	var file = out + "/omega.json"
	check(pm.export_pack("omega", file), "exported")
	check(pm.last_export == {"pictures": 2, "music": 1}, "two pictures and the music went in: " + str(pm.last_export))
	var bundle = JSON.parse_string(FileAccess.get_file_as_string(file))
	check(bundle["content"]["cards"].size() == 2, "both card files are in the export")
	var cub = bundle["content"]["cards"].filter(func(c): return c["id"] == "omega:cub")[0]
	check(Validator.valid_image_path(cub["art"]["image"]) and bundle["images"].has(cub["art"]["image"]), "the cub names its carried picture: " + str(cub["art"]))
	var small = out + "/omega_small.json"
	check(pm.export_pack("omega", small, false) and pm.last_export["pictures"] == 0, "export without art carries no drop-in pictures")
	ArtFolder.roots_override = [art + "_none"]
	ArtFolder.reset()
	# Install it somewhere else: everything loads, with its own picture and music.
	var pm2 = PackManager.new(root + "_b")
	var r = pm2.import_pack(file)
	check(r["ok"], "installed: " + str(r))
	var got = runner.fresh_db(pm2)
	var d2 = got[0]
	check(got[1].is_empty(), "no problems: " + str(got[1]))
	check(d2.cards.has("omega:wolf") and d2.cards.has("omega:cub") and d2.relics.has("omega:charm"), "every entry arrived")
	check(d2.art_file("omega:cub").begins_with(root + "_b") and ArtFolder.load_image(d2.art_file("omega:cub")) != null, "the cub shows its picture from the installed pack: " + d2.art_file("omega:cub"))
	check(ArtFolder.find("relics", "omega:charm").begins_with(root + "_b"), "so does the relic: " + ArtFolder.find("relics", "omega:charm"))
	check(d2.music_files.has("omega:howl") and FileAccess.get_file_as_bytes(d2.music_files["omega:howl"]) == ogg, "the music file arrived intact")
	# Updating keeps one copy of each entry even when the old copy had fragment files.
	runner.write_json(root + "_b/omega/cards/stale.json", {"schema_version": 1, "cards": [runner.pack_card("omega:cub", "Omega Cub")]})
	check(pm2.import_pack(file, true)["ok"] and runner.fresh_db(pm2)[1].is_empty(), "an update leaves no doubled entries")
	# Untrusted files: a music file that is not Ogg and a picture that is not a picture are left out.
	bundle["id"] = "omega_bad"
	bundle["files"] = {"music/howl.ogg": Marshalls.raw_to_base64("#!/bin/sh".to_utf8_buffer()), "../evil.ogg": bundle["files"]["music/howl.ogg"]}
	bundle["images"] = {cub["art"]["image"]: Marshalls.raw_to_base64("not a picture".to_utf8_buffer())}
	runner.write_json(out + "/bad.json", bundle)
	check(pm2.import_pack(out + "/bad.json")["ok"], "the bad file still installs its content")
	check(not FileAccess.file_exists(root + "_b/omega_bad/music/howl.ogg") and not FileAccess.file_exists(root + "_b/evil.ogg"), "but not the fake music or a path outside the pack")
	check(not FileAccess.file_exists(root + "_b/omega_bad/" + cub["art"]["image"]), "nor the fake picture")
	ArtFolder.roots_override = []
	ArtFolder.pack_pictures = {}
	ArtFolder.reset()
	for dir in [root, art, out, root + "_b"]:
		runner.rm_tree(dir)
	completed = true

func test_art_names_are_valid_and_unique():
	var taken = {}
	for id in ["omega:wolf", "omega:Wolf!", "plain", "omega:" + "x".repeat(120)]:
		var n = PackManager.art_name("cards", id, "jpg", taken)
		check(Validator.valid_image_path(n) and not taken.has(n), "valid and new: " + n)
		taken[n] = true
	completed = true
