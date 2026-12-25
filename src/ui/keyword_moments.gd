extends RefCounted
# Keyword moments: the instant a keyword does its job in a fight gets its own animation and sound, the way card
# battlers make every interaction readable. Barrier bursts when it soaks a blow, Tough clangs, Overwhelm punches
# through to the Nexus, Lifesteal drains back home, Quick Attack blurs in first, Double Attack slashes twice, Fury
# roars on a kill, Regeneration washes green, Deathless refuses to fall, Ephemeral burns away, a Last Breath soul
# rises, Frostbite cracks with ice, Stun spins stars, and every keyword with an ability of its own (Thorns,
# Sunder, Bloom, Grudge, pack keywords...) pops its icon over the unit whenever that ability goes off.
#   extra(before, after, events, full, out, timing)  pure data: adds {"anim": "kw", "what", "at", ...} steps (tested)
#   play_step(layer, step, widgets, old_rects, orbs, more)  draws one step (only inside the scene tree)
# Everything is drawn in code; sounds are made in code too (Sound.KW_NAMES), so none of this adds to the download.
const Juice = preload("res://src/ui/battle_juice.gd")
const KeywordFx = preload("res://src/ui/keyword_fx.gd")
const Sigils = preload("res://src/ui/keyword_sigils.gd")
const Small = preload("res://src/ui/small_moments.gd")
const Weight = preload("res://src/ui/card_weight.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const MAX_FIRES = 8          # keyword ability pops per move (a big board can fire many at once)
const FIRE_GAP = 0.12        # between one pop and the next
const MAX_FLARES = 6         # card abilities going off per move (each flares its effect's look on the card)
const MAX_ARRIVALS = 3       # units played or summoned in one move whose keywords flare as they land
const MAX_LOST = 4           # keywords taken away in one move
# Keywords used up by doing their job: their own moment (the dome breaking...) already shows them going.
const SPENT = ["barrier", "spellshield", "deathless", "everywhere"]
# What each moment sounds like when it names no keyword (generated clips in sound.gd); a moment with a keyword plays
# that keyword's own sound ("kw:<id>", sound_map.gd), which for these engine keywords is the same clip.
const SOUNDS = {"barrier": "kw_glass", "spellshield": "kw_rune", "tough": "kw_clang", "overwhelm": "kw_boom",
	"lifesteal": "kw_drain", "quick": "kw_whoosh", "double": "kw_whoosh", "impact": "kw_boom", "fury": "kw_roar",
	"formidable": "kw_clang", "regen": "kw_heal", "deathless": "kw_soul", "soul": "kw_soul", "ephemeral": "kw_soul",
	"frost": "kw_frost", "stun": "kw_stun", "fire": "kw_pop", "ability": "kw_pop"}
# Moments that name themselves over the unit (the rest show the keyword's icon).
const WORDS = {"barrier": "BLOCKED", "spellshield": "SPELL BLOCKED", "deathless": "DEATHLESS", "double": "DOUBLE STRIKE",
	"overwhelm": "OVERWHELM", "fury": "FURY"}
# The colour of a keyword's moment, from its board look (keyword_fx.gd), so a pack keyword gets one too.
const LOOK_COLOURS = {
	"spectral": Color(0.7, 0.8, 1.0), "halo": Color(1.0, 0.92, 0.6), "bubble": Color(1.0, 0.95, 0.75),
	"mist": Color(0.75, 0.85, 1.0), "regrowth": Color(0.5, 1.0, 0.55), "bloodglow": Color(1.0, 0.3, 0.35),
	"dread": Color(0.75, 0.45, 1.0), "streaks": Color(0.55, 0.9, 1.0), "twin_streaks": Color(0.55, 0.9, 1.0),
	"cracks": Color(1.0, 0.55, 0.25), "exposed": Color(1.0, 0.4, 0.4), "ghost": Color(0.75, 0.7, 1.0),
	"sparks": Color(1.0, 0.75, 0.3), "embers": Color(1.0, 0.5, 0.2), "wind": Color(0.75, 1.0, 0.9),
	"shadow": Color(0.6, 0.45, 0.85), "petals": Color(1.0, 0.65, 0.85), "decay": Color(0.6, 0.75, 0.35),
	"heat": Color(1.0, 0.45, 0.2), "tide": Color(0.35, 0.7, 1.0), "veins": Color(0.8, 0.3, 0.6),
	"runes": Color(0.6, 0.7, 1.0), "impact": Color(1.0, 0.7, 0.3), "gilded": Color(1.0, 0.85, 0.4),
	"gilded_thin": Color(1.0, 0.85, 0.4), "stone": Color(0.8, 0.78, 0.7), "bulwark": Color(0.85, 0.85, 1.0),
	"thorns": Color(0.55, 0.9, 0.4), "bone": Color(0.95, 0.92, 0.8), "ward": Color(0.75, 0.6, 1.0),
	"chains": Color(0.7, 0.72, 0.8), "reticle": Color(1.0, 0.45, 0.35), "daze": Color(1.0, 0.92, 0.45),
}
const DEFAULT_COLOUR = Color(1.0, 0.84, 0.4)

static var speed = 1.0     # BattleFx.speed (animation speed setting)
static var flashes = true  # BattleFx.flashes (off: no bright bursts, the words and icons still show)

# Does a keyword list hold this base keyword (plain id or "<pack>:id")?
static func has_kw(kws, id) -> bool:
	for k in kws:
		var s = str(k)
		if s == id or s.ends_with(":" + id):
			return true
	return false

static func colour_of(kw) -> Color:
	var looks = KeywordFx.styles_for([kw])
	if looks.is_empty():
		return DEFAULT_COLOUR
	return LOOK_COLOURS.get(looks[0], DEFAULT_COLOUR)

static func _unit(before, after, uid) -> Dictionary:
	return before["units"].get(uid, after["units"].get(uid, {}))

# timing: {"gap": seconds between strikes, "at": when each strike leaves (BattleFx.plan knows; else start + n x gap), "lunge": seconds to reach the target, "after_cast", "struck",
# "start": when the first strike leaves (after a spell's card when strikes come with one)}
static func extra(before, after, events, full, out, timing):
	var gap = float(timing.get("gap", 0.28))
	var leaves = timing.get("at", [])
	var start = float(timing.get("start", 0.0))
	var lunge = float(timing.get("lunge", 0.13)) if full else 0.0
	var after_cast = float(timing.get("after_cast", 0.0))
	var struck = float(timing.get("struck", 0.0))
	var mine = []
	var hit_at = {}        # uid -> when it is first struck (deaths happen then)
	var shown = {}         # "<what>:<uid>" already shown this move
	var strikes_by = {}    # uid -> strikes it has made so far
	var n = 0
	var prev = {}
	for e in events:
		if e.get("t") != "strike":
			continue
		var counter = prev.has("dst") and e.has("dst") and prev["dst"] == e["src"] and prev["src"] == e["dst"]
		if counter:
			n -= 1
		var at = float(leaves[n]) if n < leaves.size() else start + n * gap
		var land = at + lunge
		prev = {} if counter else e
		n += 1
		var src = e["src"]
		var s_unit = _unit(before, after, src)
		var skw = s_unit.get("kw", [])
		var side = int(s_unit.get("side", 0))
		strikes_by[src] = int(strikes_by.get(src, 0)) + 1
		if e.has("dst") and not hit_at.has(e["dst"]):
			hit_at[e["dst"]] = land
		if not counter and has_kw(skw, "quick_attack") and not shown.has("quick:%s" % src):
			shown["quick:%s" % src] = true
			mine.append({"anim": "kw", "what": "quick", "at": at, "uid": src, "kw": "quick_attack"})
		if strikes_by[src] == 2 and has_kw(skw, "double_attack"):
			var st = {"anim": "kw", "what": "double", "at": land, "uid": src, "kw": "double_attack"}
			if e.has("dst"):
				st["target"] = e["dst"]
			else:
				st["nexus"] = e["nexus"]
			mine.append(st)
		if has_kw(skw, "formidable") and not shown.has("formidable:%s" % src):
			shown["formidable:%s" % src] = true
			mine.append({"anim": "kw", "what": "formidable", "at": at, "uid": src, "kw": "formidable"})
		var amount = int(e.get("amount", 0))
		if e.has("dst"):
			var dst = e["dst"]
			var dkw = _unit(before, after, dst).get("kw", [])
			if amount == 0 and has_kw(dkw, "barrier") and not shown.has("barrier:%s" % dst):
				shown["barrier:%s" % dst] = true
				mine.append({"anim": "kw", "what": "barrier", "at": land, "uid": dst, "kw": "barrier"})
			elif amount > 0 and has_kw(dkw, "tough"):
				mine.append({"anim": "kw", "what": "tough", "at": land, "uid": dst, "kw": "tough"})
			if amount > 0 and has_kw(skw, "lifesteal"):
				mine.append({"anim": "kw", "what": "lifesteal", "at": land, "from_uid": dst, "side": side, "kw": "lifesteal"})
			if not counter and has_kw(skw, "overwhelm") and int(after["nexus"][1 - side]) < int(before["nexus"][1 - side]) and not shown.has("overwhelm:%s" % src):
				shown["overwhelm:%s" % src] = true
				mine.append({"anim": "kw", "what": "overwhelm", "at": land + 0.08, "from_uid": dst, "nexus": 1 - side, "kw": "overwhelm"})
			if has_kw(skw, "fury") and not after["units"].has(dst) and before["units"].has(dst):
				mine.append({"anim": "kw", "what": "fury", "at": land + 0.15, "uid": src, "kw": "fury"})
		elif e.has("nexus"):
			if amount > 0 and has_kw(skw, "lifesteal"):
				mine.append({"anim": "kw", "what": "lifesteal", "at": land, "from_nexus": e["nexus"], "side": side, "kw": "lifesteal"})
		if not counter and (has_kw(skw, "impact")) and int(after["nexus"][1 - side]) < int(before["nexus"][1 - side]):
			mine.append({"anim": "kw", "what": "impact", "at": land + 0.1, "nexus": 1 - side, "kw": "impact"})
	# shields and refusals that happened outside a strike (a spell's damage, a kill effect)
	for uid in after["units"]:
		if not before["units"].has(uid):
			continue
		var was = before["units"][uid]
		var now = after["units"][uid]
		var bkw = was.get("kw", [])
		var akw = now.get("kw", [])
		if has_kw(bkw, "spellshield") and not has_kw(akw, "spellshield"):
			mine.append({"anim": "kw", "what": "spellshield", "at": after_cast, "uid": uid, "kw": "spellshield"})
		if has_kw(bkw, "barrier") and not has_kw(akw, "barrier") and not shown.has("barrier:%s" % uid) and int(after.get("round", 0)) == int(before.get("round", 0)):
			shown["barrier:%s" % uid] = true
			mine.append({"anim": "kw", "what": "barrier", "at": hit_at.get(uid, after_cast), "uid": uid, "kw": "barrier"})
		if has_kw(bkw, "deathless") and not has_kw(akw, "deathless") and int(now.get("health", 0)) <= 1:
			mine.append({"anim": "kw", "what": "deathless", "at": max(hit_at.get(uid, after_cast), struck if n > 0 else after_cast) + 0.05, "uid": uid, "kw": "deathless"})
		if int(after.get("round", 0)) > int(before.get("round", 0)) and has_kw(akw, "regeneration") and int(now.get("health", 0)) > int(was.get("health", 0)):
			mine.append({"anim": "kw", "what": "regen", "at": 0.35, "uid": uid, "kw": "regeneration"})
		var bs = was.get("status", [])
		var as_ = now.get("status", [])
		if as_.has("frostbite") and not bs.has("frostbite"):
			mine.append({"anim": "kw", "what": "frost", "at": after_cast + 0.05, "uid": uid})
		if as_.has("stun") and not bs.has("stun"):
			mine.append({"anim": "kw", "what": "stun", "at": after_cast + 0.05, "uid": uid})
	# the departed: Ephemeral burns away, a Last Breath releases its soul
	for uid in before["units"]:
		if after["units"].has(uid):
			continue
		var was = before["units"][uid]
		var kws = was.get("kw", [])
		var at = hit_at.get(uid, struck if n > 0 else after_cast) + 0.12
		if has_kw(kws, "ephemeral"):
			mine.append({"anim": "kw", "what": "ephemeral", "at": at, "dead": uid, "side": int(was.get("side", 0)), "kw": "ephemeral"})
		elif has_kw(kws, "last_breath"):
			mine.append({"anim": "kw", "what": "soul", "at": at, "dead": uid, "side": int(was.get("side", 0)), "kw": "last_breath"})
	# keywords with abilities of their own going off (the engine's "keyword" fx), one pop each, in order
	var fires = 0
	var fire_gap = Small.spread(mini(events.filter(func(e): return e.get("t") == "keyword").size(), MAX_FIRES), FIRE_GAP)
	var flare_gap = Small.spread(mini(events.filter(func(e): return e.get("t") == "ability").size(), MAX_FLARES), FIRE_GAP)
	var fire_at = struck if n > 0 else after_cast
	var seen_fire = {}
	for e in events:
		if e.get("t") != "keyword" or fires >= MAX_FIRES:
			continue
		var key = "%s:%s" % [e.get("uid", -1), e.get("kw", "")]
		if seen_fire.has(key):
			continue
		seen_fire[key] = true
		var uid = e.get("uid", -1)
		var st = {"anim": "kw", "what": "fire", "at": fire_at + 0.1 + fires * fire_gap, "kw": str(e.get("kw", ""))}
		if after["units"].has(uid):
			st["uid"] = uid
		elif before["units"].has(uid):
			st["dead"] = uid
		else:
			continue
		mine.append(st)
		fires += 1
	# a card's own abilities going off (When summoned, When I attack, Round End...): the look of what it does,
	# flared on the card (damage sparks, a draw's cards, a summon's bloom...; keyword_sigils.gd effect_recipe)
	var landed = {}
	for st in out:
		if st["anim"] == "summon":
			landed[st["uid"]] = Weight.impact_time(st.get("weight", 0)) + 0.05
	var flares = 0
	var seen_ab = {}
	for e in events:
		if e.get("t") != "ability" or flares >= MAX_FLARES:
			continue
		var uid = e.get("uid", -1)
		var key = "%s:%s" % [uid, e.get("op", "")]
		if seen_ab.has(key):
			continue
		seen_ab[key] = true
		# a unit that has just landed shows its keywords first, then what its When summoned does
		var after_land = landed[uid] + (0.32 if full else 0.0) if landed.has(uid) else 0.0
		var st = {"anim": "kw", "what": "ability", "at": max(fire_at, after_land) + 0.05 + flares * flare_gap,
			"op": str(e.get("op", "")), "trigger": str(e.get("trigger", ""))}
		if after["units"].has(uid):
			st["uid"] = uid
		elif before["units"].has(uid):
			st["dead"] = uid
		else:
			continue
		mine.append(st)
		flares += 1
	# units arriving: their keywords flare as they land (full effects; a few per move)
	var arrivals = 0
	if full:
		for uid in landed:
			if arrivals >= MAX_ARRIVALS or not after["units"].has(uid):
				continue
			var kws = after["units"][uid].get("kw", []).filter(func(k): return not (str(k) in SPENT))
			if kws.is_empty():
				continue
			mine.append({"anim": "kw", "what": "arrive", "uid": uid, "at": landed[uid] + 0.05 + arrivals * 0.1, "kws": kws.slice(0, 2)})
			arrivals += 1
	# keywords taken away (Silence, Promote spent, Detention served...): the keyword's look runs backwards and leaves.
	# Over a new round only harmful ones (Vulnerable wearing off); this-round keywords simply end.
	var new_round = int(after.get("round", 0)) != int(before.get("round", 0))
	var lost_n = 0
	for uid in after["units"]:
		if lost_n >= MAX_LOST or not before["units"].has(uid):
			continue
		var was = before["units"][uid]
		var now = after["units"][uid]
		if str(was.get("card", "")) != str(now.get("card", "")):
			continue   # a level-up or transform: the card's own flip shows the change
		var k = 0
		for kw in was.get("kw", []):
			if now.get("kw", []).has(kw) or str(kw) in SPENT or k >= 2 or lost_n >= MAX_LOST:
				continue
			if new_round and not Sigils.is_bad(kw):
				continue
			mine.append({"anim": "kw", "what": "lost", "uid": uid, "kw": str(kw), "at": max(after_cast, struck) + 0.1 + k * 0.15})
			k += 1
			lost_n += 1
	if not full:
		# reduced effects: no motion moments (quick blurs, slashes, drains); the rest stay as flashes and words
		mine = mine.filter(func(st): return not (st["what"] in ["quick", "double", "lifesteal", "overwhelm"]))
	out.append_array(mine)

# The sounds a plan's moments make: [[at, name], ...], at most 6, never the same sound twice within 0.1 s.
static func sound_times(steps) -> Array:
	var out = []
	for st in steps:
		if st.get("anim") != "kw":
			continue
		var name = SOUNDS.get(st["what"], "")
		# a moment that names its keyword sounds like that keyword (SoundMap: every keyword has its own sound);
		# Frostbite and Stun are statuses and keep their own clips
		var kw = str(st.get("kw", ""))
		if kw != "" and not (st["what"] in ["frost", "stun"]):
			name = "kw:" + kw
		var at = float(st["at"])
		if name == "" or out.any(func(o): return o[1] == name and abs(o[0] - at) < 0.1):
			continue
		out.append([at, name])
	out.sort_custom(func(x, y): return x[0] < y[0])
	return out.slice(0, 6)

# ---------- play side ----------
static func _tw(node) -> Tween:
	var t = node.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	return t

static func _local(layer, global_pos) -> Vector2:
	return global_pos - layer.get_global_rect().position

static func schedule_sounds(steps, host, sfx):
	if not sfx.is_valid() or not is_instance_valid(host):
		return
	for st in sound_times(steps):
		var t = _tw(host)
		t.tween_interval(st[0])
		var name = st[1]
		t.tween_callback(func(): sfx.call(name))

# One moment. widgets: uid -> board widget; old_rects: uid -> where a unit was drawn before (the dead);
# orbs: the two Nexus orbs; more: {"keyword": Callable(id) -> {name, icon}}.
static func play_step(layer, s, widgets, old_rects, orbs, more):
	var at = float(s["at"])
	var what = str(s["what"])
	var lookup = more.get("keyword", Callable())
	var info = lookup.call(s["kw"]) if lookup.is_valid() and s.has("kw") and str(s["kw"]) != "" else {}
	var col = colour_of(s.get("kw", ""))
	var w = widgets.get(s.get("uid", -1))
	var rect = Rect2()
	if is_instance_valid(w):
		rect = w.get_global_rect()
	elif s.has("dead") and old_rects.has(s["dead"]):
		rect = old_rects[s["dead"]]
	match what:
		"barrier":
			if rect.size != Vector2.ZERO:
				dome(layer, rect, Color(1.0, 0.95, 0.75), at)
				Painted.play(layer, "shield", rect.get_center(), at, {"scale": clamp(rect.size.x / 200.0, 0.5, 1.3)})
				if flashes:
					Juice.shatter(layer, rect, Color(1.0, 0.93, 0.7), at + 0.05, int(s.get("uid", 0)) + 77, 0.7)
				Juice.tag(layer, w, WORDS["barrier"], info.get("icon"), Color(1.0, 0.92, 0.6), at, true)
		"spellshield":
			if rect.size != Vector2.ZERO:
				dome(layer, rect, Color(0.78, 0.6, 1.0), at, true)
				Painted.play(layer, "shield", rect.get_center(), at, {"scale": clamp(rect.size.x / 200.0, 0.5, 1.3), "tint": [0.8, 0.6, 1.0]})
				Juice.tag(layer, w, WORDS["spellshield"], info.get("icon"), Color(0.8, 0.65, 1.0), at, true)
		"tough":
			if rect.size != Vector2.ZERO:
				badge(layer, rect, info.get("icon"), Color(1.0, 0.85, 0.45), at, "-1")
		"formidable":
			if rect.size != Vector2.ZERO:
				badge(layer, rect, info.get("icon"), col, at)
		"quick":
			if rect.size != Vector2.ZERO:
				speed_lines(layer, rect, Color(0.6, 0.92, 1.0), at, int(s.get("uid", 0)))
				badge(layer, rect, info.get("icon"), Color(0.6, 0.92, 1.0), at)
		"double":
			var target = Rect2()
			if s.has("target"):
				var tw = widgets.get(s["target"])
				target = tw.get_global_rect() if is_instance_valid(tw) else old_rects.get(s["target"], Rect2())
			elif s.has("nexus") and int(s["nexus"]) < orbs.size() and is_instance_valid(orbs[s["nexus"]]):
				target = orbs[s["nexus"]].get_global_rect()
			if target.size != Vector2.ZERO:
				slash(layer, target, Color(1.0, 0.85, 0.5), at)
			if is_instance_valid(w):
				Juice.tag(layer, w, WORDS["double"], info.get("icon"), Color(1.0, 0.85, 0.5), at, true)
		"lifesteal":
			var from = Vector2.ZERO
			if s.has("from_uid"):
				var fw = widgets.get(s["from_uid"])
				from = fw.get_global_rect().get_center() if is_instance_valid(fw) else old_rects.get(s["from_uid"], Rect2()).get_center()
			elif s.has("from_nexus") and int(s["from_nexus"]) < orbs.size() and is_instance_valid(orbs[s["from_nexus"]]):
				from = orbs[s["from_nexus"]].get_global_rect().get_center()
			var side = int(s.get("side", 0))
			if from != Vector2.ZERO and side < orbs.size() and is_instance_valid(orbs[side]):
				var to = orbs[side].get_global_rect().get_center()
				motes(layer, from, to, Color(1.0, 0.3, 0.35), at, 9)
				Juice.ring(layer, to, Color(1.0, 0.4, 0.45), at + 0.5, 1.2)
		"overwhelm":
			var fw = widgets.get(s.get("from_uid", -1))
			var from = fw.get_global_rect().get_center() if is_instance_valid(fw) else old_rects.get(s.get("from_uid", -1), Rect2()).get_center()
			var nx = int(s.get("nexus", 0))
			if from != Vector2.ZERO and nx < orbs.size() and is_instance_valid(orbs[nx]):
				var to = orbs[nx].get_global_rect().get_center()
				pierce(layer, from, to, Color(1.0, 0.6, 0.25), at)
				Juice.ring(layer, to, Color(1.0, 0.55, 0.25), at + 0.16, 1.8)
				if is_instance_valid(fw):
					Juice.tag(layer, fw, WORDS["overwhelm"], info.get("icon"), Color(1.0, 0.65, 0.3), at, true)
		"impact":
			var nx = int(s.get("nexus", 0))
			if nx < orbs.size() and is_instance_valid(orbs[nx]):
				var c = orbs[nx].get_global_rect().get_center()
				Juice.ring(layer, c, Color(1.0, 0.75, 0.35), at, 1.6)
				Juice.ring(layer, c, Color(1.0, 0.55, 0.3), at + 0.08, 2.3)
		"fury":
			if rect.size != Vector2.ZERO:
				Juice.ring(layer, rect.get_center(), Color(1.0, 0.35, 0.25), at, 1.8)
				swell(w, at)
				Juice.tag(layer, w, WORDS["fury"], info.get("icon"), Color(1.0, 0.45, 0.3), at, true)
		"regen":
			if is_instance_valid(w):
				Juice.rise(w, Color(0.45, 1.0, 0.55), at, true)
				Juice.ring(layer, rect.get_center(), Color(0.45, 1.0, 0.55), at, 1.3)
		"deathless":
			if rect.size != Vector2.ZERO:
				Juice.ring(layer, rect.get_center(), Color(1.0, 0.9, 0.6), at, 2.0)
				swell(w, at)
				Juice.tag(layer, w, WORDS["deathless"], info.get("icon"), Color(1.0, 0.9, 0.65), at, true)
		"frost":
			if is_instance_valid(w):
				ice(w, at)
		"stun":
			if is_instance_valid(w):
				stars(w, at)
		"ephemeral":
			if rect.size != Vector2.ZERO:
				wisp(layer, rect, Color(0.75, 0.65, 1.0), at, 0.6)
				if flashes:
					Juice.shatter(layer, rect, Color(0.8, 0.6, 1.0), at, int(s.get("dead", 0)) + 13, 0.8)
		"soul":
			if rect.size != Vector2.ZERO:
				wisp(layer, rect, Color(0.7, 0.95, 1.0), at, 1.0)
				badge(layer, rect, info.get("icon"), Color(0.7, 0.95, 1.0), at)
		"fire":
			# the keyword's own animation (keyword_sigils.gd: no two keywords look alike), its icon on top
			if rect.size != Vector2.ZERO:
				Sigils.play(layer, rect, Sigils.recipe(s.get("kw", "")), at, 1.0, false, w)
				badge(layer, rect, info.get("icon"), col, at + 0.08, "" if info.get("icon") != null else str(info.get("name", "")).to_upper())
		"ability":
			if rect.size != Vector2.ZERO:
				Sigils.play(layer, rect, Sigils.effect_recipe(s.get("op", "")), at, 0.9, false, w)
		"arrive":
			if rect.size != Vector2.ZERO:
				# side by side over the card's upper edge, so they read as two keywords and leave the card to be seen
				var kws = s.get("kws", [])
				for i in range(kws.size()):
					var off = Vector2((i - (kws.size() - 1) / 2.0) * rect.size.x * 0.62, -rect.size.y * 0.5)
					Sigils.play(layer, rect, Sigils.recipe(kws[i]), at + i * 0.14, 0.5, false, w, off)
		"lost":
			if rect.size != Vector2.ZERO:
				Sigils.play(layer, rect, Sigils.recipe(s.get("kw", "")), at, 0.9, true, w)
				if is_instance_valid(w):
					var name = str(info.get("name", str(s.get("kw", "")).get_slice(":", 1) if ":" in str(s.get("kw", "")) else s.get("kw", "")))
					Juice.tag(layer, w, "-" + name.to_upper(), info.get("icon"), Color(0.7, 0.72, 0.8), at, false, 1)

# ---------- the drawn pieces ----------
# A glowing dome over the card that swells, then breaks (Barrier; SpellShield draws runes on it).
static func dome(layer, rect, color, at, runes = false):
	var d = Dome.new()
	d.color = color
	d.runes = runes
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.size = rect.size * 1.5
	d.position = _local(layer, rect.get_center()) - d.size / 2
	d.modulate.a = 0.0
	layer.add_child(d)
	var t = _tw(d)
	t.tween_interval(at)
	t.tween_property(d, "modulate:a", 1.0, 0.04)
	t.tween_property(d, "t", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(d.queue_free)

class Dome extends Control:
	var color = Color.WHITE
	var runes = false
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var c = size / 2
		var r = min(size.x, size.y) * (0.34 + 0.12 * t)
		var fade = 1.0 - t
		draw_circle(c, r, Color(color, 0.16 * fade))
		draw_arc(c, r, 0, TAU, 48, Color(color, 0.9 * fade), 3.0 * fade + 1.0, true)
		# cracks running out from the point of the blow (the top of the card)
		if t > 0.15:
			var k = min(1.0, (t - 0.15) * 2.0)
			for i in range(7):
				var a = -PI / 2 + (i - 3) * 0.42
				var p0 = c + Vector2(cos(a), sin(a)) * r * 0.2
				var p1 = c + Vector2(cos(a + 0.15), sin(a + 0.15)) * r * (0.2 + 0.8 * k)
				draw_line(p0, p1, Color(1, 1, 1, 0.8 * fade), 1.5, true)
		if runes:
			for i in range(8):
				var a = TAU * i / 8.0 + t * 1.5
				var p = c + Vector2(cos(a), sin(a)) * r * 0.82
				draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(color.lightened(0.3), 0.9 * fade))

# The keyword's icon swelling out of the card and fading (or its name when it has no icon); `note` beneath it.
static func badge(layer, rect, icon, color, at, note = ""):
	var b = Badge.new()
	b.icon = icon
	b.color = color
	b.note = note
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.size = Vector2(96, 96)
	b.position = _local(layer, rect.get_center()) - b.size / 2
	b.pivot_offset = b.size / 2
	b.scale = Vector2(0.4, 0.4)
	b.modulate.a = 0.0
	layer.add_child(b)
	var t = _tw(b)
	t.tween_interval(at)
	t.set_parallel(true)
	t.chain().tween_property(b, "modulate:a", 1.0, 0.06)
	t.tween_property(b, "scale", Vector2(1.25, 1.25), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(0.28)
	t.chain().tween_property(b, "modulate:a", 0.0, 0.3)
	t.tween_property(b, "scale", Vector2(1.6, 1.6), 0.3)
	t.chain().tween_callback(b.queue_free)

class Badge extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	var icon = null
	var color = Color.WHITE
	var note = ""

	func _draw():
		var c = size / 2
		draw_circle(c, 34, Color(0.03, 0.04, 0.1, 0.85))
		draw_circle(c, 40, Color(color, 0.16))
		draw_arc(c, 34, 0, TAU, 40, Color(color, 0.95), 2.5, true)
		var font = UITheme.ui_font(600, 1)
		if font == null:
			font = get_theme_default_font()
		if icon != null:
			draw_texture_rect(icon, Rect2(c - Vector2(22, 22), Vector2(44, 44)), false)
		elif note != "":
			var fs = 13 if note.length() > 6 else 16
			var tw = font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, c + Vector2(-tw / 2, fs * 0.36), note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color.lightened(0.3), 1.0))
			return
		if note != "" and icon != null:
			var fs2 = 15
			var tw2 = font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
			draw_string(font, c + Vector2(-tw2 / 2, 34 + fs2), note, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(color.lightened(0.3), 1.0))

