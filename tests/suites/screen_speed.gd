extends "res://tests/suite.gd"
# Slow pages sweep (2026-12-08, Thomas: "a sweep of error checks on why pages take long to load"). tools/screen_sweep.gd
# times every screen; these tests keep the fixes honest: the card grids that make no node for far-off cards, the
# saved Codex index, the remembered pack counts and the answers that are now worked out once instead of per entry.
const LazyList = preload("res://src/ui/lazy_list.gd")
const Codex = preload("res://src/content/codex.gd")
const CardText = preload("res://src/ui/card_text.gd")
const Marks = preload("res://src/progression/marks.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")

# Outside the scene tree (tests, tools) a grid builds every entry straight into its parent, as slot() does.
func test_grid_outside_the_tree_builds_every_entry():
	var box = VBoxContainer.new()
	var builds = []
	for i in range(30):
		builds.append(func(into):
			var l = Label.new()
			l.text = str(i)
			into.add_child(l))
	check(LazyList.grid(box, Vector2(10, 10), builds) == null, "no grid outside the tree")
	check(box.get_child_count() == 30 and box.get_child(29).text == "29", "every entry is in the list itself: %d" % box.get_child_count())
	box.free()
	completed = true

# Where a grid puts its cells and how tall it says it is, from its width (pure layout sums).
func test_grid_lays_cells_out_in_rows():
	var grid = LazyList.Grid.new()
	grid.cell = Vector2(100, 140)
	grid.gap = Vector2(14, 14)
	grid.builds = []
	for i in range(25):
		grid.builds.append(func(_c): pass)
	grid.size = Vector2(500, 0)
	grid._cols = grid.columns()
	check(grid._cols == 4, "four 100 px cells and their gaps fit in 500 px: %d" % grid._cols)
	check(grid.cell_rect(5) == Rect2(Vector2(114, 154), Vector2(100, 140)), "cell 5 is row 2, column 2: %s" % grid.cell_rect(5))
	check(grid._get_minimum_size().y == 7 * 154 - 14, "seven rows tall: %s" % grid._get_minimum_size())
	grid.wide = true
	grid._cols = grid.columns()
	check(grid._cols == 1 and grid.cell_rect(3).size.x == 500 and grid.cell_rect(3).position.y == 3 * 154, "wide rows fill the width, one per line")
	grid.free()
	completed = true

# The Codex's index of where everything is used is saved under the content's key and read back the same.
func test_codex_index_is_saved_and_read_back():
	var dir = "user://test_codex_cache_%d" % OS.get_process_id()
	var before = [Codex.cache_dir, db.content_key]
	Codex.cache_dir = dir
	db.content_key = "test-%d" % Time.get_ticks_usec()
	var made = Codex.new(db)
	check(made._packed.is_empty() and not made._refs.is_empty(), "the first one builds the index")
	var files = DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray()
	check(files.size() == 1, "and saves it: %s" % str(files))
	var read = Codex.new(db)
	check(not read._packed.is_empty(), "the second one reads it")
	var same = true
	var n = 0
	for id in made._refs:
		n += 1
		if n % 37 != 0:
			continue
		var a = made._refs[id].map(func(s): return JSON.stringify(s, "", true))
		var b = read.refs(id).map(func(s): return JSON.stringify(s, "", true))
		a.sort()
		b.sort()
		if a != b:
			same = false
			print("  differs: ", id)
			break
	check(same and read._deck_users == made._deck_users, "with the same sources")
	var e = made.entries("cards")[0]
	check(JSON.stringify(made.detail("cards", e["id"])) == JSON.stringify(read.detail("cards", e["id"])), "and the same details")
	db.content_key = "other-%d" % Time.get_ticks_usec()
	check(Codex.new(db)._packed.is_empty(), "other content builds its own")
	db.content_key = ""
	Codex.new(db)
	check(DirAccess.get_files_at(dir).size() <= 2, "content without a key is never saved, and old files go")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	Codex.cache_dir = before[0]
	db.content_key = before[1]
	completed = true

