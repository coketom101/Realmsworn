extends RefCounted
# The Expeditions page (rules: src/progression/expeditions.gd). Three sections:
#  - Missions: who is out (a card each with the time left; a press on one that is back tells its story and pays), the
#    board of missions and, beside it, the chosen one with its party, odds and SEND. A press on a party place opens the
#    list of champions, those who suit the mission best first. A mission opens with the best party already chosen, so
#    choosing a mission and pressing SEND is enough. Upright phones show the board, the mission and the champions one
#    after another;
#  - Stories: every tale brought home, and how many different champions have been out (it pays);
#  - Keepsakes: three small things to find in every place of the world map.
# The world map has a tile for it (world_map.gd), a notice says when someone is back (toasts.gd).
const PairRun = preload("res://src/adventure/pair_run.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const StoryPanel = preload("res://src/ui/story_panel.gd")
const Dark = preload("res://src/progression/encroaching_dark.gd")
const Trips = preload("res://src/progression/expeditions.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const Plate = preload("res://src/ui/plate.gd")
const Medal = preload("res://src/ui/stop_medal.gd")

const GREEN = Color("#8fd6a0")
const OUTCOME_LOOK = {"hard": ["A HARD ROAD", Color("#d08a6a")], "good": ["WELL DONE", Color("#8fd6a0")], "great": ["ONE FOR THE SONGS", Color("#ffd98a")]}
const LOOT_ICONS = {"fragments": "shard", "wild_fragments": "shard", "star_crystals": "star", "nova_crystals": "spark", "gemstones": "gem", "stardust": "spark", "stone": "stone"}
const SECTIONS = [["missions", "Missions"], ["stories", "Stories"], ["keepsakes", "Keepsakes"]]

var ui
var menus
var section = "missions"
var chosen = 0           # the mission shown (its id; 0 = none)
var party = []           # champion ids, the leader first
var picking = -1         # the party place being filled (-1: the board is shown)
var detail_open = false  # upright phones: the mission instead of the board
var back_to = null

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func prog():
	return ui.progression

func open(back = null):
	back_to = back
	picking = -1
	detail_open = false
	show("missions")

# The champions of a run in progress can't be sent away.
func busy() -> Array:
	var r = ui.run if ui.run != null else ui.saves.load_run(ui.PROFILE)
	if r == null:
		return []
	var s = r.state if r is Object else r.get("state", r)
	return PairRun.players(s) if not ["won", "lost"].has(str(s.get("status", ""))) else []

func hub_sections() -> Array:
	var keep = {"id": "stronghold", "title": "Stronghold", "call": func(): menus.show_stronghold(back_to), "name": "StrongholdSection",
		"tip": "Your keep: build its rooms with stone for lasting perks", "badge": Stronghold.ready(ui.profile).size(), "badge_word": "to build"}
	var tips = {"missions": "Who is out, and the missions on the board", "stories": "Every tale your champions brought home", "keepsakes": "Three small things to find in every place"}
	var ready = Trips.waiting(ui.profile, ui.local_now()).size()
	if not ui.feature_open("expeditions"):   # a new player has only the keep at first (src/progression/intro_features.gd)
		return [keep]
	return [keep] + SECTIONS.map(func(e): return {"id": e[0], "title": e[1], "tip": tips[e[0]], "badge": ready if e[0] == "missions" else 0, "call": func(): show(e[0])})

func show(which = ""):
	if which != "":
		if which != section:
			picking = -1
		section = which
	ui.screen = "expeditions"
	ui.feature_look("expeditions")
	var page = menus.hub_page("Expeditions", "expeditions", section, "", back_to if back_to != null else menus.go_play)
	page.add_theme_constant_override("separation", 10)
	match section:
		"missions": _missions(page)
		"stories": _stories(page)
		"keepsakes": _keepsakes(page)
	ui.render_count += 1

func _save():
	ui.saves.save(ui.PROFILE, ui.profile)

# ---------- small parts ----------
func _panel(parent, node_name = "", pad = 12) -> VBoxContainer:
	var p = PanelContainer.new()
	if node_name != "":
		p.name = node_name
	var sb = UITheme.glass(false, 12)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return v

func _scroll(parent, node_name) -> VBoxContainer:
	var s = ScrollContainer.new()
	s.name = node_name
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(s)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	s.add_child(v)
	return v

func _text(parent, text, size = 14, color = UITheme.TEXT) -> Label:
	var l = ui._add_label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _word(parent, text, size = 13, color = UITheme.TEXT) -> Label:
	var l = ui._add_label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

# Currencies (and XP) as an icon with its number each.
func _loot_row(parent, loot, xp = 0, centred = false) -> HFlowContainer:
	var flow = HFlowContainer.new()
	flow.name = "LootRow"
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 4)
	if centred:
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
	parent.add_child(flow)
	var entries = []
	for k in loot:
		var base = str(k).get_slice(":", 0)
		var whose = str(k).substr(10) if base == "fragments" and str(k).contains(":") else ""
		entries.append([LOOT_ICONS.get(base, "gem"), int(loot[k]), (Trips.call_name(ui.db, whose) + "'s fragments") if whose != "" else str(menus.CURRENCY_NAMES.get(base, base)).to_lower()])
	if xp > 0:
		entries.append(["level", xp, "XP each"])
	for e in entries:
		var pair = HBoxContainer.new()
		pair.add_theme_constant_override("separation", 5)
		flow.add_child(pair)
		pair.add_child(StatIcon.make(e[0], 17))
		_word(pair, "%d %s" % [e[1], e[2]], 13, UITheme.TEXT)
	return flow

func picture_of(m) -> String:
	if Trips.kind(m["kind"]).get("dark", false):
		var dark = ArtFolder.find("dark", m["place"])
		if dark != "":
			return dark
	return ui.dark_ui().daylight(m["place"])

static func length_text(m) -> String:
	var len = Trips.length(m["length"])
	return "%s, %d hours" % [len["name"], int(len["hours"])]

# ---------- missions ----------
func _missions(page):
	var why = Trips.why_closed(prog())
	if why != "":
		_text(_panel(page, "ExpeditionsClosed", 20), "Champions you are not playing can go out on missions and bring back loot and stories. " + why, 16)
		return
	var now = ui.local_now()
	var had = ui.profile.has("expeditions")
	var board = Trips.board(ui.db, ui.profile, now)
	if not had:
		_save()
	if Trips.mission(ui.profile, chosen).is_empty():
		_choose(int(board[0]["id"]) if not board.is_empty() else 0)
		detail_open = false
		picking = -1
	_out_row(page, now)
	if menus.upright_pages():
		if picking >= 0:
			_picker(page)
		elif detail_open and chosen != 0:
			_detail(page)
		else:
			_board(page, board, now)
	else:
		var row = HBoxContainer.new()
		row.name = "MissionRow"
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 14)
		page.add_child(row)
		var left = VBoxContainer.new()
		left.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.size_flags_stretch_ratio = 0.9
		row.add_child(left)
		var right = VBoxContainer.new()
		right.size_flags_vertical = Control.SIZE_EXPAND_FILL
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(right)
		if picking >= 0:
			_picker(left)
		else:
			_board(left, board, now)
		if chosen != 0:
			_detail(right)
	page.add_child(Clock.new(self, Trips.waiting(ui.profile, now).size()))

