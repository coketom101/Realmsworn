extends RefCounted
# The battle's History (2026-12-06, Thomas: "a history button to see interactions on the board"): what happened,
# newest first, by round, each line with the card's picture. A row opens that card in the full card view.
# Entries are UI-only (main.board_log), built from the same snapshots and engine fx the animations use
# (BattleFx.snapshot before and after a move, Combat.fx): entries() is pure data and tested.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const SmallLandsUI = preload("res://src/ui/small_lands_ui.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const Monster = preload("res://src/engine/monster.gd")

const MAX_ENTRIES = 200
const PANEL_W = 340.0
const THUMB = Vector2(38, 38)

# What one move did: [{round, side, card, text}] in the order it happened. side 0 = you, 1 = the enemy, -1 = both.
static func entries(db, before: Dictionary, after: Dictionary, events: Array) -> Array:
	var out = []
	var units_b = before.get("units", {})
	var units_a = after.get("units", {})
	var rnd = int(after.get("round", before.get("round", 0)))
	var name_of = func(id): return str(db.cards.get(db.base_of(id) if db.has_method("base_of") else id, {}).get("name", id)) if str(id) != "" else ""
	var card_of = func(uid):
		if units_b.has(uid):
			return str(units_b[uid]["card"])
		return str(units_a.get(uid, {}).get("card", ""))
	var side_of = func(uid):
		if units_b.has(uid):
			return int(units_b[uid]["side"])
		return int(units_a.get(uid, {}).get("side", -1))
	if not before.is_empty() and rnd > int(before.get("round", rnd)):
		out.append({"round": rnd, "side": -1, "card": "", "text": "Round %d begins" % rnd, "kind": "round"})
	var whose = func(side, id, cap = true):
		var n = name_of.call(id)
		if side == 0:
			return ("Your " if cap else "your ") + n
		if side == 1:
			return ("Enemy " if cap else "enemy ") + n
		return n
	var struck_nexus = [0, 0]
	for e in events:
		match str(e.get("t", "")):
			"play":
				out.append({"round": rnd, "side": int(e["p"]), "card": str(e["card"]), "kind": "play",
					"text": "%s %s" % ["played" if str(e.get("type", "")) != "spell" else "cast", name_of.call(e["card"])]})
			"strike":
				var src = card_of.call(e.get("src", ""))
				var side = side_of.call(e.get("src", ""))
				if e.get("caravan", false):   # a mission's caravan took it (src/engine/mission.gd)
					out.append({"round": rnd, "side": side, "card": src, "kind": "strike", "text": "%s hit your caravan for %d" % [whose.call(side, src), int(e.get("amount", 0))]})
				elif e.has("nexus"):
					struck_nexus[int(e["nexus"])] += int(e.get("amount", 0))   # what a giant's part took of it comes off at "part_hit"
					out.append({"round": rnd, "side": side, "card": src, "kind": "nexus",
						"text": "%s hit the %s Nexus for %d" % [whose.call(side, src), "enemy" if side == 0 else "your", int(e.get("amount", 0))]})
				elif int(e.get("amount", 0)) > 0:
					out.append({"round": rnd, "side": side, "card": src, "kind": "strike",
						"text": "%s struck %s for %d" % [whose.call(side, src), whose.call(side_of.call(e.get("dst", "")), card_of.call(e.get("dst", "")), false), int(e["amount"])]})
			"level_up":
				out.append({"round": rnd, "side": int(e.get("p", 0)), "card": str(e["card"]), "kind": "level",
					"text": "%s levelled up" % whose.call(int(e.get("p", 0)), e["card"])})
			"ultimate":
				out.append({"round": rnd, "side": int(e["p"]), "card": str(e["card"]), "kind": "ultimate", "text": "%s: %s" % ["Team Ultimate" if e.has("with") else "Ultimate", e["name"]]})
			"last_stand":
				if e["how"] == "on":
					out.append({"round": rnd, "side": int(e["p"]), "card": "", "kind": "ultimate", "text": "%s last stand: one final round" % ("Your" if int(e["p"]) == 0 else "The enemy's")})
			"part_hit":
				struck_nexus[int(e["p"])] -= int(e["amount"])
				out.append({"round": rnd, "side": 1 - int(e["p"]), "card": "", "kind": "nexus", "text": "%s took %d (%d left)" % [str(e.get("name", "A part")), int(e["amount"]), int(e["left"])]})
			"part_break":
				out.append({"round": rnd, "side": 1 - int(e["p"]), "card": "", "kind": "ultimate", "text": "%s broken: its power is gone" % str(e.get("name", "A part"))})
			"giant_topple":
				out.append({"round": rnd, "side": 1 - int(e["p"]), "card": "", "kind": "ultimate", "text": "The giant is toppled"})
			"monster_come":
				out.append({"round": rnd, "side": -1, "card": "", "kind": "round", "text": "%s joined the fight" % str(e["name"])})
			"monster_act":
				out.append({"round": rnd, "side": -1, "card": "", "kind": "round", "text": "The monster attacked both sides: %s" % str(Monster.MOVES.get(e["move"], "")).to_lower()})
			"monster_bite":
				if int(e["amount"]) > 0:
					var to = int(e["nexus"]) if e.has("nexus") else int(side_of.call(e["uid"]))
					out.append({"round": rnd, "side": to, "card": "" if e.has("nexus") else card_of.call(e["uid"]), "kind": "strike", "text": "The monster hit %s for %d" % [
						("your Nexus" if to == 0 else "the enemy Nexus") if e.has("nexus") else whose.call(to, card_of.call(e["uid"]), false), int(e["amount"])]})
			"monster_hit":
				struck_nexus[1 - int(e["p"])] -= int(e["amount"])
				out.append({"round": rnd, "side": int(e["p"]), "card": "", "kind": "nexus", "text": "%s took %d (%d left)" % [str(e["name"]), int(e["amount"]), int(e["left"])]})
			"monster_slain":
				out.append({"round": rnd, "side": int(e["p"]), "card": "", "kind": "ultimate", "text": "Slew %s and took its power" % str(e["name"])})
			"ground":
				if str(e["kind"]) != "":
					out.append({"round": rnd, "side": -1, "card": "", "kind": "round", "text": "%s lane: %s" % [Battlefield.PLACES[int(e["lane"])].capitalize(), Battlefield.NAMES[str(e["kind"])].to_lower()]})
			"ground_burn":
				var hot = side_of.call(e["uid"])
				out.append({"round": rnd, "side": hot, "card": card_of.call(e["uid"]), "kind": "strike", "text": "%s burned for %d" % [whose.call(hot, card_of.call(e["uid"])), Battlefield.BURN]})
			"ground_crack":
				out.append({"round": rnd, "side": -1, "card": "", "kind": "round", "text": "The ice in the %s lane broke" % Battlefield.PLACES[int(e["lane"])]})
			"mission":
				var said = {"won": "Mission complete", "lost": "Mission failed"}.get(str(e["how"]), "")
				if str(e["how"]) in ["wave", "beast"]:
					said = "%s joined the enemy" % name_of.call(e["card"])
				if said != "":
					out.append({"round": rnd, "side": 0 if e["how"] == "won" else 1, "card": str(e.get("card", "")), "kind": "ultimate", "text": said})
			"plan":
				var tells = {"coming": "Next round: %s" % str(e.get("words", "")), "stopped": "%s stopped" % str(e.get("name", "")),
					"half": "%s at half strength" % str(e.get("name", "")), "full": "%s struck" % str(e.get("name", "")), "gone": "%s lost its target" % str(e.get("name", ""))}.get(str(e["how"]), "")
				if tells != "":
					out.append({"round": rnd, "side": 0 if e["how"] == "stopped" else 1, "card": "", "kind": "ultimate", "text": tells})
			"tide":
				if e["how"] != "step":
					out.append({"round": rnd, "side": 0, "card": "", "kind": "ultimate", "text": {"set": "Turn the tide: %s" % str(e.get("words", "")), "done": "The tide turns: %s" % str(e.get("words", "")).to_lower()}.get(str(e["how"]), "Goal missed")})
			"guard_break":
				out.append({"round": rnd, "side": 1 - int(e["p"]), "card": "", "kind": "ultimate", "text": "%s guard broken" % ("The enemy's" if int(e["p"]) == 1 else "Your")})
			"champion_call":
				out.append({"round": rnd, "side": int(e.get("p", 0)), "card": str(e["card"]), "kind": "call",
					"text": "called %s" % name_of.call(e["card"])})
			_:
				var n = SmallLandsUI.note(e, name_of)
				if not n.is_empty():
					out.append({"round": rnd, "side": n["side"], "card": n["card"], "kind": "land", "text": n["text"]})
	for uid in units_b:
		if not units_a.has(uid):
			out.append({"round": rnd, "side": int(units_b[uid]["side"]), "card": str(units_b[uid]["card"]), "kind": "died",
				"text": "%s died" % whose.call(int(units_b[uid]["side"]), units_b[uid]["card"])})
	# Nexus changes that no strike explains: spells, abilities, healing.
	if not before.is_empty():
		for p in range(2):
			var d = int(after["nexus"][p]) - int(before["nexus"][p]) + struck_nexus[p]
			if d != 0:
				out.append({"round": rnd, "side": p, "card": "", "kind": "nexus_change",
					"text": "%s Nexus %s %d" % ["Your" if p == 0 else "Enemy", "healed" if d > 0 else "took", abs(d)]})
	return out