# A bundled pack's entry counts are remembered (and saved) instead of reading its files again.
func test_pack_counts_are_remembered():
	var before = PackManager.counts_file
	PackManager.counts_file = "user://test_pack_counts_%d.json" % OS.get_process_id()
	PackManager._counts_memo = null
	var pm = PackManager.new("user://test_packs_none", "res://content/packs")
	var ids = pm.bundled_ids()
	check(not ids.is_empty(), "there are bundled packs")
	if not ids.is_empty():
		var id = ids[0]
		var fresh = pm._count_entries(id)
		check(pm.entry_counts(id) == fresh, "the first count reads the files: %s" % str(fresh))
		check(FileAccess.file_exists(PackManager.counts_file), "and is saved")
		PackManager._counts_memo = null
		check(pm.entry_counts(id) == fresh, "a later start reads it back")
	DirAccess.remove_absolute(PackManager.counts_file)
	PackManager.counts_file = before
	PackManager._counts_memo = null
	completed = true

# Keyword look-ups in rules text are remembered per text; the answers are the same and callers get their own copy.
func test_glossary_answers_stay_the_same():
	var text = ""
	for id in db.cards:
		if str(db.cards[id].get("text", "")).length() > 40 and not CardText.glossary(str(db.cards[id]["text"]), db.keywords).is_empty():
			text = str(db.cards[id]["text"])
			break
	check(text != "", "a card text that names keywords")
	var a = CardText.glossary(text, db.keywords)
	a[0]["name"] = "changed"
	var b = CardText.glossary(text, db.keywords)
	check(b[0]["name"] != "changed", "a caller's changes do not reach the next answer")
	var other = {"x:kw": {"name": "Zorbleflex", "text": "Made up."}}
	check(CardText.glossary("Zorbleflex units.", other).size() == 1 and CardText.glossary("Zorbleflex units.", db.keywords).is_empty(),
		"another keyword table gets its own answers")
	completed = true

# Marks are sorted and indexed once per content; a champion's own mark is the same as walking the list.
func test_own_marks_match_the_list():
	var ui = runner.make_ui(3)
	var m = Marks.new(ui.db, ui.progression)
	var all = m.ids()
	var bad = 0
	var n = 0
	for champ in ui.db.champions:
		n += 1
		if n % 5 != 0:
			continue
		for slot in [3, 6]:
			var walk = ""
			for id in all:
				if str(ui.db.marks[id].get("champion", "")) == champ and m.slot_of(id) == slot:
					walk = id
					break
			if m.own_mark(champ, slot) != walk:
				bad += 1
	check(bad == 0, "own marks found through the index: %d differ" % bad)
	all.append("not a mark")
	check(not m.ids().has("not a mark"), "callers get their own copy of the list")
	ui.free()
	completed = true

# Journey legs no longer ask adventure_champions (which sorted every champion) for "any champion" adventures.
func test_journey_legs_unchanged_for_any_champion_adventures():
	var ui = runner.make_ui(3)
	var j = Journeys.new(ui.db, ui.progression)
	var n = 0
	for champ in ui.db.champions:
		n += 1
		if n % 20 != 0:
			continue
		for leg in j.legs(champ):
			var adv = ui.db.adventures.get(leg["adventure"], {})
			check(leg["adventure"] == "" or ui.db.adventure_champions(adv).has(champ), "%s may take %s" % [champ, leg["adventure"]])
	ui.free()
	completed = true

# The content card list is kept while the card table is unchanged, and follows it when cards come and go.
func test_content_card_ids_follow_the_table():
	var before = db.content_card_ids()
	db.cards["test:speed_card"] = {"id": "test:speed_card", "name": "Speed", "type": "spell", "cost": 1}
	check(db.content_card_ids().has("test:speed_card"), "a new card is listed")
	db.cards.erase("test:speed_card")
	check(not db.content_card_ids().has("test:speed_card") and db.content_card_ids().size() == before.size(), "and leaves the list again")
	var list = db.content_card_ids()
	list.clear()
	check(db.content_card_ids().size() == before.size(), "callers get their own copy")
	completed = true