func _choose(id):
	chosen = id
	picking = -1
	var m = Trips.mission(ui.profile, id)
	party = Trips.best_party(prog(), ui.profile, m, busy()) if not m.is_empty() else []

func choose_mission(id):
	_choose(id)
	detail_open = true
	show()

# The expeditions out, then the free places, then the next one to earn.
func _out_row(page, now):
	var row = HBoxContainer.new()
	row.name = "OutRow"
	row.add_theme_constant_override("separation", 10)
	page.add_child(row)
	var away = Trips.state(ui.profile)["away"]
	var h = 92 if UITheme.phone_pages else 104
	var steps = Trips.data()["numbers"]["slots"]
	var many = steps.size() + Stronghold.extra(ui.profile, "expedition_slots")
	for i in range(max(many, away.size())):
		var c = OutCard.new()
		c.name = "Out_%d" % i
		c.custom_minimum_size = Vector2(0, h)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c)
		if i < away.size():
			c.fill(self, away[i])
			c.pressed.connect(tell.bind(away[i]))
		elif i < Trips.slots(ui.profile):
			c.words("FREE", "Send someone out")
			c.disabled = true
		else:
			var more = int(steps[i - (many - steps.size())]) - int(Trips.state(ui.profile)["done"])
			c.words("LOCKED", "%d more expedition%s" % [more, "" if more == 1 else "s"])
			c.disabled = true

func _board(parent, board, now):
	var v = _scroll(parent, "BoardScroll")
	if board.is_empty():
		_text(v, "No missions right now.", 15, UITheme.DIM)
	for m in board:
		var t = ArtTile.new()
		t.name = "Mission_%d" % int(m["id"])
		t.custom_minimum_size = Vector2(0, 96)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.selected = int(m["id"]) == chosen and not menus.upright_pages()
		var size = int(Trips.length(m["length"])["size"])
		if Trips.kind(m["kind"]).get("dark", false):
			t.tag = "HELD BY THE DARK"
			t.tag_color = Color("#b48cff")
		t.setup(str(m["title"]).to_upper(), ["%s  ·  %s  ·  %s" % [Dark.place_name(m["place"]), length_text(m), "alone" if size == 1 else "up to %d" % size]], picture_of(m))
		t.tooltip_text = Trips.hook(m)
		t.pressed.connect(choose_mission.bind(int(m["id"])))
		v.add_child(t)
	var hours = Trips.num("board_hours") * Trips.HOUR
	_text(v, "New missions in %s. Every adventure you finish brings everyone %d hours nearer home." % [Trips.time_text(hours - int(now) % hours), Trips.hurry(ui.profile)], 13, UITheme.DIM)

