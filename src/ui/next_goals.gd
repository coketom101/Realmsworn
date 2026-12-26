extends RefCounted
# NEXT UP on the home panel (UI pass 57, 2026-12-12, from the engagement thread's review: "a next goal line on
# home"): the few things closest to paying out, each a tap away. Quest rewards ready to claim first, then the quest
# nearest done, your champion's next level (or Mastery rank) and the Weekly Cache's next tier.
# plan() is pure data (tested); draw() builds the panel.
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const QuestsScreen = preload("res://src/ui/quests_screen.gd")

const MOST = 3   # rows on phones (PC shows one more)

# [{key, icon, text, frac (0-1, -1 = no bar), tone}] for the home panel, at most MOST rows.
static func plan(ui, most := MOST, champ := "") -> Array:
	var now = []         # ready now: quest rewards to claim, a star to light, a prestige
	var quest_rows = []
	var champ_rows = []
	var g = ui.goals
	if g != null:
		var ready = g.claimable_count()
		if ready > 0:
			now.append({"key": "claim", "icon": "coin", "text": "%d quest reward%s ready to claim" % [ready, "" if ready == 1 else "s"],
				"frac": -1.0, "tone": UITheme.GOLD_BRIGHT})
		var best = ""
		var best_frac = -1.0
		for period in ["daily", "weekly"]:
			for id in g.active(period):
				if g.is_claimed(id) or g.can_claim(id):
					continue
				var q = g.quest(id)
				var frac = float(g.progress(id)) / max(1, int(q.get("target", 1)))
				if frac > best_frac:
					best = id
					best_frac = frac
		if best != "":
			var q = g.quest(best)
			quest_rows.append({"key": "quest", "icon": "card", "text": "%s  %d / %d" % [QuestsScreen.short_name(str(q.get("name", ""))),
				int(g.progress(best)), int(q.get("target", 1))], "frac": best_frac, "tone": UITheme.TEXT})
	if champ == "":
		champ = champion_of(ui)
	var later = []   # rows that come after the quest row: the next unlock
	if ui.db.champions.has(champ) and ui.progression != null:
		var p = ui.progression
		var name = str(ui.db.champions[champ].get("name", champ)).split(",")[0]
		var goals = p.next_goals(champ, 4) if p.has_method("next_goals") else []   # (engagement round 16)
		var level_row = {}
		for e in goals:
			match str(e.get("kind", "")):
				"star":   # something to do right now goes first, in gold
					now.append({"key": "star", "icon": "star", "text": _plain(e["text"]), "frac": -1.0, "tone": UITheme.GOLD_BRIGHT})
				"prestige":
					now.append({"key": "prestige", "icon": "star", "text": _plain(e["text"]), "frac": -1.0, "tone": UITheme.GOLD_BRIGHT})
				"level":
					var xp = e.get("xp", [0, 1])
					level_row = {"key": "champion", "icon": "level", "text": "%s  -  %s" % [name, _plain(e["text"])],
						"frac": float(xp[0]) / max(1, int(xp[1])), "tone": UITheme.TEXT}
				"unlock":
					later.append({"key": "unlock", "icon": "lock", "text": _plain(e["text"]), "frac": -1.0, "tone": UITheme.TEXT})
		if level_row.is_empty():
			var xp = p.xp_progress(champ)
			if int(xp[1]) > 0:
				level_row = {"key": "champion", "icon": "level", "text": "%s: %d XP to level %d" % [name, int(xp[1]) - int(xp[0]), p.level(champ) + 1],
					"frac": float(xp[0]) / max(1, int(xp[1])), "tone": UITheme.TEXT}
			else:
				var mp = p.mastery_progress(champ)
				if int(mp[1]) > 0:
					level_row = {"key": "champion", "icon": "star", "text": "%s: %d XP to Mastery %d" % [name, int(mp[1]) - int(mp[0]), p.mastery(champ) + 1],
						"frac": float(mp[0]) / max(1, int(mp[1])), "tone": UITheme.TEXT}
		if not level_row.is_empty():
			champ_rows.append(level_row)
	if ui.has_method("vault"):
		var v = ui.vault()
		if v.to_next() > 0:
			var need = v.to_next()
			later.append({"key": "cache", "icon": "spark", "text": "Weekly Cache: %d ember%s to tier %d" % [need, "" if need == 1 else "s", v.tier() + 1],
				"frac": float(v.points()) / max(1, v.points() + need), "tone": UITheme.TEXT})
	return (now + champ_rows + quest_rows + later).slice(0, most)

# A goal sentence for a one-line row: no closing full stop.
static func _plain(text) -> String:
	var t = str(text).strip_edges()
	return t.substr(0, t.length() - 1) if t.ends_with(".") else t

# The champion NEXT UP talks about: the one on the run (or the saved run's state), else the last one played.
static func champion_of(ui, saved = null) -> String:
	if ui.run != null and ui.db.champions.has(str(ui.run.state.get("champion_id", ""))):
		return str(ui.run.state["champion_id"])
	if typeof(saved) == TYPE_DICTIONARY:
		if ui.db.champions.has(str(saved.get("champion_id", ""))):
			return str(saved["champion_id"])
		var card = ui.db.base_of(str(saved.get("champion", "")))   # (older runs keep only the champion's card)
		for id in ui.db.champions:
			if str(ui.db.champions[id].get("card", "")) == card:
				return id
	return str(ui.profile.get("last_champion", ""))

# The panel; go = {key: Callable} (claim/quest -> Quests, champion -> the champion page, cache -> Weekly Cache).
static func draw(ui, parent: Control, go: Dictionary, champ: String, width: float) -> Variant:
	var upright = UITheme.upright and UITheme.phone_pages
	var tight = UITheme.phone_pages and not upright   # sideways phones: under the card fan, the first row only
	var pc_rows = MOST + 1 if ui.size.y >= 900 else MOST   # (a 1280x800 window: a fourth row reached the card fan)
	var rows = plan(ui, pc_rows if not UITheme.phone_pages else (1 if tight else 2), champ)
	if rows.is_empty():
		return null
	var phone = UITheme.phone_pages
	var panel = PanelContainer.new()
	panel.name = "NextGoals"
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.045, 0.12, 0.84)
	sb.border_color = UITheme.HAIR
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.corner_detail = 1
	sb.set_content_margin_all(14 if not phone else 10)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = width
	parent.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	panel.add_child(v)
	var head = ui._add_label(v, "NEXT UP", 12)
	UITheme.heading(head, 12, UITheme.GOLD, 4, 700)
	for r in rows:
		var b = Button.new()
		b.name = "NextGoal_" + str(r["key"])
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 34 if not phone else (32 if tight else 40)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var cb = go.get(r["key"], go.get("quest" if r["key"] == "claim" else "", Callable()))
		if cb is Callable and cb.is_valid():
			b.pressed.connect(cb)
			b.pressed.connect(ui._click)
		v.add_child(b)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		var icon = StatIcon.make(r["icon"], 16, r["tone"] if r["key"] == "claim" else null)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)
		var t = ui._add_label(col, r["text"], 13, r["tone"])
		t.autowrap_mode = TextServer.AUTOWRAP_OFF
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.clip_text = true
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if float(r["frac"]) >= 0.0:
			var bar = ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size.y = 4
			bar.max_value = 1.0
			bar.step = 0.0
			bar.value = clamp(float(r["frac"]), 0.0, 1.0)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(bar)
	return panel
