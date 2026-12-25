extends RefCounted
# Buffs you can follow (Thomas, 2026-12-08, testing Celandine: "could not see which units got buffed"): every unit
# a buff, keyword, heal or stacks reached (engine fx "lift", Effects.LIFT_OPS) lights up in turn, with a light that
# flies to it from what did it (a unit; the deck for a Chime or Talisman; the side's Nexus for powers and relics)
# and the effect's own look (keyword_sigils.gd), and its +N|+N chip and keyword tag land with that light. Cards in
# hand that change (fx "hand": cost, Power, Health) and Everywhere buffs (fx "everywhere": the hand and the deck)
# light up too.
#   extra(before, after, events, full, out, timing)  pure data: adds "lift", "hand_buff" and "everywhere" steps
#     and moves each lifted unit's buff/keyword steps to its turn (tested)
#   play_step(layer, step, widgets, orbs, more)       draws one step (only inside the scene tree)
const Juice = preload("res://src/ui/battle_juice.gd")
const Sigils = preload("res://src/ui/keyword_sigils.gd")
const Mark = preload("res://src/ui/champion_mark.gd")
const Small = preload("res://src/ui/small_moments.gd")

const MAX_LIFTS = 10       # units lit one after another in one move (the rest light with the last)
const LIFT_GAP = 0.13      # between one unit's light and the next
const LIFT_FLIGHT = 0.22   # how long the light takes to reach the unit
const CHIME_WAIT = 0.4     # a Chime's card is shown at the deck first, then its lights fly
const KIND = {"buff": "buff", "grant_keyword": "buff", "add_stacks": "buff", "set_stats": "magic", "heal": "heal"}

static var speed = 1.0     # BattleFx.speed
static var flashes = true  # BattleFx.flashes

# "+1|+1", "-1 cost", "+2 Power" ...: what a hand change says.
static func hand_text(cost, power, health) -> String:
	var parts = []
	if power != 0 or health != 0:
		parts.append("%s%d|%s%d" % ["+" if power >= 0 else "", power, "+" if health >= 0 else "", health])
	if cost != 0:
		parts.append("%s%d cost" % ["+" if cost > 0 else "", cost])
	return " ".join(PackedStringArray(parts))