func _detail(parent):
	var m = Trips.mission(ui.profile, chosen)
	var box = _panel(parent, "MissionPanel", 0)
	box.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.get_parent().clip_contents = true
	var v = _scroll(box, "MissionScroll")
	var pic = TripPicture.new()
	pic.art_file = picture_of(m)
	pic.title = str(m["title"])
	pic.line = "%s  ·  %s" % [Dark.place_name(m["place"]), length_text(m)]
	pic.custom_minimum_size = Vector2(0, (150 if UITheme.upright else 84) if UITheme.phone_pages else 150)
	v.add_child(pic)
	var pad = MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(pad)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	pad.add_child(col)
	_text(col, Trips.hook(m), 14, UITheme.TEXT).name = "MissionHook"
	_wishes(col, m)
	_party(col, m)
	var bar = OddsBar.new()
	bar.name = "Odds"
	bar.odds = Trips.odds(prog(), m, party)
	bar.custom_minimum_size = Vector2(0, 42)
	col.add_child(bar)
	_loot_row(col, Trips.loot(m), Trips.xp(m))
	var left = Trips.missing(ui.profile, m["place"]).size()
	var hints = []
	if left > 0:
		hints.append("%d keepsake%s still to find in %s" % [left, "" if left == 1 else "s", Trips.say_place(m["place"])])
	if Trips.kind(m["kind"]).get("relic", false):
		hints.append("there may be a relic")
	if Trips.kind(m["kind"])["loot"].has("star") and m["length"] != "short":
		hints.append("a star crystal if it goes very well")
	if Trips.kind(m["kind"]).get("dark", false):
		hints.append("a lamp that burns there counts as one win against the Dark (the last one has to be yours)")
	if not hints.is_empty():
		var h = "; ".join(PackedStringArray(hints)) + "."
		_text(col, h[0].to_upper() + h.substr(1), 13, UITheme.DIM)
	# the way on stays under the scrolling part
	var foot = MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		foot.add_theme_constant_override("margin_" + side, 12)
	box.add_child(foot)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	foot.add_child(row)
	if menus.upright_pages():
		var b = ui._add_button(row, "BOARD", func():
			detail_open = false
			show())
		b.name = "MissionBack"
		b.custom_minimum_size = Vector2(130, 54)
	var why = Trips.why_not(prog(), ui.profile, chosen, party, busy())
	var go = UITheme.primary(ui._add_button(row, "SEND THEM OUT" if party.size() > 1 else "SEND", send))
	go.name = "SendExpedition"
	go.custom_minimum_size = Vector2(0, 54 if UITheme.touch else 48)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.disabled = why != ""
	go.tooltip_text = why
	if why != "" and not party.is_empty():
		go.text = "EVERYONE IS OUT" if Trips.state(ui.profile)["away"].size() >= Trips.slots(ui.profile) else go.text

# What the mission asks for, each with a tick when somebody in the party brings it.
func _wishes(col, m):
	var flow = HFlowContainer.new()
	flow.name = "Wishes"
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	col.add_child(flow)
	_word(flow, "Looks for", 13, UITheme.DIM)
	for w in m["wants"]:
		_wish(flow, Trips.want_text(w), party.any(func(c): return Trips.meets(ui.db, c, w)), Trips.want_hint(w))
	_wish(flow, "Knows " + Trips.say_place(m["place"]), party.any(func(c): return Trips.is_local(ui.db, c, m["place"])), "A champion from there")

func _wish(flow, text, met, tip):
	var p = PanelContainer.new()
	var c = GREEN if met else UITheme.DIM
	var sb = UITheme.box(Color(c, 0.14 if met else 0.05), Color(c, 0.6 if met else 0.3), 1, 12)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	p.tooltip_text = tip
	flow.add_child(p)
	_word(p, ("✓ " if met else "") + text, 13, c.lightened(0.2) if met else UITheme.TEXT)

func _portrait(id, size) -> Button:
	var c = ui.db.champions[id]
	var w = ChampionPortrait.new().setup(Trips.call_name(ui.db, id), ui.db.art_file(c["card"]), prog().level(id), prog().stars(id), false).with_region(str(c.get("region", "")))
	menus.prestige_portrait(w, id)
	w.set_meta("zoom_card", c["card"])
	w.custom_minimum_size = size
	return w

func _party(col, m):
	var row = HBoxContainer.new()
	row.name = "Party"
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var size = Vector2(92, 128)
	for i in range(int(Trips.length(m["length"])["size"])):
		var w
		if i < party.size():
			w = _portrait(party[i], size)
			w.tooltip_text = ui.db.champions[party[i]]["name"] + "\nPress to choose someone else"
		else:
			w = ui._add_button(row, "+", func(): pass)
			row.remove_child(w)
			w.custom_minimum_size = size
			w.tooltip_text = "Choose a champion"
		w.name = "Party_%d" % i
		w.pressed.connect(pick_for.bind(i))
		row.add_child(w)
	var side = VBoxContainer.new()
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 6)
	row.add_child(side)
	_text(side, "Press a champion to swap." if not party.is_empty() else "Nobody is free. Everyone is out or on an adventure.", 13, UITheme.DIM)
	var best = ui._add_button(side, "BEST PARTY", func():
		party = Trips.best_party(prog(), ui.profile, m, busy())
		picking = -1
		show())
	best.name = "BestParty"
	best.set_meta("chip", true)
	best.tooltip_text = "The champions at home who suit this mission best"