# Who did it, for a row: "You", "Enemy" or "".
static func who(entry) -> String:
	if entry["kind"] in ["died", "nexus_change", "round", "nexus", "strike", "level"]:
		return ""
	return "You" if int(entry["side"]) == 0 else ("Enemy" if int(entry["side"]) == 1 else "")

static func line(entry) -> String:
	var w = who(entry)
	return (w + " " if w != "" else "") + str(entry["text"])

# The panel: rows newest first, a heading per round. Returns the PanelContainer (named "BattleHistory").
static func panel(host, log_entries: Array) -> PanelContainer:
	var p = PanelContainer.new()
	p.name = "BattleHistory"
	p.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.02, 0.03, 0.09, 0.96), UITheme.GOLD, Color(UITheme.GOLD, 0.2), 1, 10, 10))
	p.z_index = 30
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var top = HBoxContainer.new()
	v.add_child(top)
	var h = host._add_label(top, "HISTORY", 14)
	UITheme.heading(h, 14, UITheme.GOLD, 3, 700)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close = host._add_button(top, "CLOSE", host.toggle_board_history)
	close.name = "HistoryClose"
	UITheme.back(close)
	var scroll = ScrollContainer.new()
	scroll.name = "HistoryScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var rows = VBoxContainer.new()
	rows.name = "HistoryRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	scroll.add_child(rows)
	if log_entries.is_empty():
		host._add_label(rows, "Nothing has happened yet.", 13, UITheme.DIM)
		return p
	var shown_round = -999
	for i in range(log_entries.size() - 1, -1, -1):
		var e = log_entries[i]
		if e["kind"] == "round":
			continue
		if int(e["round"]) != shown_round:
			shown_round = int(e["round"])
			var rh = host._add_label(rows, "ROUND %d" % shown_round, 11)
			UITheme.caption(rh, UITheme.GOLD_DIM)
		rows.add_child(_row(host, e))
	return p

static func _row(host, e) -> Control:
	var bar = PanelContainer.new()
	bar.name = "HistoryRow"
	var tint = Color("#5aa0ff") if int(e["side"]) == 0 else (Color("#e06a5a") if int(e["side"]) == 1 else UITheme.DIM)
	var st = UITheme.box(Color(0.05, 0.06, 0.16, 0.85), Color(0, 0, 0, 0), 0, 6)
	st.border_width_left = 3
	st.border_color = tint
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	bar.add_theme_stylebox_override("panel", st)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var card = str(e.get("card", ""))
	if card != "":
		var tex = CardWidget.card_texture(host.db.art_file(card), CardWidget.THUMB_CARD_UP_TO, false)
		var pic = TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = THUMB
		pic.clip_contents = true
		row.add_child(pic)
		bar.set_meta("zoom_card", card)
		bar.mouse_filter = Control.MOUSE_FILTER_PASS
		bar.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
				host.open_card_zoom(host._card_info(card)))
	var l = host._add_label(row, line(e), 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size.x = 120
	l.add_theme_color_override("font_color", UITheme.TEXT if card != "" else UITheme.DIM)
	return bar
