extends RefCounted
# Studio rule builder: the visual TRIGGER -> CONDITIONS -> TARGETS -> EFFECTS -> RESTRICTIONS editor for abilities
# (cards, powers, relics, items, keywords), with value modes (numbers, counts, counters, advanced expressions).
# Split out of src/ui/studio_screen.gd (refactor, 2026-12-11): the studio loads it on first use and forwards its
# public calls here. `host` is the StudioScreen that made it (held weakly, so no reference cycle), `ui` the running
# main.gd; StudioScreen's constants and inner classes are read as Host.<NAME>.
const Host = preload("res://src/ui/studio_screen.gd")

var ui
var _host
var host:
	get: return _host.get_ref()

func _init(screen):
	ui = screen.ui
	_host = weakref(screen)

# ---------- rule builder ----------
func _abilities_editor(form, d):
	host._section(form, "ABILITIES  (trigger -> conditions -> effects -> limits)")
	var list = d.get("abilities", [])
	d["abilities"] = list
	for i in range(list.size()):
		var a = list[i]
		var panel = PanelContainer.new()
		form.add_child(panel)
		var box = VBoxContainer.new()
		panel.add_child(box)
		var head = HBoxContainer.new()
		box.add_child(head)
		ui._add_label(head, "Ability %d" % (i + 1), 14, Host.UITheme.GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host._btn(head, "Remove ability", func(): list.remove_at(i); host.commit())
		var trig = host._row(box, "Trigger")
		var trigger_ids = Host.Vocab.TRIGGERS.keys()
		_labeled_option(trig, trigger_ids, Host.Vocab.TRIGGERS, a.get("trigger", ""), func(t): change_trigger(d, a, t))
		if not host.fit_hint.is_empty() and host.fit_hint.get("key", "") == JSON.stringify(a):
			_fit_panel(box, d, a)
		_conditions_editor(box, a, "conditions", 0)
		ui._add_label(box, "Effects", 13, Host.UITheme.DIM)
		_effects_editor(box, a, "effects", 0)
		var lim_row = host._row(box, "Limits (0 = none)")
		var lim = HFlowContainer.new()
		lim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lim_row.add_child(lim)
		var r = a.get("restriction", {})
		for key in Host.Vocab.RESTRICTIONS:
			ui._add_label(lim, key.replace("per_", "per ").replace("game", "battle"), 12, Host.UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_OFF
			var spin = SpinBox.new()
			spin.max_value = 99
			spin.value = int(r.get(key, 0))
			spin.value_changed.connect(func(v):
				if int(v) <= 0:
					r.erase(key)
				else:
					r[key] = int(v)
				if r.is_empty():
					a.erase("restriction")
				else:
					a["restriction"] = r
				host.commit())
			lim.add_child(spin)
	var add = host._row(form, "Add ability")
	_labeled_option(add, [""] + Host.Vocab.TRIGGERS.keys(), Host.Vocab.TRIGGERS, "", func(t):
		if t != "":
			list.append({"trigger": t, "effects": [{"op": "draw", "amount": 1}]})
			host.commit(), "(choose a trigger)")

# Changing a trigger fixes words that no longer fit (RuleFit) and shows what changed.
func change_trigger(d, a, t):
	if t == a.get("trigger", ""):
		return
	var fit = Host.RuleFit.retrigger(host.db(), d, a, t, str(d.get("type", "")) == "unit")
	host.fit_hint = {}
	if not fit["notes"].is_empty() or not fit["suggest"].is_empty():
		host.fit_hint = {"key": JSON.stringify(a), "notes": fit["notes"]}
	host.commit()

func _fit_panel(box, d, a):
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Host.UITheme.box(Color(0.22, 0.18, 0.06, 0.9), Color(0.8, 0.65, 0.25), 1, 6))
	box.add_child(panel)
	var v = VBoxContainer.new()
	panel.add_child(v)
	ui._add_label(v, "Trigger changed", 13, Host.UITheme.GOLD)
	for n in host.fit_hint.get("notes", []):
		ui._add_label(v, n, 12).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for path in Host.RuleFit.suggestions(a):
		var row = HBoxContainer.new()
		v.add_child(row)
		var l = ui._add_label(row, Host.RuleFit.describe_suggestion(a, path), 12)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host._btn(row, "Aim at that unit", func():
			var before = Host.Describe.ability(host.db(), a)
			Host.RuleFit.aim_at_unit(a, path)
			if typeof(d.get("text")) == TYPE_STRING:
				d["text"] = str(d["text"]).replace(before, Host.Describe.ability(host.db(), a))
			host.fit_hint["key"] = JSON.stringify(a)
			host.commit())
	host._btn(v, "OK", func(): host.fit_hint = {}; host.show()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _labeled_option(parent, ids, labels, current, on_pick, none_label = ""):
	var pick = OptionButton.new()
	pick.add_theme_font_override("font", ThemeDB.fallback_font)
	pick.add_theme_font_size_override("font_size", 14)
	pick.fit_to_longest_item = false
	pick.clip_text = true
	pick.custom_minimum_size.x = 140
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(ids.size()):
		pick.add_item(none_label if ids[i] == "" else "%s  (%s)" % [labels.get(ids[i], ids[i]), ids[i]])
		pick.set_item_metadata(i, ids[i])
	var at = ids.find(current)
	pick.select(at if at >= 0 else 0)
	pick.item_selected.connect(func(i): on_pick.call(pick.get_item_metadata(i)))
	parent.add_child(pick)
	host._add_search(parent, pick, on_pick)
	return pick

func _effects_editor(form, owner, key, depth):
	var list = owner.get(key, [])
	owner[key] = list
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	form.add_child(box)
	for i in range(list.size()):
		var e = list[i]
		var panel = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", Host.UITheme.box(Color(0.10, 0.10, 0.20, 0.9), Color(0.35, 0.32, 0.5), 1, 6))
		box.add_child(panel)
		var v = VBoxContainer.new()
		panel.add_child(v)
		var head = HBoxContainer.new()
		v.add_child(head)
		var ops = Host.Vocab.OPS.keys()
		var labels = {}
		for op in ops:
			labels[op] = op.replace("_", " ").capitalize()
		_labeled_option(head, ops, labels, e.get("op", ""), func(op):
			if op != e.get("op", ""):
				list[i] = Host.Vocab.default_effect(op)
				host.commit())
		if i > 0:
			host._btn(head, "Up", func(): list.remove_at(i); list.insert(i - 1, e); host.commit())
		host._btn(head, "Remove", func(): list.remove_at(i); host.commit())
		ui._add_label(v, Host.Describe.effect(host.db(), e), 12, Color(0.75, 0.85, 1.0))
		var spec = Host.Vocab.OPS.get(e.get("op", ""), {"params": {}})
		for name in spec["params"]:
			_param_editor(v, e, name, spec["params"][name], depth, name in spec.get("required", []))
		_conditions_editor(v, e, "conditions", depth)
	host._btn(box, "+ Add effect", func(): list.append({"op": "draw", "amount": 1}); host.commit()).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

# A drop-down of condition kinds, written as their rules text.
func _condition_kind(row, current, on_pick):
	var labels = {}
	for t in Host.Vocab.CONDITIONS:
		labels[t] = Host.Vocab.CONDITIONS[t]["text"].replace("{", "<").replace("}", ">")
	return _labeled_option(row, Host.Vocab.CONDITIONS.keys(), labels, current, on_pick)

func _conditions_editor(form, owner, key, depth, title = "Only if", drop_when_empty = true):
	var list = owner.get(key, [])
	var row = host._row(form, title)
	if list.is_empty():
		ui._add_label(row, "(always)" if drop_when_empty else "(none yet)", 12, Host.UITheme.DIM)
	for i in range(list.size()):
		var c = list[i]
		var line = host._row(form, "  condition")
		_condition_kind(line, c.get("type", ""), func(t):
			if t != c.get("type", ""):
				list[i] = Host.Vocab.default_condition(t)
				host.commit())
		host._btn(line, "Remove", func():
			list.remove_at(i)
			if list.is_empty() and drop_when_empty:
				owner.erase(key)
			host.commit())
		var spec = Host.Vocab.CONDITIONS.get(c.get("type", ""), {"params": {}})
		for name in spec["params"]:
			_param_editor(form, c, name, spec["params"][name], depth + 1, name in spec.get("required", []))
	host._btn(row, "+ Condition", func():
		list.append({"type": "event_unit_is_champion"})
		owner[key] = list
		host.commit())

func _param_editor(form, d, name, kind_name, depth, required):
	var row = host._row(form, "    " + name.replace("_", " "))
	match kind_name:
		"value":
			_value_editor(row, d, name, required)
		"int", "percent":
			var spin = SpinBox.new()
			spin.max_value = 100 if kind_name == "percent" else 99
			spin.value = int(d.get(name, 0))
			spin.value_changed.connect(func(v): d[name] = int(v); host.commit())
			row.add_child(spin)
		"target":
			_labeled_option(row, Host.Vocab.TARGETS.keys(), Host.Vocab.TARGETS, d.get(name, ""), func(t): d[name] = t; host.commit())
		"keyword":
			# optional keyword settings (such as "with keyword") start empty instead of showing the first keyword
			var kws = host.keyword_ids() if required else [""] + host.keyword_ids()
			host._option(row, kws, d.get(name, ""), func(k):
				if k == "":
					d.erase(name)
				else:
					d[name] = k
				host.commit(), "(none)")
		"card", "unit_card", "board_card":
			var ids = host._card_ids(kind_name == "unit_card", kind_name == "board_card")
			if not required:
				ids = [""] + ids
			host._option(row, ids, d.get(name, ""), func(c):
				if c == "":
					d.erase(name)
				else:
					d[name] = c
				host.commit(), "(any)")
		"duration":
			host._option(row, ["permanent", "round"], d.get(name, "permanent"), func(x): d[name] = x; host.commit())
		"scope":
			host._option(row, ["game", "adventure"], d.get(name, "game"), func(x): d[name] = x; host.commit())
		"side":
			host._option(row, ["enemy", "own"], d.get(name, "own" if d.get("op", "") in ["draw", "discard", "shuffle_into_deck"] else "enemy"), func(x): d[name] = x; host.commit())
		"until":
			host._option(row, ["", "round_end"], d.get(name, ""), func(x):
				if x == "":
					d.erase(name)
				else:
					d[name] = x
				host.commit(), "(for good)")
		"card_type":
			if required:
				host._option(row, Host.Vocab.CARD_TYPES, d.get(name, "unit"), func(x): d[name] = x; host.commit())
			else:
				host._option(row, [""] + Host.Vocab.CARD_TYPES, d.get(name, ""), func(x):
					if x == "":
						d.erase(name)
					else:
						d[name] = x
					host.commit(), "(any)")
		"hand":
			# the fixed picks, then "the <subtype> cards in your hand" for every subtype ("hand_subtype:<id>")
			var picks = host.hand_picks()
			_labeled_option(row, picks.keys(), picks, d.get(name, "hand"), func(x): d[name] = x; host.commit()).name = "HandPick"
		"pick":
			_labeled_option(row, Host.Vocab.PICKS.keys(), Host.Vocab.PICKS, d.get(name, "cheapest"), func(x): d[name] = x; host.commit())
		"zone":
			_labeled_option(row, Host.Vocab.ZONES.keys(), Host.Vocab.ZONES, d.get(name, "deck"), func(x): d[name] = x; host.commit())
		"rarity":
			host._option(row, Host.Vocab.RARITIES, d.get(name, "common"), func(x): d[name] = x; host.commit())
		"season":
			host._option(row, Host.Vocab.SEASON_NAMES, d.get(name, "spring"), func(x): d[name] = x; host.commit())
		"knot_pick":
			_labeled_option(row, Host.Vocab.KNOT_PICKS.keys(), Host.Vocab.KNOT_PICKS, d.get(name, "cheapest"), func(x): d[name] = x; host.commit())
		"equip_pick":
			_labeled_option(row, Host.Vocab.EQUIP_PICKS.keys(), Host.Vocab.EQUIP_PICKS, d.get(name, "costliest"), func(x): d[name] = x; host.commit())
		"rewrite":
			_labeled_option(row, Host.Vocab.REWRITES.keys(), Host.Vocab.REWRITES, d.get(name, "any"), func(x): d[name] = x; host.commit())
		"unequip_into":
			_labeled_option(row, Host.Vocab.UNEQUIP_INTO.keys(), Host.Vocab.UNEQUIP_INTO, d.get(name, "hand"), func(x): d[name] = x; host.commit())
		"summon_side":
			_labeled_option(row, Host.Vocab.SUMMON_SIDES.keys(), Host.Vocab.SUMMON_SIDES, d.get(name, "own"), func(x): d[name] = x; host.commit())
		"item":
			host._option(row, host._ids_of("items"), d.get(name, ""), func(x): d[name] = x; host.commit())
		"compare":
			host._option(row, Host.Vocab.COMPARE_OPS, d.get(name, ">="), func(x): d[name] = x; host.commit())
		"bool":
			var box = CheckBox.new()
			box.button_pressed = d.get(name, false) == true
			box.toggled.connect(func(on):
				if on:
					d[name] = true
				else:
					d.erase(name)
				host.commit())
			row.add_child(box)
		"power":
			host._option(row, host._ids_of("powers") + host._ids_of("relics"), d.get(name, ""), func(x): d[name] = x; host.commit())
		"rule_keyword":
			var kws = Host.Vocab.KEYWORD_RULES.keys() + host.db().keywords.keys()
			host._option(row, kws, d.get(name, "impact"), func(x): d[name] = x; host.commit())
		"trigger":
			_labeled_option(row, Host.Vocab.TRIGGERS.keys(), Host.Vocab.TRIGGERS, d.get(name, "ally_survives_damage"), func(x): d[name] = x; host.commit())
		"rule_side":
			host._option(row, ["allies", "enemies"], d.get(name, "allies"), func(x): d[name] = x; host.commit())
		"subtype":
			# unit subtypes (content/base/subtypes.json); "" = no filter
			var subs = host.subtype_ids()
			host._option(row, [""] + subs, d.get(name, ""), func(x):
				if x == "":
					d.erase(name)
				else:
					d[name] = x
				host.commit(), "(any)")
		"counter", "string":
			var edit = LineEdit.new()
			edit.text = str(d.get(name, ""))
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			edit.text_submitted.connect(func(t): d[name] = t; host.commit())
			edit.focus_exited.connect(func():
				if str(d.get(name, "")) != edit.text:
					d[name] = edit.text
					host.commit())
			row.add_child(edit)
		"effects":
			if depth >= Host.MAX_UI_DEPTH:
				ui._add_label(row, "(nested too deep to edit here)", 12, Host.UITheme.DIM)
			else:
				_effects_editor(form, d, name, depth + 1)
		"options":
			if depth >= Host.MAX_UI_DEPTH:
				ui._add_label(row, "(nested too deep to edit here)", 12, Host.UITheme.DIM)
			else:
				var options = d.get(name, [])
				d[name] = options
				for j in range(options.size()):
					ui._add_label(form, "      Option %d" % (j + 1), 12, Host.UITheme.DIM)
					var holder = {"effects": options[j]}
					_effects_editor(form, holder, "effects", depth + 1)
				host._btn(row, "+ Option", func(): options.append([{"op": "draw", "amount": 1}]); host.commit())
		"condition":
			# "not": one condition, edited in place (its kind, then its own settings)
			if depth >= Host.MAX_UI_DEPTH:
				ui._add_label(row, Host.Describe.condition(host.db(), d.get(name, {})), 12)
			else:
				var inner = d.get(name, {"type": "event_unit_is_champion"})
				d[name] = inner
				_condition_kind(row, inner.get("type", ""), func(t):
					if t != inner.get("type", ""):
						d[name] = Host.Vocab.default_condition(t)
						host.commit())
				var spec = Host.Vocab.CONDITIONS.get(inner.get("type", ""), {"params": {}})
				for pname in spec["params"]:
					_param_editor(form, inner, pname, spec["params"][pname], depth + 1, pname in spec.get("required", []))
		"conditions":
			# "any of": a list of conditions, any one of which is enough
			if depth >= Host.MAX_UI_DEPTH:
				ui._add_label(row, "%d condition(s)" % d.get(name, []).size(), 12)
			else:
				ui._add_label(row, "(any one of the conditions below)", 12, Host.UITheme.DIM)
				if typeof(d.get(name)) != TYPE_ARRAY:
					d[name] = []
				_conditions_editor(form, d, name, depth + 1, "    any of", false)

# Splits a value into [mode, base, times, plus]; mode "advanced" when it is not one of the simple shapes.
static func value_parts(v) -> Array:
	if typeof(v) != TYPE_DICTIONARY:
		return ["number", int(v) if v != null else 0, 1, 0]
	var plus = 0
	var inner = v
	if v.size() == 1 and v.has("add") and typeof(v["add"]) == TYPE_ARRAY and v["add"].size() == 2 and typeof(v["add"][1]) in [TYPE_INT, TYPE_FLOAT]:
		inner = v["add"][0]
		plus = int(v["add"][1])
	var times = 1
	if typeof(inner) == TYPE_DICTIONARY and inner.size() == 1 and inner.has("mul") and typeof(inner["mul"]) == TYPE_ARRAY and inner["mul"].size() == 2 and typeof(inner["mul"][1]) in [TYPE_INT, TYPE_FLOAT]:
		times = int(inner["mul"][1])
		inner = inner["mul"][0]
	if typeof(inner) == TYPE_DICTIONARY and inner.size() == 1 and inner.has("count") and Host.COUNT_LABELS.has(str(inner["count"])):
		return ["count", inner, times, plus]
	if typeof(inner) == TYPE_DICTIONARY and inner.has("counter") and inner.size() <= 2 and (inner.size() == 1 or inner.has("scope")):
		return ["counter", inner, times, plus]
	if typeof(inner) == TYPE_DICTIONARY and inner.has("subtype_count") and typeof(inner["subtype_count"]) == TYPE_STRING \
			and inner.size() <= 2 and (inner.size() == 1 or Host.SUBTYPE_PLACES.has(str(inner.get("in", "")))):
		return ["subtype", inner, times, plus]
	return ["advanced", v, 1, 0]

static func value_join(base, times, plus):
	var v = base
	if times != 1:
		v = {"mul": [v, times]}
	if plus != 0:
		v = {"add": [v, plus]}
	return v

func _value_editor(row, d, name, required):
	var parts = value_parts(d.get(name, null))
	var mode = parts[0]
	_labeled_option(row, Host.VALUE_MODES.keys(), Host.VALUE_MODES, mode, func(m):
		if m == mode:
			return
		match m:
			"number":
				d[name] = 1
			"count":
				d[name] = {"count": "allies"}
			"counter":
				d[name] = {"counter": "my_counter"}
			"subtype":
				var subs = host.subtype_ids()
				d[name] = {"subtype_count": subs[0] if not subs.is_empty() else "soldier"}
			"advanced":
				d[name] = {"add": [1, {"count": "allies"}]}
		host.commit()).custom_minimum_size.x = 110
	match mode:
		"number":
			var spin = SpinBox.new()
			spin.min_value = -99
			spin.max_value = 99
			spin.value = int(parts[1]) if d.get(name, null) != null else 0
			spin.value_changed.connect(func(x): d[name] = int(x); host.commit())
			row.add_child(spin)
			if not required and d.get(name, null) != null:
				host._btn(row, "Clear", func(): d.erase(name); host.commit())
			return
		"advanced":
			var edit = LineEdit.new()
			edit.text = JSON.stringify(d[name])
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			edit.tooltip_text = "Examples: {\"count\":\"allies\"}  {\"counter\":\"kills\"}  {\"add\":[1,{\"round\":true}]}  {\"stacks\":\"sunder\"}  {\"spent\":true}"
			var apply = func(t):
				var parsed = JSON.parse_string(t)
				if parsed == null:
					host.note = "That expression is not valid JSON."
					host.show()
					return
				d[name] = ui.db._ints(parsed)
				host.commit()
			edit.text_submitted.connect(apply)
			row.add_child(edit)
			return
	var base = parts[1]
	var write = func(new_base, times, plus): d[name] = value_join(new_base, times, plus); host.commit()
	if mode == "count":
		_labeled_option(row, Host.COUNT_LABELS.keys(), Host.COUNT_LABELS, str(base["count"]), func(c): write.call({"count": c}, parts[2], parts[3]))
	elif mode == "subtype":
		host._option(row, host.subtype_ids(), str(base["subtype_count"]), func(sub):
			var c = base.duplicate()
			c["subtype_count"] = sub
			write.call(c, parts[2], parts[3])).name = "SubtypeCountPick"
		_labeled_option(row, Host.SUBTYPE_PLACES.keys(), Host.SUBTYPE_PLACES, str(base.get("in", "board")), func(place):
			var c = base.duplicate()
			if place == "board":
				c.erase("in")
			else:
				c["in"] = place
			write.call(c, parts[2], parts[3])).name = "SubtypeCountPlace"
	else:
		var edit = LineEdit.new()
		edit.text = str(base["counter"])
		edit.placeholder_text = "counter name"
		edit.custom_minimum_size.x = 110
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var apply = func(t):
			var c = base.duplicate()
			c["counter"] = t.strip_edges()
			if t.strip_edges() != "" and c != base:
				write.call(c, parts[2], parts[3])
		edit.text_submitted.connect(apply)
		edit.focus_exited.connect(func(): apply.call(edit.text))
		row.add_child(edit)
		_labeled_option(row, ["game", "adventure"], {"game": "this battle", "adventure": "whole adventure"}, str(base.get("scope", "game")), func(sc):
			var c = base.duplicate()
			if sc == "game":
				c.erase("scope")
			else:
				c["scope"] = sc
			write.call(c, parts[2], parts[3])).custom_minimum_size.x = 110
	ui._add_label(row, "x", 13, Host.UITheme.DIM)
	var times = SpinBox.new()
	times.min_value = -20
	times.max_value = 20
	times.value = parts[2]
	times.tooltip_text = "times"
	times.value_changed.connect(func(x): write.call(base, int(x), parts[3]))
	row.add_child(times)
	ui._add_label(row, "+", 13, Host.UITheme.DIM)
	var plus = SpinBox.new()
	plus.min_value = -99
	plus.max_value = 99
	plus.value = parts[3]
	plus.tooltip_text = "plus"
	plus.value_changed.connect(func(x): write.call(base, parts[2], int(x)))
	row.add_child(plus)