func pick_for(i):
	picking = i if picking != i else -1
	show()

# ---------- who goes ----------
func _picker(parent):
	var m = Trips.mission(ui.profile, chosen)
	var v = _panel(parent, "PickPanel", 10)
	v.get_parent().size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top = HBoxContainer.new()
	v.add_child(top)
	var h = _word(top, "WHO GOES?", 15)
	UITheme.heading(h, 15, UITheme.GOLD_BRIGHT, 2, 700)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if picking < party.size() and party.size() > 1:
		var out = ui._add_button(top, "NOBODY HERE", func():
			party.remove_at(picking)
			picking = -1
			show())
		out.name = "PickNobody"
		out.set_meta("chip", true)
	var done = ui._add_button(top, "BACK", func():
		picking = -1
		show())
	done.name = "PickDone"
	done.set_meta("chip", true)
	done.set_meta("back", true)
	var home = Trips.at_home(prog(), ui.profile, busy())
	var worth = {}
	for id in home:
		worth[id] = Trips.fit(prog(), m, [id])
	home.sort_custom(func(a, b): return worth[a] > worth[b] if worth[a] != worth[b] else str(a) < str(b))
	var scroll = ScrollContainer.new()
	scroll.name = "PickScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid = HFlowContainer.new()
	grid.name = "PickGrid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var count = [null]
	var refill = func():
		if not is_instance_valid(grid):
			return
		for k in grid.get_children():
			grid.remove_child(k)
			k.queue_free()
		var ids = menus.shown_champions(home)
		if count[0] != null:
			count[0].text = "%d of %d at home" % [ids.size(), home.size()]
		for id in ids:
			LazyList.slot(grid, Vector2(104, 166), _pick_card.bind(id, m))
	count[0] = menus._champion_filter_bar(v, home, refill, UITheme.phone_pages)
	v.add_child(scroll)
	scroll.add_child(grid)
	refill.call()

func _pick_card(slot, id, m):
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	var w = _portrait(id, Vector2(104, 142))
	w.name = "Pick_" + str(id).replace(":", "_")
	w.pressed.connect(pick.bind(id))
	holder.add_child(w)
	var met = m["wants"].filter(func(x): return Trips.meets(ui.db, id, x)).map(func(x): return Trips.want_text(x))
	if Trips.is_local(ui.db, id, m["place"]):
		met.append("Local")
	w.tooltip_text = "%s\n%s" % [ui.db.champions[id]["name"], ("Brings: " + ", ".join(PackedStringArray(met))) if not met.is_empty() else "Nothing this mission looks for"]
	if party.has(id):
		w.modulate = Color(0.55, 0.55, 0.65)
	var l = _word(holder, ("✓".repeat(met.size()) + (" GOING" if party.has(id) else "")) if not met.is_empty() or party.has(id) else "", 13, GREEN)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# Puts a champion in the open party place (someone already in the party changes places with it).
func pick(id):
	var at = party.find(id)
	if picking >= party.size():
		if at < 0:
			party.append(id)
	elif at >= 0:
		party[at] = party[picking]
		party[picking] = id
	else:
		party[picking] = id
	picking = -1
	ui.sfx("click")
	show()

func send():
	if not Trips.send(prog(), ui.profile, chosen, party, ui.local_now(), busy()):
		ui.sfx("refuse")
		return
	_save()
	ui.sfx("rise")
	chosen = 0
	detail_open = false
	show()

# ---------- someone is back ----------
func tell(a):
	var now = ui.local_now()
	if Trips.seconds_left(a, now) > 0:
		ui.message = "%s: %s to go." % [_names(a["party"]), Trips.time_text(Trips.seconds_left(a, now))]
		show()
		return
	var r = Trips.collect(prog(), ui.profile, a, now)
	if r.is_empty():
		return
	ui.goals.record_event({"expeditions_home": 1}, ui.local_now())
	_save()
	show()
	_report(r)

func _names(ids) -> String:
	return ui.dark_ui().list_text(ids.map(func(c): return Trips.call_name(ui.db, c)))

