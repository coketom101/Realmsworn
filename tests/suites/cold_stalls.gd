extends "res://tests/suite.gd"
# Game feel round 21 (2026-12-18, thread "Raise game feel to a full 10"): the first time something happens it no
# longer stalls the frame. Painted layers that start later load their pictures on a thread (PaintedFx._prepare /
# _spawn_later), battle start makes every code-made stand-in on workers (PaintedFx.warm), the deck piles' seeded-card
# index is saved by content key (SeededCards), and menu pages stop redoing work on every visit (card library region
# and set lists, Codex facets, cosmetic NEW counts inside one Goals.batch).
const PaintedFx = preload("res://src/ui/vfx/painted_fx.gd")
const SeededCards = preload("res://src/content/seeded_cards.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
const Codex = preload("res://src/content/codex.gd")

func test_later_layers_load_their_painting_on_a_thread():
	var el = "light_pillar"
	check(PaintedFx.painted(el), "a painted element to try: " + el)
	PaintedFx._tex.erase(el)
	var path = PaintedFx.element_path(el)
	PaintedFx._loading.erase(path)
	check(PaintedFx._prepare(el), "a painting not in memory starts loading")
	check(PaintedFx._loading.has(path), "on a loader thread")
	check(PaintedFx._prepare(el), "asking again while it loads still waits (no second request)")
	check(PaintedFx.texture(el) != null, "the layer gets its picture when it is made")
	check(not PaintedFx._loading.has(path), "the finished load is picked up")
	check(not PaintedFx._prepare(el), "a painting in memory is made at once")
	check(PaintedFx.LATE_LOAD > 0.0 and PaintedFx.LATE_LOAD < 0.3, "only layers that start a little later wait")
	completed = true

func test_battle_start_makes_every_stand_in():
	var before = PaintedFx.quality
	PaintedFx.quality = "full"
	PaintedFx.warm()
	for kind in PaintedFx.BUILTINS:
		check(PaintedFx._built.has(kind) or PaintedFx._built_tasks.has(kind), "%s is made or being made" % kind)
	check(PaintedFx.WARM_EFFECTS.slice(0, 2) == ["round_sweep", "mana_refill"], "the first redraws' effects warm first")
	PaintedFx.finish_tasks()
	check(PaintedFx._built_tasks.is_empty(), "closing waits for every worker")
	for kind in PaintedFx.BUILTINS:
		check(PaintedFx.built(kind) != null, "%s draws" % kind)
	check(not PaintedFx._prepare("soft"), "a made stand-in needs no wait")
	PaintedFx.quality = before
	completed = true

func test_seeded_cards_are_saved_by_content_key():
	var d = runner.bundled_db()
	var before = [SeededCards.cache_dir, d.content_key]
	var dir = "user://test_seeded_cache_%d" % OS.get_process_id()
	SeededCards.cache_dir = dir
	d.content_key = "test-key-%d" % OS.get_process_id()
	SeededCards._cache.erase(d.get_instance_id())
	var built = SeededCards.of(d)
	check(FileAccess.file_exists(SeededCards._saved_path(d)), "the index is saved")
	SeededCards._cache.erase(d.get_instance_id())
	var read = SeededCards.of(d)
	check(read == built, "and read back the same: %d cards" % read.size())
	check(read.has("expansion1:chime"), "Chimes are still there")
	d.content_key = ""
	check(SeededCards._saved_path(d) == "", "content without a key is never saved")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	SeededCards.cache_dir = before[0]
	d.content_key = before[1]
	SeededCards._cache.erase(d.get_instance_id())
	completed = true

func test_library_lists_are_kept_and_copied():
	var lib = CardLibrary.new(db)
	var r = lib.region_names()
	check(not r.is_empty() and r == lib._make_region_names(), "regions as before")
	r.append("Nowhere")
	check(not lib.region_names().has("Nowhere"), "a caller's change never reaches the kept list")
	var s = lib.set_ids()
	check(s == lib._make_set_ids() and s[0] == "base", "sets as before, base first")
	completed = true

func test_codex_facets_are_kept_and_copied():
	var c = Codex.new(db)
	var f = c.facets("cards")
	check(f == c._make_facets("cards"), "facets as before")
	f["sets"].append("nowhere")
	check(not c.facets("cards")["sets"].has("nowhere"), "a caller's change never reaches the kept facets")
	completed = true

func test_cosmetic_counts_match_inside_a_batch():
	var ui = make_ui(21)
	var cos = ui.cosmetics()
	var plain = cos.order.filter(func(id): return not cos.items[id].get("unlock", {}).get("default", false) and not cos.profile["cosmetics"]["seen"].has(id) and cos.is_owned(id))
	check(cos.unseen() == plain, "NEW looks are the same counted in one batch")
	check(cos.owned_count()[0] == cos.order.filter(func(id): return cos.is_owned(id)).size(), "owned count the same")
	var q = {"stat": "champions_unlocked"}
	var outside = ui.goals.state_value(q)
	check(ui.goals.batch(func(): return [ui.goals.state_value(q), ui.goals.state_value(q)]) == [outside, outside], "champions unlocked counted once per batch, same number")
	completed = true
