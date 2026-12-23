extends RefCounted
# The bounty board (Quests > Bounties): three posters, the one you track, and everything known about it: clues, the
# hunting tools ruled out, its powers and what it pays. Choose a tool, set out, choose a champion. Rules:
# src/progression/bounties.gd; the parts it shares with runs: src/ui/bounty_ui.gd.
const Bounties = preload("res://src/progression/bounties.gd")
const BountyUI = preload("res://src/ui/bounty_ui.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")

var ui
var menus
var tool_id = ""       # the tool chosen for the hunt

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func show():
	ui.screen = "bounties"
	for case_id in Bounties.book(ui.profile)["cases"]:   # the page shows every clue
		Bounties.case_of(ui.profile, case_id)["seen"] = Bounties.clues(ui.profile, case_id)
	var page = menus.hub_page("Quests", "quests", "bounties")
	var missing = Bounties.wins_missing(ui.profile)
	if missing > 0:
		var gate = ui._add_label(page, "The hunters nail their posters up once they have heard of you: win %d more adventure%s." % [missing, "" if missing == 1 else "s"], 16, UITheme.TEXT)
		gate.name = "BountyGate"
		gate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ui.render_count += 1
		return
	var id = Bounties.tracking(ui.profile)
	ui.saves.save(ui.PROFILE, ui.profile)
	var left = Bounties.tools_left(ui.profile, id)
	if not left.has(tool_id):
		tool_id = left[0] if left.size() == 1 else ""
	var upright = menus.upright_pages()
	var cols = VBoxContainer.new() if upright else HBoxContainer.new()
	cols.name = "BountyColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 12 if upright else 18)
	page.add_child(cols)
	_posters(cols, id, upright)
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)
	var scroll = ScrollContainer.new()
	scroll.name = "BountyScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	_banner(box, id, upright)
	var two = VBoxContainer.new() if upright else HBoxContainer.new()
	two.add_theme_constant_override("separation", 14 if upright else 24)
	box.add_child(two)
	_clues(_column(two), id)
	_powers(_column(two), id)
	_foot(right, id, upright)
	ui.render_count += 1
	ui.feature_look("bounties")   # the board explains itself the first time (src/ui/feature_cards.gd)

func _column(parent) -> VBoxContainer:
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.0
	v.add_theme_constant_override("separation", 8)
	parent.add_child(v)
	return v

func _wrapped(box, text, size, tone) -> Label:
	var l = ui._add_label(box, text, size, tone)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

# ---------- the posters ----------
func _posters(cols, tracked, upright):
	var box = HBoxContainer.new() if upright else VBoxContainer.new()
	box.name = "Posters"
	box.add_theme_constant_override("separation", 10)
	cols.add_child(box)
	for id in Bounties.board(ui.profile):
		var p = Poster.new().setup(ui, id, id == tracked)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if upright:
			p.custom_minimum_size = Vector2(0, 150)
		else:
			p.custom_minimum_size = Vector2(250 if UITheme.phone_pages else 300, 110)
			p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		p.pressed.connect(func():
			if not p.on:
				Bounties.track(ui.profile, id)
				tool_id = ""
				ui.sfx("click")
				show())
		box.add_child(p)

class Poster extends Button:
	var on = false
	func setup(ui, id, tracked):
		var m = Bounties.monster(id)
		on = tracked
		name = "Poster_" + str(id)
		text = ""
		tooltip_text = "%s\n%s" % [m["name"], "You follow its tracks: every new adventure has some." if on else "Press to follow its tracks instead. The clues you have stay."]
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		var pic = BountyUI.Portrait.new().setup(BountyUI.art(id), BountyUI.light(ui.profile, id))
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pic.show_behind_parent = true
		add_child(pic)
		var v = VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		v.alignment = BoxContainer.ALIGNMENT_END
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 2)
		add_child(v)
		var top = ui._add_label(v, "TRACKING" if on else "WANTED", 12)
		UITheme.heading(top, 12, BountyUI.GREEN if on else UITheme.DIM, 2, 700)
		var nm = ui._add_label(v, str(m["name"]).to_upper(), 18)
		UITheme.heading(nm, 18, UITheme.GOLD_BRIGHT if on else UITheme.TEXT, 1, 700)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(BountyUI.Pips.new().setup(Bounties.clues(ui.profile, id), Bounties.clue_total(), 14.0))
		return self
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), UITheme.GOLD_BRIGHT if on else Color(1, 1, 1, 0.4 if is_hovered() else 0.1), false, 2.5 if on else 1.0)

# ---------- the one you track ----------
func _banner(box, id, upright):
	var m = Bounties.monster(id)
	var pic = BountyUI.Portrait.new().setup(BountyUI.art(id), BountyUI.light(ui.profile, id))
	pic.name = "BountyBanner"
	pic.foot = 0.75
	pic.custom_minimum_size = Vector2(0, 210 if upright else (170 if UITheme.phone_pages else clampf(ui.size.y * 0.4, 230.0, 440.0)))
	box.add_child(pic)
	var v = VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	v.alignment = BoxContainer.ALIGNMENT_END
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.add_child(v)
	UITheme.heading(ui._add_label(v, str(m["name"]).to_upper(), 34), 34, UITheme.GOLD, 3, 700)
	_wrapped(v, str(m["about"]), 16, UITheme.TEXT)
	var facts = ["Danger %d of 5" % int(m["danger"]), "Seen in " + str(m["regions"][0])]
	var times = Bounties.times_slain(ui.profile, id)
	if times > 0:
		facts.append("Slain %s, back and stronger" % ("once" if times == 1 else "%d times" % times))
	_wrapped(v, "   ".join(PackedStringArray(facts)), 14, UITheme.DIM)