func _report(r):
	var look = OUTCOME_LOOK[r["outcome"]]
	var pic = TripPicture.new()
	pic.name = "TripPicture"
	pic.art_file = picture_of(r)
	pic.title = look[0]
	pic.color = look[1]
	pic.line = "%s, %s" % [r["title"], Dark.place_name(r["place"])]
	pic.faces = r["party"].map(func(c): return ui.db.art_file(ui.db.champions[c]["card"]) if ui.db.champions.has(c) else "")
	var panel = StoryPanel.open(ui, "TripStory", look[1], pic, 0.21 if UITheme.phone_pages and not UITheme.upright else 0.0)
	var v = panel["body"]
	StoryPanel.line(ui, v, r["text"], 17, Color("#e8e4f4")).name = "TripText"
	if r["keepsake"] != "":
		_found(v, r)
	_loot_row(v, r["loot"], r["xp"], true)
	var notes = []
	for c in r["levels"]:
		if not r["levels"][c].is_empty():
			notes.append("%s reached level %d." % [Trips.call_name(ui.db, c), int(r["levels"][c].back())])
	if r["relic"] != "":
		notes.append("They found a relic: %s." % ui.db.relics[r["relic"]]["name"])
	if r["set"]:
		notes.append("All three keepsakes of %s: a bonus of its own." % Trips.say_place(r["place"]))
	if r["light"] > 0:
		notes.append("The lamp counts against the Dark: %d of %d." % [r["light"], Dark.num("wins_to_free")])
	for n in r["milestones"]:
		notes.append("%d different champions have been out now: a bonus for that too." % n)
	if not notes.is_empty():
		StoryPanel.line(ui, v, " ".join(PackedStringArray(notes)), 14, look[1]).name = "TripNotes"
	var next = UITheme.primary(ui._add_button(panel["row"], "WELCOME HOME", panel["close"]))
	next.name = "TripClose"
	next.set_meta("back", true)
	next.custom_minimum_size = Vector2(220, 52 if UITheme.touch else 46)
	ui.sfx("defeat" if r["outcome"] == "hard" else "victory" if r["outcome"] == "great" else "reward")

func _found(v, r):
	var k = Trips.keepsake(r["place"], r["keepsake"])
	var row = HBoxContainer.new()
	row.name = "TripKeepsake"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	row.add_child(_keepsake_pic(r["place"], r["keepsake"], 72 if UITheme.phone_pages else 84))
	var words = VBoxContainer.new()
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	UITheme.caption(_word(words, "KEEPSAKE", 12))
	UITheme.heading(_word(words, str(k.get("name", "")), 17), 17, UITheme.GOLD_BRIGHT, 1, 700)
	_word(words, str(k.get("text", "")), 13, UITheme.DIM)

