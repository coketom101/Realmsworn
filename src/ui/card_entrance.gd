extends RefCounted
# Card play that feels grand every time (Thomas, 2026-12-22): how a played card arrives, on top of its weight
# (card_weight.gd: the drop, the shake, the dust).
#   - A ring of its region's element opens on the table where it will land, the element bursts out from under the card
#     as it hits, and a mark of it glows on the table for a moment. Sixteen element families (FAMILY), so a Frostmere
#     card freezes its place, a Cinderholt card scorches it and a Neon Verge card shorts it out.
#   - The heavier the card, the more of it: a pillar of the element from 5 mana, a wave that lifts every unit on the
#     table, and for your dearest cards and champions a showcase: the card stands big in the middle of the table in
#     its element's light, then slams down into its place.
#   - A spell throws its own element: a missile to each target and a burst of the element there; three or more
#     targets in one row also get a sweep of it across the row.
# steps() is pure (tests/suites/card_entrance.gd); the rest draws, only inside the scene tree, only at full effects.
# Everything is existing painted elements (assets/vfx/elements) through PaintedFx, which keeps the budget, the light
# quality for phones and the "less flashing" setting. What lies on the table hangs in the unit's own slot behind the
# card, so a card is never covered by its own entrance.
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Weight = preload("res://src/ui/card_weight.gd")
const Reactions = preload("res://src/ui/drama/unit_reactions.gd")

# What each element family is made of (the family is the region's spell sheet, vfx.json "regions"): ring = opens flat
# on the table, mark = glows there afterwards, rise = stands up behind a heavy card, shot = its missile, bit = the
# pieces that fly, up = the pieces float up (embers, bubbles) instead of falling.
const FAMILY = {
	"spell_fire_sheet": {"ring": "holy_nova", "mark": "phase_cracks", "rise": "fire_pillar", "shot": "comet_streak", "bit": "spark", "up": true},
	"spell_frost_sheet": {"ring": "sig_frost", "mark": "frost_burst", "rise": "ice_spikes", "shot": "shatter_ice", "bit": "shard", "up": false},
	"spell_blood_sheet": {"ring": "kw_smoke_ring", "mark": "sig_crimson_mist", "rise": "aura_rising", "shot": "sig_crimson_mist", "bit": "soft", "up": false},
	"spell_earth_sheet": {"ring": "crack_burst", "mark": "crack_burst", "rise": "rock_burst", "shot": "shatter_stone", "bit": "shard", "up": false},
	"spell_time_sheet": {"ring": "kw_runes", "mark": "rune_circle", "rise": "sig_steam_gears", "shot": "thrust_streak", "bit": "spark", "up": true},
	"spell_poison_sheet": {"ring": "kw_smoke_ring", "mark": "poison_cloud", "rise": "sig_bog_wisps", "shot": "poison_cloud", "bit": "soft", "up": true},
	"spell_water_sheet": {"ring": "kw_droplets", "mark": "sig_sea_spray", "rise": "water_crown", "shot": "sig_sea_spray", "bit": "soft", "up": false},
	"spell_star_sheet": {"ring": "portal_ring", "mark": "cosmic_burst", "rise": "arcane_starburst", "shot": "arcane_starburst", "bit": "kw_sparkles", "up": true},
	"spell_nature_sheet": {"ring": "sig_thorns", "mark": "sig_thorns", "rise": "heal_bloom", "shot": "kw_leaves", "bit": "kw_leaves", "up": true},
	"spell_holy_sheet": {"ring": "holy_nova", "mark": "rune_circle", "rise": "light_pillar", "shot": "lens_flare", "bit": "kw_light_motes", "up": true},
	"spell_wind_sheet": {"ring": "snow_swirl", "mark": "sig_petals", "rise": "sig_petals", "shot": "wind_gust", "bit": "kw_feathers", "up": true},
	"spell_sand_sheet": {"ring": "kw_runes", "mark": "sig_sand_glyphs", "rise": "victory_rays", "shot": "sig_sand_glyphs", "bit": "spark", "up": false},
	"spell_bone_sheet": {"ring": "kw_smoke_ring", "mark": "kw_shadow_wisps", "rise": "sig_bog_wisps", "shot": "sig_bog_wisps", "bit": "smoke", "up": true},
	"spell_arcane_sheet": {"ring": "portal_ring", "mark": "arcane_vortex", "rise": "light_pillar", "shot": "arcane_starburst", "bit": "kw_sparkles", "up": true},
	"spell_void_sheet": {"ring": "dark_corona", "mark": "shadow_nova", "rise": "sig_hellfire", "shot": "dark_lightning", "bit": "soft", "up": true},
	"spell_tech_sheet": {"ring": "kw_arcs", "mark": "sig_neon", "rise": "lightning_bolt", "shot": "sig_neon", "bit": "spark", "up": false},
}
const NEUTRAL = {"element": "rune_circle", "colour": "#ffd27a", "spell": "spell_arcane_sheet"}   # a card of no region