func _clues(box, id):
	var have = Bounties.clues(ui.profile, id)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	UITheme.heading(ui._add_label(head, "WHAT DOES IT FEAR?", 16), 16, UITheme.TEXT, 2, 600)
	head.add_child(BountyUI.Pips.new().setup(have, Bounties.clue_total()))
	var can = Bounties.can_hunt(ui.profile, id)
	BountyUI.tools_row(ui, box, id, 98.0 if not UITheme.phone_pages else (70.0 if UITheme.upright else 60.0), tool_id, _on_tool if can else null)
	var t = Bounties.tool(tool_id)
	var left = Bounties.tools_left(ui.profile, id)
	var say = "It fears one of these six tools. Its tracks show which ones it does not mind."
	if left.size() == 1:
		say = "It fears the %s. %s" % [Bounties.tool_name(left[0]), t.get("effect", "")]
	elif not t.is_empty():
		say = "You take the %s. %s" % [t["name"], t["effect"]]
	elif can:
		say = "Choose the tool to bring. %d are left, and one of them is right." % left.size()
	_wrapped(box, say, 15, UITheme.GOLD_BRIGHT if not t.is_empty() else UITheme.TEXT).name = "ToolSays"
	for n in range(1, have + 1):
		var c = Bounties.clue(ui.profile, id, n)
		for line in c["lines"]:
			_wrapped(box, "\u201c%s\u201d" % line, 14, UITheme.DIM).name = "BoardClue"
	if have < Bounties.clue_total():
		_wrapped(box, "Its tracks are at %d stops of every new adventure, %d in its own land, %s. Finish such a stop to find a clue. Any champion can look." % [
			int(Bounties.numbers()["tracks"]), int(Bounties.numbers()["home_tracks"]), str(Bounties.monster(id)["regions"][0])], 14, BountyUI.GREEN).name = "BoardHow"

func _powers(box, id):
	UITheme.heading(ui._add_label(box, "WHAT CAN IT DO?", 16), 16, UITheme.TEXT, 2, 600)
	var known = Bounties.powers_known(ui.profile, id)
	var hide = str(Bounties.monster(id)["hide"])
	for pid in known:
		var p = ui.db.powers.get(pid, {})
		var row = AdventureFeel.power_row({"id": pid, "name": str(p.get("name", "")), "text": BountyUI.bare(p.get("text", "")),
			"kind": "hide" if pid == hide else "power", "art_file": ArtFolder.find("powers", pid)})
		row.name = "BountyPower"
		box.add_child(row)
	var hidden = Bounties.powers_of(Bounties.monster(id)).size() - known.size()
	if hidden > 0:
		_wrapped(box, "%d more power%s you know nothing about yet. Every clue shows one." % [hidden, "" if hidden == 1 else "s"], 14, UITheme.DIM)
	var t = str(Bounties.monster(id)["trophy"])   # what you keep of it
	UITheme.heading(ui._add_label(box, "ITS TROPHY", 16), 16, UITheme.TEXT, 2, 600)
	var trophy = AdventureFeel.power_row({"id": t, "name": ui.db.relics[t]["name"], "text": ui.db.relics[t]["text"], "kind": "trial", "art_file": ArtFolder.find("relics", t)})
	trophy.name = "BountyTrophy"
	box.add_child(trophy)

# What it pays and the way out, always in sight under the scrolling part.
func _foot(right, id, upright):
	var foot = VBoxContainer.new() if upright else HBoxContainer.new()
	foot.name = "BountyFoot"
	foot.add_theme_constant_override("separation", 8 if upright else 16)
	right.add_child(foot)
	var early = Bounties.early_percent(ui.profile, id)
	var trophy = ui.db.relics.get(Bounties.monster(id)["trophy"], {})
	var pays = "Pays %s and its trophy, %s." % [ui.adventure_ui._bundle_text(Bounties.pay(ui.profile, id)), trophy.get("name", "a relic")]
	if early > 0:
		pays += " That is %d%% more for setting out before every clue is in." % early
	var words = _wrapped(foot, pays, 14, UITheme.TEXT)
	words.name = "BountyPays"
	words.tooltip_text = "%s: %s" % [trophy.get("name", ""), trophy.get("text", "")]
	words.mouse_filter = Control.MOUSE_FILTER_PASS
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var why = why_not()
	var go = UITheme.primary(ui._add_button(foot, "SET OUT" if why == "" else why, _on_set_out))
	go.name = "BountySetOut"
	go.disabled = why != ""
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.custom_minimum_size = Vector2(230, 54)

# Why SET OUT can't be pressed yet, short enough for the button ("" = it can).
func why_not() -> String:
	var id = Bounties.tracking(ui.profile)
	if not Bounties.can_hunt(ui.profile, id):
		var n = int(Bounties.numbers()["hunt_at"]) - Bounties.clues(ui.profile, id)
		return "FIND %d MORE CLUE%s" % [n, "" if n == 1 else "S"]
	if tool_id == "":
		return "CHOOSE A TOOL"
	return "" if ui.saves.load_run(ui.PROFILE) == null else "FINISH YOUR ADVENTURE FIRST"

func _on_tool(id):
	tool_id = "" if tool_id == id and Bounties.tools_left(ui.profile, Bounties.tracking(ui.profile)).size() > 1 else id
	ui.sfx("click")
	show()

func _on_set_out():
	if why_not() != "":
		return
	if Bounties.prepare(ui.profile, Bounties.tracking(ui.profile), tool_id) == "":
		menus.show_adventure_champions("", Bounties.mode_id())