# ---------- stories ----------
func _stories(page):
	var s = Trips.state(ui.profile)
	var v = _scroll(page, "StoriesScroll")
	var seen = s.get("seen", {}).size()
	var head = _panel(v, "Travellers")
	var row = HBoxContainer.new()
	head.add_child(row)
	UITheme.heading(_word(row, "%d OF %d CHAMPIONS HAVE BEEN OUT" % [seen, ui.db.champions.size()], 15), 15, UITheme.GOLD_BRIGHT, 2, 700)
	var next = Trips.next_milestone(ui.profile)
	if not next.is_empty():
		var bar = ProgressBar.new()
		bar.max_value = int(next[0])
		bar.value = seen
		bar.show_percentage = false
		bar.custom_minimum_size.y = 8
		head.add_child(bar)
		var r2 = HBoxContainer.new()
		r2.add_theme_constant_override("separation", 12)
		head.add_child(r2)
		_word(r2, "At %d:" % int(next[0]), 13, UITheme.DIM)
		_loot_row(r2, next[1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if s.get("journal", []).is_empty():
		_text(v, "No stories yet. Send someone out, and they will come back with one.", 15, UITheme.DIM)
	for e in s.get("journal", []):
		_story_row(v, e)

func _story_row(v, e):
	var box = _panel(v, "", 10)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	var pic = TripPicture.new()
	pic.art_file = picture_of(e)
	pic.faces = e["party"].map(func(c): return ui.db.art_file(ui.db.champions[c]["card"]) if ui.db.champions.has(c) else "")
	pic.custom_minimum_size = Vector2(150 if UITheme.upright else 210, 104)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pic)
	var words = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	row.add_child(words)
	var look = OUTCOME_LOOK[e["outcome"]]
	UITheme.heading(_text(words, str(e["title"]), 16), 16, look[1].lightened(0.2), 1, 700)
	_text(words, "%s, %s" % [_names(e["party"]), Dark.place_name(e["place"])], 12, UITheme.DIM)
	_text(words, e["text"], 14)
	_loot_row(words, e["loot"])

# ---------- keepsakes ----------
func _keepsake_pic(place, key, side) -> Control:
	var list = Trips.data()["keepsakes"].get(place, [])
	var p = Keepsake.new()
	p.art_file = ArtFolder.find("keepsakes", place)
	for i in range(list.size()):
		if list[i]["key"] == key:
			p.at = i
	p.custom_minimum_size = Vector2(side, side)
	return p

func _keepsakes(page):
	var v = _scroll(page, "KeepsakesScroll")
	var have = Trips.state(ui.profile).get("keepsakes", {})
	var places = Trips.places(ui.db)
	for p in have:   # found in a pack that is off now: still yours
		if not places.has(p):
			places.append(p)
	_text(v, "Champions sometimes bring a small thing home from an expedition, and always when it goes very well. Three things are hidden in every place, and all three pay a bonus. Found: %d of %d." % [Trips.keepsake_count(ui.profile), places.size() * 3], 14, UITheme.DIM)
	var grid = GridContainer.new()
	grid.name = "KeepsakeGrid"
	grid.columns = max(1, int(floor((menus.page_w() - 16.0) / 350.0)))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	for p in places:
		var found = have.get(p, [])
		var shelf = Shelf.new()
		shelf.name = "Keepsakes_" + str(p)
		shelf.setup(Dark.place_name(p), found.size(), ui.dark_ui().daylight(p))
		grid.add_child(shelf)
		for k in Trips.data()["keepsakes"][p]:
			var got = found.has(k["key"])
			var pic = _keepsake_pic(p, k["key"], 96)
			pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pic.found = got
			pic.name = "Keepsake_" + str(k["key"])
			pic.tooltip_text = "%s\n%s" % [k["name"], k["text"]] if got else "Not found yet"
			if got:
				pic.pressed.connect(look_at.bind(p, k["key"]))
			shelf.row.add_child(pic)

func look_at(place, key):
	var k = Trips.keepsake(place, key)
	var pic = _keepsake_pic(place, key, 200)
	pic.found = true
	pic.disabled = true
	var panel = StoryPanel.open(ui, "KeepsakeStory", UITheme.GOLD, pic)
	UITheme.heading(StoryPanel.line(ui, panel["body"], str(k["name"]), 22, UITheme.GOLD_BRIGHT), 22, UITheme.GOLD_BRIGHT, 2, 700)
	StoryPanel.line(ui, panel["body"], str(k["text"]), 16, Color("#e8e4f4"))
	StoryPanel.line(ui, panel["body"], "From " + Dark.place_name(place), 13, UITheme.DIM)
	var b = ui._add_button(panel["row"], "CLOSE", panel["close"])
	b.name = "KeepsakeClose"
	b.set_meta("back", true)
	b.custom_minimum_size = Vector2(180, 50 if UITheme.touch else 44)

# ---------- drawn parts ----------
# Shared by the drawn parts below (a script's inner classes can't call its own static functions).
class Kit:
	static func font(weight = 600, spacing = 0):
		var f = UITheme.ui_font(weight, spacing)
		return f if f != null else ThemeDB.fallback_font

	# A picture that covers a box, from a little above its middle.
	static func cover(on: Control, tex, box: Rect2, shade = Color.WHITE):
		var ts = tex.get_size()
		var k = max(box.size.x / ts.x, box.size.y / ts.y)
		var src = box.size / k
		on.draw_texture_rect_region(tex, box, Rect2((ts - src) * Vector2(0.5, 0.4), src), shade)

	# Round faces in a row; returns where the next one would start.
	static func faces(on: Control, files: Array, at: Vector2, r: float, rim: Color):
		for i in range(files.size() - 1, -1, -1):   # the leader on top
			var c = at + Vector2(r + i * r * 1.45, r)
			on.draw_circle(c, r + 2.5, Color("#070a1a"))
			var tex = CardWidget.texture_for(on, files[i], 224) if str(files[i]) != "" else null
			if tex != null:
				var src = ChampionPortrait.face_rect(tex.get_size(), Vector2.ONE)
				var pts = PackedVector2Array()
				var uvs = PackedVector2Array()
				for k in range(32):
					var d = Vector2.from_angle(TAU * k / 32.0)
					pts.append(c + d * r)
					uvs.append((src.position + src.size * (d * 0.5 + Vector2(0.5, 0.5))) / tex.get_size())
				on.draw_colored_polygon(pts, Color.WHITE, uvs, tex)
			on.draw_arc(c, r, 0, TAU, 40, rim, 2.0, true)

# A place's painting with the party's faces, a title and a line over its foot.
class TripPicture extends Control:
	var art_file = ""
	var title = ""
	var line = ""
	var faces = []
	var color = Color("#f3d48a")
	func _init():
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0f26"))
		var tex = CardWidget.texture_for(self, art_file, size.x)
		if tex != null:
			Kit.cover(self, tex, Rect2(Vector2.ZERO, size))
		if title == "" and faces.is_empty():
			return
		var veil = Color(0.03, 0.04, 0.10, 0.93)
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.3), Vector2(size.x, size.y * 0.3), size, Vector2(0, size.y)]),
			PackedColorArray([Color(veil, 0.0), Color(veil, 0.0), veil, veil]))
		var r = clampf(size.y * 0.21, 20.0, 40.0)
		var wide = r * 2 + r * 1.45 * (faces.size() - 1)
		if title == "":
			Kit.faces(self, faces, Vector2(10, size.y - r * 2 - 10), r, UITheme.GOLD)
			return
		var font = UITheme.display(700, 2)
		if font == null:
			font = ThemeDB.fallback_font
		var fs = UITheme.fs(24)
		while fs > 13 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 36:
			fs -= 1
		var body = UITheme.fs(13)
		var y = size.y - 14.0
		draw_string(Kit.font(500), Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, body, Color(0.86, 0.88, 0.96))
		y -= body + 9.0
		draw_string_outline(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 5, Color(0, 0, 0, 0.7))
		draw_string(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, color)
		if not faces.is_empty():
			Kit.faces(self, faces, Vector2((size.x - wide) / 2.0, y - fs - r * 2 - 8.0), r, color)