static func extra(before, after, events, full, out, timing):
	var land = max(float(timing.get("after_cast", 0.0)), float(timing.get("struck", 0.0)))
	# a Chime/Talisman card shown at the deck first: its lights leave once it has been seen
	for st in out:
		if st.get("anim") == "pile" and str(st.get("how", "")) in ["chime", "talisman"]:
			land = max(land, float(st["at"]) + CHIME_WAIT)
	var order = []
	var first = {}
	for e in events:
		if e.get("t") != "lift":
			continue
		var uid = e.get("dst", -1)
		if first.has(uid) or not after["units"].has(uid):
			continue
		first[uid] = e
		order.append(uid)
	# a spell aimed at a unit already sends its own bolt there (battle_juice.gd): its light needs no second flight
	var bolted = {}
	for st in out:
		if st.get("anim") == "bolt" and typeof(st.get("uid", null)) == TYPE_INT:
			bolted[st["uid"]] = float(st["at"]) + Juice.BOLT_TIME
	var when = {}
	var k = 0
	# a buff that reaches many units at once: one great emblem first, then its lights (champion_mark.gd)
	var many = {}
	for uid in order:
		if Mark.BUFF_OPS.has(str(first[uid].get("op", "buff"))) and not bolted.has(uid):
			var key = [int(first[uid].get("p", 0)), str(first[uid].get("card", ""))]
			if not many.has(key):
				many[key] = []
			many[key].append(uid)
	var great = {}
	for key in many:
		if full and many[key].size() >= Mark.MANY:
			var e = first[many[key][0]]
			var st = {"anim": "great_mark", "at": land, "side": key[0], "card": key[1], "uids": many[key], "uid": many[key][0]}
			if typeof(e.get("src", -1)) == TYPE_INT and int(e.get("src", -1)) >= 0:
				st["src"] = int(e["src"])
			out.append(st)
			for uid in many[key]:
				great[uid] = true
	if not great.is_empty():
		land += Mark.GREAT_TIME
	for uid in order:
		var e = first[uid]
		var st = {"anim": "lift", "uid": uid, "op": str(e.get("op", "buff")), "side": int(e.get("p", 0)),
			"kind": KIND.get(str(e.get("op", "")), "buff"), "card": str(e.get("card", "")), "fly": full}
		if bolted.has(uid):
			st["at"] = bolted[uid]
			st["fly"] = false
		else:
			st["at"] = land + min(k, MAX_LIFTS - 1) * Small.spread(min(order.size(), MAX_LIFTS), LIFT_GAP)
			when[uid] = st["at"] + (LIFT_FLIGHT if full else 0.0)
			k += 1
		if great.has(uid):
			st["great"] = true
		var src = e.get("src", -1)
		if typeof(src) == TYPE_INT and src >= 0 and src != uid and (after["units"].has(src) or before["units"].has(src)):
			st["src"] = src
		out.append(st)
	# each unit's own chip and tag land with its light
	for st in out:
		if st.get("anim") in ["buff", "debuff", "keyword", "heal"] and when.has(st.get("uid", -1)):
			st["at"] = max(float(st["at"]), when[st["uid"]])
		# a stat change wears the colours of the card that gave it (Juice.stat_burst)
		if st.get("anim") in ["buff", "debuff"] and first.has(st.get("uid", -1)):
			var e = first[st["uid"]]
			st["from_card"] = str(e.get("card", ""))
			st["lit"] = full   # its light already draws the buff: this step only brings the new numbers
			if typeof(e.get("src", -1)) == TYPE_INT and int(e.get("src", -1)) >= 0:
				st["from_uid"] = int(e["src"])
	# cards in hand that changed (yours only: the enemy's hand stays hidden), one chip per card
	var hand = {}
	for e in events:
		if e.get("t") != "hand" or int(e.get("p", 1)) != 0:
			continue
		var i = int(e.get("index", -1))
		if not hand.has(i):
			hand[i] = [0, 0, 0]
		hand[i][0] += int(e.get("cost", 0))
		hand[i][1] += int(e.get("power", 0))
		hand[i][2] += int(e.get("health", 0))
	var k2 = 0
	for i in hand:
		var d = hand[i]
		var text = hand_text(d[0], d[1], d[2])
		if text == "" or i < 0:
			continue
		out.append({"anim": "hand_buff", "at": land + 0.05 + min(k2, 6) * Small.spread(min(hand.size(), 7), 0.08), "index": i, "text": text, "good": d[0] <= 0 and d[1] >= 0 and d[2] >= 0})
		k2 += 1
	# Everywhere: the deck and the hand light up with what every unit card there now gets
	for e in events:
		if e.get("t") != "everywhere":
			continue
		var words = hand_text(0, int(e.get("power", 0)), int(e.get("health", 0)))
		var kw = str(e.get("keyword", ""))
		if kw != "":
			words = (words + " " if words != "" else "") + (kw.get_slice(":", 1) if ":" in kw else kw).replace("_", " ").to_upper()
		out.append({"anim": "everywhere", "at": land + 0.1, "side": int(e.get("p", 0)), "text": words + " EVERYWHERE", "keyword": kw})