# How much of it there is, by weight tier (light, medium, heavy, colossal), in card widths.
const RING = [1.8, 2.1, 2.6, 3.1]
const BURST = [1.7, 2.1, 2.6, 3.1]
const BITS = [7, 12, 18, 26]
const HOP = [1.0, 5.0, 13.0, 24.0]   # px the other units are lifted as the wave passes under them
const WAVE_SPEED = 1500.0           # px a second it runs across the table
const MARK_TIME = 1.3               # seconds the element glows on the table afterwards

# The showcase: your cards of 7+ mana, your treasures and your champions.
const SHOW_IN = 0.2
const SHOW_HOLD = [0.0, 0.0, 0.34, 0.46]
const SHOW_SIZE = Vector2(196, 276)

static var speed = 1.0
static var flashes = true
static var shake = true

static func _tw(node) -> Tween:
	var t = node.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	return t

# The element of a region: {"col": Color, "sig", "sheet", "ring", "mark", "rise", "shot", "bit", "up"}.
static func theme(region) -> Dictionary:
	var r = Painted.region_signature(region)
	if r.is_empty():
		r = NEUTRAL
	var out = FAMILY.get(str(r.get("spell", "")), FAMILY["spell_arcane_sheet"]).duplicate()
	out["sig"] = str(r.get("element", "rune_circle"))
	out["sheet"] = str(r.get("spell", "spell_arcane_sheet"))
	out["col"] = Color(str(r.get("colour", "#ffffff")))
	return out

# Every painting a card of this region may use (battle_screen loads them ahead).
static func elements(region) -> Array:
	var th = theme(region)
	return [th["ring"], th["sheet"], th["mark"], th["rise"], th["shot"]].filter(func(e): return Painted.painted(e))

# ---------- the plan (pure) ----------

static func show_time(weight) -> float:
	return SHOW_IN + SHOW_HOLD[clampi(int(weight), 0, 3)]

# Does this summon step get the showcase? A card you played yourself, colossal or a champion.
static func shown_big(st) -> bool:
	return st.get("anim", "") == "summon" and int(st.get("side", 1)) == 0 and st.get("fly", false) \
		and (int(st.get("weight", 0)) >= 3 or bool(st.get("champ", false)) or bool(st.get("legend", false)))

# What does not wait for the card to land: the landing itself and the small change of paying for it.
const AT_ONCE = ["summon", "showcase", "reveal", "mana", "combo", "chain", "round", "token", "draw", "gem", "ult_ready"]

# Adds a "showcase" step before the landing of a dear card of yours, and makes whatever a played unit does wait until
# it has hit the table (it used to go off while the card was still in the air).
static func steps(events, out, full) -> Array:
	if not full:
		return out
	for e in events:
		if e.get("t") != "play" or not str(e.get("type", "unit")) in ["unit", ""]:
			continue
		var side = int(e.get("p", 0))
		var land = null
		for st in out:
			if st["anim"] == "summon" and st.get("fly", false) and int(st["side"]) == side:
				if str(st.get("card", "")) == str(e.get("card", "~")):
					land = st
					break
				if land == null:
					land = st   # it levelled up as it landed: the first unit to arrive is the card you played
		if land == null:
			continue
		var first = float(land["at"])
		if e.has("legend"):
			land["legend"] = true   # drama/signature.gd shows it its own way
		var died = out.any(func(o): return o["anim"] == "death")
		if shown_big(land):
			land["slam"] = true
		var wait = Weight.impact_time(int(land.get("weight", 0)), land.get("slam", false)) + 0.12
		for o in out:
			if o["anim"] == "kw" and o.get("uid", -1) == land["uid"]:
				o["at"] = min(float(o["at"]), first + wait)   # (keyword_moments.gd already waits for the landing)
				continue
			if float(o["at"]) >= first - 0.001 and not AT_ONCE.has(o["anim"]) and (o["anim"] != "settle" or died):
				o["at"] = float(o["at"]) + wait
		if shown_big(land):
			var lead = show_time(land["weight"])
			for o in out:
				if float(o["at"]) >= first - 0.001:
					o["at"] = float(o["at"]) + lead
			return [{"anim": "showcase", "at": first, "card": str(e["card"]), "side": 0, "weight": int(land["weight"]), "champ": bool(land.get("champ", false)), "uid": land["uid"]}] + out
	return out