# One expedition that is out: the place, the party, how far along it is. Or an empty or locked place.
class OutCard extends Button:
	var host = null
	var trip = {}
	var art_file = ""
	var faces = []
	var head = ""
	var line = ""
	func _init():
		flat = true
		focus_mode = Control.FOCUS_NONE
		clip_contents = true
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func words(h, l):
		head = h
		line = l
	func fill(screen, a):
		host = screen
		trip = a
		art_file = host.picture_of(a["mission"])
		faces = a["party"].map(func(c): return host.ui.db.art_file(host.ui.db.champions[c]["card"]) if host.ui.db.champions.has(c) else "")
		head = str(a["mission"]["title"])
		tooltip_text = "%s\n%s, %s" % [head, host._names(a["party"]), Dark.place_name(a["mission"]["place"])]
	func _draw():
		var box = StyleBoxFlat.new()
		box.set_corner_radius_all(10)
		box.corner_detail = 1
		box.bg_color = Color(0.03, 0.04, 0.10, 0.6)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var font = Kit.font(600, 1)
		var small = UITheme.fs(13)
		if trip.is_empty():
			draw_string(font, Vector2(0, size.y * 0.5 - 2), head, HORIZONTAL_ALIGNMENT_CENTER, size.x, UITheme.fs(14), UITheme.TEXT if head == "FREE" else UITheme.FAINT)
			draw_string(Kit.font(500), Vector2(6, size.y * 0.5 + small + 5), line, HORIZONTAL_ALIGNMENT_CENTER, size.x - 12, small, UITheme.DIM)
			_rim(Color(1, 1, 1, 0.14), 1)
			return
		var left = Trips.seconds_left(trip, host.ui.local_now())
		var back = left == 0
		var tex = CardWidget.texture_for(self, art_file, size.x)
		if tex != null:
			Kit.cover(self, tex, Rect2(Vector2.ZERO, size).grow(-1), Color.WHITE if back else Color(0.62, 0.62, 0.72))
		var veil = Color(0.02, 0.03, 0.09, 0.95)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([Color(veil, 0.25), Color(veil, 0.25), veil, veil]))
		var r = 19.0 if size.x > 230 else 16.0
		Kit.faces(self, faces, Vector2(9, 8), r, UITheme.GOLD if back else Color(0.7, 0.75, 0.9))
		draw_string(font, Vector2(10, size.y - 18 - small), head, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, UITheme.fs(14), UITheme.TEXT)
		var whole = float(Trips.length(trip["mission"]["length"])["hours"]) * Trips.HOUR
		var part = clampf(1.0 - left / whole, 0.0, 1.0)
		draw_string(Kit.font(600), Vector2(10, size.y - 13), "BACK: HEAR THE STORY" if back else Trips.time_text(left) + " to go", HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, small, UITheme.GOLD_BRIGHT if back else UITheme.DIM)
		draw_rect(Rect2(0, size.y - 5, size.x, 5), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(0, size.y - 5, size.x * part, 5), UITheme.GOLD if back else Color("#7fa8e8"))
		_rim(UITheme.GOLD_BRIGHT if back or is_hovered() else Color(1, 1, 1, 0.2), 2 if back else 1)
	func _rim(c, w):
		var s = StyleBoxFlat.new()
		s.draw_center = false
		s.set_corner_radius_all(10)
		s.corner_detail = 1
		s.set_border_width_all(w)
		s.border_color = c
		draw_style_box(s, Rect2(Vector2.ZERO, size))

# How the mission may go: three parts of a bar with their chance under them.
class OddsBar extends Control:
	var odds = {}
	func _init():
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "A hard road brings half the loot, a great one half as much again and a keepsake. Nobody ever gets hurt."
	func _draw():
		var x = 0.0
		var fs = UITheme.fs(13)
		var names = {"hard": "Hard", "good": "Good", "great": "Great"}
		var words = []
		for k in ["hard", "good", "great"]:
			var w = size.x * int(odds.get(k, 0)) / 100.0
			if w >= 1.0:
				draw_rect(Rect2(x, 2, max(1.0, w - 2), 10), OUTCOME_LOOK[k][1])
			x += w
			words.append(k)
		var third = size.x / 3.0
		for i in range(3):
			var k = words[i]
			var align = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][i]
			draw_string(Kit.font(600), Vector2(third * i, 18 + fs), "%s %d%%" % [names[k], int(odds.get(k, 0))], align, third, fs, OUTCOME_LOOK[k][1].lightened(0.15))