# ---------- play side ----------
static func play_step(layer, s, widgets, orbs, more):
	var at = float(s["at"])
	match str(s["anim"]):
		"great_mark":
			var root = Mark.root_for(s, widgets, more)
			var boxes = []
			for uid in s["uids"]:
				if is_instance_valid(widgets.get(uid)):
					boxes.append(widgets[uid].get_global_rect())
			if root != "" and not boxes.is_empty() and Mark.Painted.quality != "off":
				more["great_at"] = Mark.great(layer, boxes, root, at, int(s["side"]))
		"lift":
			var w = widgets.get(s["uid"])
			if not is_instance_valid(w):
				return
			var to = w.get_global_rect().get_center()
			var col = Juice.BOLT_COLOURS.get(str(s.get("kind", "buff")), Color(1.0, 0.85, 0.35))
			var flight = LIFT_FLIGHT if s.get("fly", false) else 0.0
			var root = Mark.root_for(s, widgets, more) if Mark.BUFF_OPS.has(str(s.get("op", "buff"))) else ""
			if root != "":
				col = Mark.colour(root)
			if flight > 0.0:
				var from = Vector2.ZERO
				var sw = widgets.get(s.get("src", -1))
				var side = int(s.get("side", 0))
				if s.get("great", false) and more.has("great_at"):
					from = more["great_at"]
				elif is_instance_valid(sw):
					from = sw.get_global_rect().get_center()
				elif s.get("card", "") != "":
					var decks = more.get("deck", [])
					if side < decks.size() and decks[side] is Rect2 and decks[side].size != Vector2.ZERO:
						from = decks[side].get_center()
				if from == Vector2.ZERO and side < orbs.size() and is_instance_valid(orbs[side]):
					from = orbs[side].get_global_rect().get_center()
				if from != Vector2.ZERO and from.distance_to(to) > 8.0:
					Juice.bolt(layer, from, to, at, col, flight)
			if root == "" or not Mark.play(layer, w.get_global_rect(), root, at + flight * 0.7):
				Sigils.play(layer, w.get_global_rect(), Sigils.effect_recipe(s.get("op", "buff")), at + flight * 0.7, 0.9, false, w)
		"hand_buff":
			var hand = more.get("hand", [])
			var i = int(s["index"])
			if i < 0 or i >= hand.size() or not is_instance_valid(hand[i]):
				return
			var w = hand[i]
			var col = Color(1.0, 0.85, 0.35) if s.get("good", true) else Color(0.8, 0.5, 1.0)
			Sigils.play(layer, w.get_global_rect(), Sigils.effect_recipe("buff" if s.get("good", true) else "debuff"), at, 0.8, false, w)
			# over the sigil's light, so the new numbers read (Juice.STAT_Z)
			Juice._tag(layer, w, str(s["text"]), null, col, at + 0.12, true, 0, 18, Juice.STAT_HOLD).z_index = Juice.STAT_Z
			_glow(w, col, at)
		"everywhere":
			var side = int(s.get("side", 0))
			var decks = more.get("deck", [])
			var col = Color(1.0, 0.85, 0.35)
			var r = Sigils.recipe(s["keyword"]) if str(s.get("keyword", "")) != "" else Sigils.effect_recipe("buff")
			if side < decks.size() and decks[side] is Rect2 and decks[side].size != Vector2.ZERO:
				var pile = decks[side]
				Sigils.play(layer, pile, r, at, 1.2)
				Juice.callout(layer, str(s["text"]), pile.get_center() + Vector2(-140, -70 if side == 0 else 70), at, col, 20, true, "", 0.5)
			if side == 0:
				var k = 0
				for w in more.get("hand", []):
					if not is_instance_valid(w) or not ("info" in w) or str(w.info.get("type", "")) != "unit":
						continue
					Sigils.play(layer, w.get_global_rect(), r, at + 0.15 + k * 0.06, 0.7, false, w)
					_glow(w, col, at + 0.15 + k * 0.06)
					k += 1

# A hand card glows for a moment.
static func _glow(w, col, at):
	var t = w.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	t.tween_interval(at)
	t.tween_property(w, "self_modulate", Color(1.0 + col.r * 0.6, 1.0 + col.g * 0.6, 1.0 + col.b * 0.3), 0.1)
	t.tween_property(w, "self_modulate", Color.WHITE, 0.35)