# Rows of three or more units a spell's bolts reach at about the same time: [{"at", "uids"}], for the sweep.
static func sweeps(steps_list) -> Array:
	var by = {}
	for s in steps_list:
		if s.get("anim", "") != "zap" or typeof(s.get("uid", null)) != TYPE_INT or str(s.get("kind", "hurt")) != "hurt":
			continue
		var key = "%s" % s.get("src", -1)
		if not by.has(key):
			by[key] = {"at": INF, "uids": [], "src": s.get("src", -1), "side": int(s.get("side", 0))}
		by[key]["at"] = min(by[key]["at"], float(s["at"]) + float(s.get("flight", 0.25)))
		if not by[key]["uids"].has(s["uid"]):
			by[key]["uids"].append(s["uid"])
	return by.values().filter(func(b): return b["uids"].size() >= 3)

# ---------- drawing ----------

static func _on(layer) -> bool:
	return layer != null and is_instance_valid(layer) and layer.is_inside_tree() and Painted.quality != "off"

static func _tint(c: Color, k = 1.0) -> Array:
	return [lerp(1.0, c.r, k), lerp(1.0, c.g, k), lerp(1.0, c.b, k)]

static func _seed(r: Rect2) -> int:
	return int(r.position.x * 7.0 + r.position.y)

# (slam: straight down from the showcase in the middle of the table.)
# A card landing on `w`'s place: it starts at `at` and hits the table `impact` seconds later.
static func land(layer, w, region, weight, at, impact, side, others = [], champ = false):
	if not _on(layer) or not is_instance_valid(w) or not w.is_inside_tree():
		return
	var th = theme(region)
	var t = clampi(int(weight), 0, 3)
	var r = Rect2(w.get_global_rect().position, w.size * w.get_global_transform().get_scale())
	var home = w.get_parent()   # the unit's own slot: behind the card, over the table
	var seat = r.get_center()
	if home is Control:
		r = Rect2(home.global_position, w.size)
		seat = r.get_center()
	else:
		home = layer
	var wide = r.size.x
	var col = th["col"]
	var hit = at + impact
	var under = {"behind": home != layer, "z": 0 if home != layer else 5}
	# the ring opens while the card is still in the air, and is blown wide by the impact
	Painted.put(home, seat, {"el": th["ring"], "tint": _tint(col, 0.8), "size": wide * RING[t], "s0": 0.25, "s1": 1.0, "spin": 70.0, "flat": 0.62,
		"life": impact + 0.25, "in": 0.35, "erode": [0.0, 1.0], "glow": 1.15, "radial": 1}.merged(under), at)
	# the element bursts out from under it
	Painted.put(home, seat, {"el": th["sheet"], "tint": _tint(col, 0.3), "size": wide * BURST[t], "s0": 0.7, "s1": 1.15, "life": 0.62 + 0.08 * t,
		"in": 0.05, "glow": 1.3, "radial": 1}.merged(under), hit - 0.04)
	# and leaves its mark on the table
	Painted.put(home, seat, {"el": th["mark"], "tint": _tint(col, 0.6), "size": wide * (1.2 + 0.22 * t), "s0": 0.9, "s1": 1.06, "flat": 0.62, "spin": 8.0,
		"life": MARK_TIME, "in": 0.08, "erode": [0.0, 1.0], "glow": 0.95, "radial": 1}.merged(under), hit)
	Painted.put(layer, seat, {"el": th["bit"], "tint": _tint(col, 0.75), "particles": BITS[t], "size": (12.0 if th["bit"] in ["spark", "soft", "shard", "smoke"] else 30.0) + 3.0 * t,
		"speed": [90.0 + 40.0 * t, 230.0 + 90.0 * t], "gravity": [0.0, -90.0 if th["up"] else 420.0], "angle": 70.0 if th["up"] else 100.0, "life": 0.7 + 0.1 * t}, hit)
	if t >= 2:
		Painted.put(home, seat - Vector2(0, r.size.y * 0.35), {"el": th["rise"], "tint": _tint(col, 0.55), "size": wide * (1.25 if t == 2 else 1.6), "s0": 0.6, "s1": 1.08,
			"life": 0.75, "in": 0.12, "erode": [0.0, 1.0], "glow": 1.3, "drift": [0, -18], "radial": 1}.merged(under), hit)
	if champ or t >= 3:
		Painted.shock(layer, seat, hit, wide * 3.4, 0.03, 0.55)
	wave(others, seat, hit, HOP[t])
	if t >= 2:   # the nearest ones rock away from it
		for n in others:
			if is_instance_valid(n) and n.is_inside_tree():
				var way = n.get_global_rect().get_center() - seat
				if way.length() > 8.0 and way.length() < 340.0 + 120.0 * t:
					Reactions.rock(n, 1.0 if way.x > 0 else -1.0, (0.55 if t == 2 else 1.0) * (1.0 - way.length() / 900.0), hit + way.length() / WAVE_SPEED)