# A place and what was found there: its painting, dim until all three are home, its name over the three medals.
class Shelf extends PanelContainer:
	const HIGH = 176.0
	const RIM = Color(0.75, 0.8, 0.95, 0.30)
	const CORNER = Color(0.92, 0.86, 0.68, 0.75)
	var title = ""
	var found = 0
	var art_file = ""
	var row = HBoxContainer.new()
	func setup(t, n, file):
		title = t
		found = n
		art_file = file
		var pad = StyleBoxEmpty.new()
		pad.set_content_margin_all(12)
		pad.content_margin_top = 58
		add_theme_stylebox_override("panel", pad)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size.y = HIGH
		row.add_theme_constant_override("separation", 6)
		add_child(row)
		resized.connect(queue_redraw)
	func _draw():
		var full = found >= 3
		var shape = Plate.ring(size, ArtTile.CUT, 0.0)
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex != null:
			var ts = tex.get_size()
			var k = max(size.x / ts.x, size.y / ts.y)
			ArtTile.paint(self, shape, tex, Vector2((ts.x - size.x / k) * 0.5, (ts.y - size.y / k) * 0.3), k, Color.WHITE if full else Color(0.60, 0.62, 0.74) if found > 0 else Color(0.36, 0.38, 0.50))
		else:
			draw_colored_polygon(shape, Color("#0c1230"))
		ArtTile.shade(self, size, 0.0, Color(ArtTile.DARK, 0.88), ArtTile.CUT)
		var font = UITheme.display(700, 1)
		if font == null:
			font = ThemeDB.fallback_font
		var small = UITheme.fs(13)
		var tail = "%d OF 3" % found
		var wide = Kit.font(700, 1).get_string_size(tail, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		var fs = UITheme.fs(18)
		while fs > 12 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - wide - 46:
			fs -= 1
		var gold = UITheme.GOLD_BRIGHT if full else UITheme.TEXT
		draw_string_outline(font, Vector2(16, 35), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.75))
		draw_string(font, Vector2(16, 35), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gold)
		draw_string_outline(Kit.font(700, 1), Vector2(size.x - wide - 16, 34), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, small, 5, Color(0, 0, 0, 0.75))
		draw_string(Kit.font(700, 1), Vector2(size.x - wide - 16, 34), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, small, UITheme.GOLD if found > 0 else UITheme.DIM)
		ArtTile.metal(self, Plate.ring(size, ArtTile.CUT, 0.75), false, Color(UITheme.GOLD, 0.7) if full else RIM, UITheme.GOLD_BRIGHT if full else CORNER)

# One of a place's three keepsakes, from its strip of pictures, as a medal; not found yet: an empty one with a mark.
class Keepsake extends Button:
	var art_file = ""
	var at = 0
	var found = true
	func _init():
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func _draw():
		var r = min(size.x, size.y) / 2.0 - 3.0
		var c = size / 2.0
		var lit = found and is_hovered()
		var band = max(4.0, r * 0.11)
		Medal.draw(self, c, r, band, (UITheme.GOLD_BRIGHT if lit else UITheme.GOLD) if found else Color("#5c6788"), Color("#0b1230"))
		var tex = CardWidget.texture_for(self, art_file, 700) if found else null
		if tex != null:
			var cell = Vector2(tex.get_width() / 3.0, tex.get_height())
			var inside = r - band - 1.6
			var pts = PackedVector2Array(Medal.round_pts(Vector2.ZERO, 1.0, 40))
			var uvs = PackedVector2Array()
			for i in range(pts.size()):   # the corners of the picture are only its ground
				uvs.append((Vector2(cell.x * at, 0) + cell * (pts[i] * 0.47 + Vector2(0.5, 0.5))) / tex.get_size())
				pts[i] = c + pts[i] * inside
			draw_colored_polygon(pts, Color(1.12, 1.12, 1.12) if lit else Color.WHITE, uvs, tex)
		elif not found:
			var fs = int(r * 0.9)
			var font = UITheme.display(700, 0)
			if font == null:
				font = ThemeDB.fallback_font
			draw_string(font, Vector2(0, c.y + fs * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(0.62, 0.68, 0.86, 0.6))

# Keeps the times on the page true, and draws the page again when someone comes back while it is open.
class Clock extends Node:
	var host
	var known = 0
	var wait = 0.0
	func _init(screen, back_now):
		host = screen
		known = back_now
	func _process(delta):
		wait += delta
		if wait < 5.0:
			return
		wait = 0.0
		var ui = host.ui
		if Trips.waiting(ui.profile, ui.local_now()).size() != known and host.picking < 0 and ui.screen_root.find_child("TripStory", true, false) == null:
			host.show()
			return
		for c in ui.screen_root.find_child("OutRow", true, false).get_children():
			c.queue_redraw()