# Blood-red motes streaming from where the blow landed back into its owner's Nexus (Lifesteal).
static func motes(layer, from, to, color, at, count):
	var m = Motes.new()
	m.a = _local(layer, from)
	m.b = _local(layer, to)
	m.color = color
	m.count = count
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.modulate.a = 0.0
	layer.add_child(m)
	var t = _tw(m)
	t.tween_interval(at)
	t.tween_property(m, "modulate:a", 1.0, 0.04)
	t.tween_property(m, "t", 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(m, "modulate:a", 0.0, 0.1)
	t.tween_callback(m.queue_free)

class Motes extends Control:
	var a = Vector2.ZERO
	var b = Vector2.ZERO
	var color = Color.WHITE
	var count = 8
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var n = (b - a).orthogonal().normalized()
		for i in range(count):
			var lag = i * 0.05
			var k = clamp((t - lag) / max(0.01, 1.0 - lag * 0.5), 0.0, 1.0)
			if k <= 0.0 or k >= 1.0:
				continue
			var wob = sin(k * PI) * (30.0 + 14.0 * ((i % 3) - 1))
			var p = a.lerp(b, k) + n * wob * (1 if i % 2 == 0 else -1)
			draw_circle(p, 6.0, Color(color, 0.3))
			draw_circle(p, 3.0, Color(color.lightened(0.4), 0.95))

# A spear of force from the blocker through to the Nexus (Overwhelm).
static func pierce(layer, from, to, color, at):
	var p = Pierce.new()
	p.a = _local(layer, from)
	p.b = _local(layer, to)
	p.color = color
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 0.0
	layer.add_child(p)
	var t = _tw(p)
	t.tween_interval(at)
	t.tween_property(p, "modulate:a", 1.0, 0.02)
	t.tween_property(p, "t", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(p, "modulate:a", 0.0, 0.3)
	t.tween_callback(p.queue_free)

class Pierce extends Control:
	var a = Vector2.ZERO
	var b = Vector2.ZERO
	var color = Color.WHITE
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var head = a.lerp(b, t)
		var tail = a.lerp(b, max(0.0, t - 0.45))
		if head.distance_to(tail) < 2.0:
			return
		var n = (head - tail).normalized().orthogonal()
		draw_colored_polygon(PackedVector2Array([tail, head + n * 12.0, head + (head - tail).normalized() * 18.0, head - n * 12.0]), Color(color, 0.45))
		draw_line(tail, head, Color(1, 0.95, 0.8, 0.95), 4.0, true)
		draw_circle(head, 9.0, Color(1, 0.9, 0.7, 0.9))

# Two crossing slashes over the target (the second blow of Double Attack).
static func slash(layer, rect, color, at):
	var s = Slash.new()
	s.color = color
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = rect.size
	s.position = _local(layer, rect.position)
	s.modulate.a = 0.0
	layer.add_child(s)
	var t = _tw(s)
	t.tween_interval(at)
	t.tween_property(s, "modulate:a", 1.0, 0.02)
	t.tween_property(s, "t", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 0.0, 0.3)
	t.tween_callback(s.queue_free)

class Slash extends Control:
	var color = Color.WHITE
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var m = size * 0.12
		for k in range(2):
			var k0 = clamp(t * 2.0 - k * 0.6, 0.0, 1.0)
			if k0 <= 0.0:
				continue
			var p0 = Vector2(m.x, m.y) if k == 0 else Vector2(size.x - m.x, m.y)
			var p1 = Vector2(size.x - m.x, size.y - m.y) if k == 0 else Vector2(m.x, size.y - m.y)
			var e = p0.lerp(p1, k0)
			draw_line(p0, e, Color(color, 0.5), 9.0, true)
			draw_line(p0, e, Color(1, 1, 1, 0.95), 3.0, true)

# Speed lines trailing behind a Quick Attack as it goes in first.
static func speed_lines(layer, rect, color, at, seed_value):
	var s = Speed.new()
	s.color = color
	s.seed_value = seed_value
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = rect.size * Vector2(1.0, 1.6)
	s.position = _local(layer, rect.position) - Vector2(0, rect.size.y * 0.3)
	s.modulate.a = 0.0
	layer.add_child(s)
	var t = _tw(s)
	t.tween_interval(at)
	t.tween_property(s, "modulate:a", 1.0, 0.03)
	t.tween_property(s, "t", 1.0, 0.35)
	t.tween_callback(s.queue_free)

class Speed extends Control:
	var color = Color.WHITE
	var seed_value = 0
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var rng = RandomNumberGenerator.new()
		rng.seed = int(seed_value) * 613 + 5
		var fade = 1.0 - t
		for i in range(9):
			var x = rng.randf_range(0.05, 0.95) * size.x
			var ln = rng.randf_range(0.25, 0.55) * size.y
			var y = size.y * (0.2 + 0.8 * t) + rng.randf_range(-20.0, 20.0)
			draw_line(Vector2(x, y), Vector2(x, y + ln), Color(color, 0.7 * fade), 2.0, true)

# Ice creeping over a card from its corners (Frostbite).
static func ice(w, at):
	var c = Ice.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = w.size
	c.modulate.a = 0.0
	w.add_child(c)
	var t = _tw(c)
	t.tween_interval(at)
	t.tween_property(c, "modulate:a", 1.0, 0.05)
	t.tween_property(c, "t", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.25)
	t.tween_property(c, "modulate:a", 0.0, 0.4)
	t.tween_callback(c.queue_free)

class Ice extends Control:
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.85, 1.0, 0.22 * t))
		var corners = [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]
		for ci in range(4):
			var o = corners[ci]
			var inward = (size / 2 - o).normalized()
			for k in range(4):
				var a = inward.angle() + (k - 1.5) * 0.35
				var ln = min(size.x, size.y) * 0.45 * t * (0.6 + 0.15 * k)
				var e = o + Vector2(cos(a), sin(a)) * ln
				draw_line(o, e, Color(0.85, 0.95, 1.0, 0.9), 2.0, true)
				draw_line(o.lerp(e, 0.55), o.lerp(e, 0.55) + Vector2(cos(a + 0.7), sin(a + 0.7)) * ln * 0.3, Color(0.85, 0.95, 1.0, 0.7), 1.5, true)