# The blow runs through the table: every other unit is lifted a little as it passes, the near ones first and highest.
static func wave(others, from: Vector2, at, height):
	if not shake or height <= 0.0:
		return
	for n in others:
		if not is_instance_valid(n) or not n.is_inside_tree() or not (n.get_parent() is Control):
			continue
		var d = n.get_global_rect().get_center().distance_to(from)
		if d < 8.0:
			continue
		var up = height * clamp(1.0 - d / 1100.0, 0.25, 1.0)
		var t = _tw(n)
		t.tween_interval(at + d / WAVE_SPEED)
		# moved by an offset of its own on top of whatever else moves it (sliding to a new place, a lunge)
		var last = [0.0]
		t.tween_method(func(k):
			if is_instance_valid(n):
				var y = -up * sin(PI * k)
				n.position.y += y - last[0]
				last[0] = y, 0.0, 1.0, 0.24 + 0.005 * height)
		t.tween_callback(func():
			if is_instance_valid(n):
				n.position.y -= last[0]
				last[0] = 0.0)

# The showcase: `card` (a big copy) flies from `start` (its place in your hand) to the middle of the table, stands in
# its element's light, and gives way to the unit, which drops from there. Returns the rect it drops from.
static func showcase(layer, card, region, s, center: Vector2, start = Rect2(), emblem = "") -> Rect2:
	var spot = center - Vector2(0, 26)
	var rest = Rect2(spot - card.size / 2, card.size)
	if not _on(layer):
		card.queue_free()
		return rest
	var at = float(s["at"])
	var t = clampi(int(s.get("weight", 2)), 0, 3)
	var th = theme(region)
	var col = th["col"]
	var stay = show_time(t)
	if flashes:
		Weight._dim(load("res://src/ui/battle_fx.gd"), layer, at, stay + 0.3, 0.3)
	# the light behind it: turning rays, the element, and a champion's own emblem over its head
	Painted.put(layer, spot, {"el": "victory_rays", "tint": _tint(col.lightened(0.15), 0.8), "size": 620.0, "s0": 0.5, "s1": 1.1, "spin": 24.0,
		"life": stay + 0.4, "in": 0.2, "erode": [0.0, 1.0], "glow": 0.75, "radial": 1}, at + 0.06)
	Painted.put(layer, spot, {"el": th["ring"], "tint": _tint(col, 0.7), "size": 470.0, "s0": 0.45, "s1": 1.05, "spin": -60.0,
		"life": stay + 0.3, "in": 0.15, "erode": [0.0, 1.0], "glow": 1.2, "radial": 1}, at + 0.04)
	Painted.put(layer, spot, {"el": th["sheet"], "tint": _tint(col, 0.3), "size": 520.0, "s0": 0.8, "s1": 1.15,
		"life": 0.7, "in": 0.05, "glow": 1.25, "radial": 1}, at + SHOW_IN * 0.7)
	if emblem != "" and Painted.painted(emblem):
		Painted.put(layer, spot - Vector2(0, card.size.y * 0.5 + 46), {"el": emblem, "size": 170.0, "s0": 0.6, "s1": 1.05,
			"life": stay + 0.25, "in": 0.2, "erode": [0.0, 1.0], "glow": 1.1, "radial": 1}, at + 0.1)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = 9
	layer.add_child(card)
	card.pivot_offset = card.size / 2
	card.modulate.a = 0.0
	var goal = spot - layer.global_position - card.size / 2
	var from = goal + Vector2(0, 150)
	var k0 = 0.6
	if start.size.x > 0:
		from = start.get_center() - layer.global_position - card.size / 2
		k0 = clamp(start.size.x / card.size.x, 0.3, 1.2)
	card.position = from
	card.scale = Vector2.ONE * k0
	var tw = _tw(card)
	tw.tween_interval(at)
	tw.set_parallel(true)
	tw.chain().tween_property(card, "modulate:a", 1.0, 0.06)
	tw.tween_property(card, "position", goal, SHOW_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "scale", Vector2.ONE, SHOW_IN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(card, "scale", Vector2.ONE * 1.07, stay - SHOW_IN).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(card, "modulate:a", 0.0, 0.09)
	tw.chain().tween_callback(card.queue_free)
	return rest

# A spell's element behind its card as it is cast, stronger for a dearer one.
static func cast(layer, region, center: Vector2, at, weight, hold):
	if not _on(layer):
		return
	var th = theme(region)
	var t = clampi(int(weight), 0, 3)
	var col = th["col"]
	var size = 330.0 + 55.0 * t
	Painted.put(layer, center, {"el": th["ring"], "tint": _tint(col, 0.75), "size": size, "s0": 0.35, "s1": 1.05, "spin": 90.0,
		"life": hold + 0.6, "in": 0.2, "erode": [0.0, 1.0], "glow": 1.15, "radial": 1}, at)
	Painted.put(layer, center, {"el": th["sheet"], "tint": _tint(col, 0.3), "size": size * 1.05, "s0": 0.8, "s1": 1.15,
		"life": 0.8, "in": 0.05, "glow": 1.2, "radial": 1}, at + 0.12)
	Painted.put(layer, center, {"el": th["bit"], "tint": _tint(col, 0.75), "particles": BITS[t] + 4, "size": 14.0 if th["bit"] in ["spark", "soft", "shard", "smoke"] else 34.0,
		"speed": [110.0, 300.0 + 60.0 * t], "gravity": [0.0, -60.0 if th["up"] else 260.0], "angle": 180.0, "life": 0.8}, at + 0.22 + hold)

# Its missile: the element flying from the card (or the unit) to a target, point first.
static func missile(layer, region, from: Vector2, to: Vector2, at, flight, size = 96.0):
	if not _on(layer) or from.distance_to(to) < 8.0:
		return
	var th = theme(region)
	var shot = str(th["shot"])
	var way = to - from
	var pointed = shot in ["comet_streak", "thrust_streak", "wind_gust", "lens_flare"]   # painted flying to the right
	Painted.put(layer, from, {"el": shot, "tint": _tint(th["col"], 0.35), "size": size * (1.5 if pointed else 1.0), "s0": 0.7, "s1": 1.0, "rot": rad_to_deg(way.angle()) if pointed else 0.0,
		"spin": 0.0 if pointed else 220.0, "drift": [way.x, way.y], "ease_in": true, "life": flight + 0.05, "in": 0.15, "glow": 1.35, "hold": true}, at)

# And where it lands.
static func strike(layer, region, to: Vector2, at, big = false):
	if not _on(layer):
		return
	var th = theme(region)
	Painted.put(layer, to, {"el": th["sheet"], "tint": _tint(th["col"], 0.3), "size": 230.0 if big else 170.0, "s0": 0.7, "s1": 1.1,
		"life": 0.6, "in": 0.05, "glow": 1.25, "radial": 1}, at)
	Painted.put(layer, to, {"el": th["bit"], "tint": _tint(th["col"], 0.75), "particles": 8, "size": 11.0 if th["bit"] in ["spark", "soft", "shard", "smoke"] else 26.0,
		"speed": [90.0, 240.0], "gravity": [0.0, -60.0 if th["up"] else 380.0], "angle": 150.0, "life": 0.55}, at)

# Many targets at once: the element rolls across their whole row.
static func sweep(layer, region, box: Rect2, at):
	if not _on(layer) or box.size.x < 60.0:
		return
	var th = theme(region)
	var col = th["col"]
	var mid = box.get_center()
	Painted.put(layer, mid, {"el": th["mark"], "tint": _tint(col, 0.6), "size": box.size.x * 1.15, "s0": 0.5, "s1": 1.08, "flat": 0.36,
		"life": 0.9, "in": 0.12, "erode": [0.0, 1.0], "glow": 1.15, "radial": 1}, at)
	var n = clampi(int(box.size.x / 150.0), 3, 6)
	for i in range(n):
		var x = box.position.x + box.size.x * (i + 0.5) / n
		Painted.put(layer, Vector2(x, box.end.y - box.size.y * 0.25), {"el": th["rise"], "tint": _tint(col, 0.55), "size": 120.0, "s0": 0.5, "s1": 1.05,
			"life": 0.5, "in": 0.15, "erode": [0.0, 1.0], "glow": 1.2, "drift": [0, -24], "radial": 1}, at + i * 0.05)
