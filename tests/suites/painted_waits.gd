extends "res://tests/suite.gd"
# Game feel round 22 (2026-12-18, thread "Raise game feel to a full 10"): no painted effect reads its picture from
# disk in the frame a move is drawn. A layer that starts at once waits a frame or two for its loader thread
# (PaintedFx._place / _spawn_when_in), every painted layer goes that way (keyword pieces, champion bursts, region
# signatures too), and after each battle redraw the paintings the board may show next start loading ahead
# (battle_screen._prefetch_fx -> PaintedFx.prefetch), counted against the paintings' memory budget.
const PaintedFx = preload("res://src/ui/vfx/painted_fx.gd")

func _forget(el):
	if PaintedFx._tex.has(el):
		PaintedFx._tex_bytes -= PaintedFx._bytes(PaintedFx._tex[el])
		PaintedFx._tex.erase(el)

func _layer_of(effect, el):
	for l in PaintedFx.layers(effect, 1, "full"):
		if str(l.get("el", "")) == el:
			return l
	return {}

func test_a_layer_that_starts_at_once_waits_for_its_picture():
	var before = PaintedFx.quality
	PaintedFx.quality = "full"
	var el = "slash_sheet"
	var l = _layer_of("clash", el)
	check(not l.is_empty() and PaintedFx.painted(el), "clash draws the painted slash sheet")
	_forget(el)
	var path = PaintedFx.element_path(el)
	if PaintedFx._loading.has(path):
		PaintedFx.texture(el)
		_forget(el)
	var layer = Control.new()
	runner.root.add_child(layer)
	check(PaintedFx._place(layer, Vector2.ZERO, l, 0.0, 1.0) == null, "a layer whose picture isn't in memory waits")
	check(PaintedFx._loading.has(path), "its picture loads on a loader thread")
	check(layer.get_children().filter(func(c): return c is Sprite2D).is_empty(), "nothing is read from disk in this frame")
	check(PaintedFx.WAIT_MAX > 0.05 and PaintedFx.WAIT_MAX <= 0.3, "it waits a few frames at most")
	check(PaintedFx.texture(el) != null and PaintedFx._is_in(el), "once loaded the picture is in")
	var s = PaintedFx._place(layer, Vector2.ZERO, l, 0.0, 1.0)
	check(s is Sprite2D, "a layer whose picture is in memory is made at once")
	check(PaintedFx._is_in("soft") or PaintedFx._built_tasks.has("soft"), "stand-ins count as in once made")
	layer.free()
	PaintedFx.finish_tasks()
	PaintedFx.quality = before
	completed = true

func test_every_painted_layer_goes_through_the_wait():
	var src = FileAccess.get_file_as_string("res://src/ui/vfx/painted_fx.gd")
	for fn in ["static func champion_burst", "static func keyword_underlay", "static func put"]:
		var at = src.find(fn)
		var end = src.find("\nstatic func ", at + 1)
		var body = src.substr(at, (end if end != -1 else src.length()) - at)
		check(at != -1 and body.find("_place(") != -1 and body.find("_spawn(") == -1, "%s makes its layer through _place" % fn)
	completed = true

func test_prefetch_counts_loads_against_the_budget():
	var before = PaintedFx.quality
	var mb = PaintedFx.cache_mb
	PaintedFx.quality = "full"
	for el in ["death_soul_sheet", "impact_burst"]:
		var path = PaintedFx.element_path(el)
		if PaintedFx._loading.has(path):
			PaintedFx.texture(el)
		_forget(el)
	PaintedFx._settle_loads()
	var pending = 0
	for p in PaintedFx._loading:
		pending += PaintedFx._cost(PaintedFx._loading[p])
	# room for one single picture (1 MB) but not a sheet (4 MB)
	PaintedFx.cache_mb = (PaintedFx._tex_bytes + pending + 2 * 1048576) / 1048576.0
	PaintedFx.prefetch(["death_soul_sheet", "impact_burst"], 1.0)
	check(not PaintedFx._loading.has(PaintedFx.element_path("death_soul_sheet")), "a sheet that doesn't fit the budget waits")
	check(PaintedFx._loading.has(PaintedFx.element_path("impact_burst")), "a picture that fits starts loading")
	check(PaintedFx._cost("death_soul_sheet") == 4194304 and PaintedFx._cost("impact_burst") == 1048576, "sheets count 4 MB, pictures 1 MB")
	PaintedFx.cache_mb = 4096.0
	OS.delay_msec(50)
	var t0 = Time.get_ticks_msec()
	while ResourceLoader.load_threaded_get_status(PaintedFx.element_path("impact_burst")) == ResourceLoader.THREAD_LOAD_IN_PROGRESS and Time.get_ticks_msec() - t0 < 5000:
		OS.delay_msec(10)
	PaintedFx._settle_loads()
	check(not PaintedFx._loading.has(PaintedFx.element_path("impact_burst")) and PaintedFx._tex.has("impact_burst"), "a finished load goes into the cache (counted there)")
	check(PaintedFx.elements_of(["clash"]).has("slash_sheet") and PaintedFx.elements_of(["nope"]).is_empty(), "effects list their pictures")
	PaintedFx.cache_mb = mb
	PaintedFx.quality = before
	completed = true

func test_battle_redraw_fetches_what_the_board_may_show():
	var before = PaintedFx.quality
	var mb = PaintedFx.cache_mb
	var ui = make_ui(3)
	PaintedFx.quality = "full"
	PaintedFx.cache_mb = 4096.0
	var g = ui.game
	var want = []
	for id in g.players[ui.ME]["hand"]:
		for el in ui.BattleFx.Entrance.elements(ui._screen_part()._region_of_card(id)):   # how it arrives (card_entrance.gd)
			want.append(el)
		for kw in g.db.cards.get(g.db.base_of(id), {}).get("keywords", []):
			var own = PaintedFx.own_painting({"id": kw})
			if own != "":
				want.append(own)
	check(not want.is_empty(), "the starter hand has cards with paintings to fetch")
	for el in want:
		_forget(el)
	# a few pictures at a time: every redraw asks for the next ones once the last have come in
	for i in range(want.size() + 4):
		ui._screen_part()._prefetch_fx(g)
		check(PaintedFx._loading.size() <= 3, "never more than three on their way")
		var t0 = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 3000 and PaintedFx._loading.keys().any(func(path): return ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
			OS.delay_msec(5)
	var missing = want.filter(func(el): return not PaintedFx._loading.has(PaintedFx.element_path(el)) and not PaintedFx._tex.has(el))
	check(missing.is_empty(), "the hand's entrances and keyword pieces start loading: missing %s" % [missing])
	for el in want:
		PaintedFx.texture(el)   # pick up every load before the test ends
	ui._screen_part()._prefetch_fx(null)
	PaintedFx.cache_mb = mb
	PaintedFx.quality = before
	completed = true