# Stars circling over a card's head (Stun).
static func stars(w, at):
	var c = Stars.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = w.size
	c.modulate.a = 0.0
	w.add_child(c)
	var t = _tw(c)
	t.tween_interval(at)
	t.tween_property(c, "modulate:a", 1.0, 0.05)
	t.tween_property(c, "t", 1.0, 1.0)
	t.tween_property(c, "modulate:a", 0.0, 0.25)
	t.tween_callback(c.queue_free)

class Stars extends Control:
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var c = Vector2(size.x / 2, size.y * 0.18)
		for i in range(4):
			var a = t * TAU * 1.6 + TAU * i / 4.0
			var p = c + Vector2(cos(a) * size.x * 0.32, sin(a) * 10.0)
			var r = 7.0
			var pts = PackedVector2Array()
			for k in range(10):
				var aa = k * TAU / 10.0 - PI / 2
				pts.append(p + Vector2(cos(aa), sin(aa)) * (r if k % 2 == 0 else r * 0.45))
			draw_colored_polygon(pts, Color(1.0, 0.92, 0.45, 0.95))

# A soul rising out of a unit that has gone (Last Breath, Ephemeral).
static func wisp(layer, rect, color, at, mul):
	var s = Wisp.new()
	s.color = color
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = Vector2(rect.size.x, rect.size.y * 2.0)
	s.position = _local(layer, rect.position) - Vector2(0, rect.size.y)
	s.modulate.a = 0.0
	s.mul = mul
	layer.add_child(s)
	var t = _tw(s)
	t.tween_interval(at)
	t.tween_property(s, "modulate:a", 1.0, 0.06)
	t.tween_property(s, "t", 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_callback(s.queue_free)

class Wisp extends Control:
	var color = Color.WHITE
	var mul = 1.0
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var fade = 1.0 - t
		var base = Vector2(size.x / 2, size.y * 0.75)
		for i in range(12):
			var k = t - i * 0.03
			if k <= 0.0:
				continue
			var p = base + Vector2(sin(k * 9.0 + i) * 14.0, -k * size.y * 0.6)
			draw_circle(p, (10.0 - i * 0.6) * mul, Color(color, (0.5 - i * 0.035) * fade))
		var head = base + Vector2(sin(t * 9.0) * 14.0, -t * size.y * 0.6)
		draw_circle(head, 6.0 * mul, Color(1, 1, 1, 0.9 * fade))

# The unit swells for a moment (Fury on a kill, Deathless holding on).
static func swell(w, at):
	if not is_instance_valid(w):
		return
	var t = _tw(w)
	t.tween_interval(at)
	t.tween_callback(func(): w.pivot_offset = w.size / 2)
	t.tween_property(w, "scale", Vector2(1.12, 1.12), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(w, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
