extends RefCounted
# "Surprise me" on screen (rules: src/progression/surprise.gd): three cards turn over one after the other, the champion,
# its star set and the adventure; SET OUT plays them with the bonus, PICK AGAIN deals three new ones. The star set is
# for this run only: the champion keeps the set you chose for it.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
const ChampionFilters = preload("res://src/content/champion_filters.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const StarSetGuide = preload("res://src/content/star_set_guide.gd")
const Surprise = preload("res://src/progression/surprise.gd")
const Rng = preload("res://src/engine/rng.gd")

const NODE = "SurprisePanel"
const BACK = Color("#33245e")   # a card still face down
const TURN = 0.13               # half a card's turn
const GAP = 0.24                # between one card and the next

var ui
var rng
var choice = {}
var shade = null
var tiles = []      # champion, star set, adventure
var words = null    # how the star set plays
var motion = null

func _init(main_ui):
	ui = main_ui
	rng = Rng.new(int(Time.get_unix_time_from_system()) ^ Time.get_ticks_usec())

func db():
	return ui.db

func prog():
	return ui.progression

func open():
	if ui.run_in_progress_stop():
		return
	close()
	shade = ColorRect.new()
	shade.name = NODE
	shade.color = Color(0.0, 0.0, 0.02, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 60
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # over the screen's edge margins too, as ConfirmPanel
		shade.set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	ui.screen_root.add_child(shade)
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close())
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.name = "SurpriseBox"
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var sb = ConfirmPanel.modal_box()
	sb.set_content_margin_all(18 if phone else 26)
	box.add_theme_stylebox_override("panel", sb)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10 if phone else 14)
	box.add_child(v)
	var h = ui._add_label(v, "SURPRISE ME", 22)
	UITheme.heading(h, 22, UITheme.GOLD, 4, 700)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# champion and star set side by side; the adventure beside them, or under them on an upright phone
	var row = HBoxContainer.new()
	row.name = "SurpriseCards"
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var tall = 230.0 if upright else (270.0 if phone else 330.0)
	var wide = 246.0 if upright else 250.0
	tiles = []
	for what in [["Champion", wide, tall], ["Star set", wide, tall], ["Adventure", wide * 2 + 12 if upright else wide, 190.0 if upright else tall]]:
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		(v if upright and what[0] == "Adventure" else row).add_child(col)
		var cap = UITheme.caption(ui._add_label(col, what[0].to_upper(), 12))
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var t = ArtTile.new()
		t.name = "Surprise" + what[0].replace(" ", "")
		t.custom_minimum_size = Vector2(what[1], what[2])
		t.setup("?")
		t.tint = BACK
		t.tooltip_text = ""
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(t)
		tiles.append(t)
	words = ui._add_label(v, "", 14, UITheme.TEXT)
	words.name = "SurpriseWords"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = 2
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	words.custom_minimum_size = Vector2(wide * 2 + 12 if upright else wide * 3 + 24, 46)   # two lines, so nothing moves on a new pick
	var bonus = ui._add_label(v, "Play it and get " + Surprise.pay_text(Surprise.pay(prog().economy())) + ".", 14, UITheme.GOLD_BRIGHT)
	bonus.name = "SurpriseBonus"
	bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var foot = HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 12)
	v.add_child(foot)
	var high = 52 if phone else 46
	var no = ui._add_button(foot, "Close", close)
	no.name = "SurpriseClose"
	no.set_meta("back", true)
	no.custom_minimum_size = Vector2(120, high)
	var again = ui._add_button(foot, "Pick again", deal)
	again.name = "SurpriseAgain"
	again.custom_minimum_size = Vector2(150, high)
	var go = UITheme.primary(ui._add_button(foot, "SET OUT", start))
	go.name = "SurpriseGo"
	go.custom_minimum_size = Vector2(190, high)
	deal()

func close():
	if motion != null and motion.is_valid():
		motion.kill()
	if is_open():
		shade.visible = false
		shade.queue_free()
	shade = null

func is_open() -> bool:
	return shade != null and is_instance_valid(shade) and shade.visible

# Three new cards.
func deal():
	var next = Surprise.pick(db(), prog(), rng, choice)
	if next.is_empty():
		close()
		return
	choice = next
	if motion != null and motion.is_valid():
		motion.kill()
	var faces = faces_of(choice)
	words.text = ""
	if not shade.is_inside_tree() or UITheme.reduced_motion or ui.effects_level() == "off":
		for i in range(3):
			_show(i, faces[i])
		return
	motion = shade.create_tween()
	for i in range(3):
		var t = tiles[i]
		t.pivot_offset = t.custom_minimum_size / 2.0
		t.scale = Vector2.ONE
		_face(t, {"title": "?", "lines": [], "art": "", "stars": 0, "of": 0})
		motion.tween_interval(GAP)
		motion.tween_property(t, "scale:x", 0.02, TURN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		motion.tween_callback(func():
			ui.sfx("flip")
			_show(i, faces[i]))
		motion.tween_property(t, "scale:x", 1.0, TURN).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _show(i, f):
	_face(tiles[i], f)
	if i == 1:
		words.text = f["words"]

func _face(t, f):
	t.title = f["title"]
	t.lines = f["lines"]
	t.art_file = f["art"]
	t.stars = f["stars"]
	t.star_total = f["of"]
	t.queue_redraw()

# What the three cards show: [{title, lines, art, stars, of, words}].
func faces_of(c: Dictionary) -> Array:
	var champ = db().champions[c["champion"]]
	var region = str(champ.get("region", ""))
	var kind = ChampionFilters.label_of(ChampionFilters.playstyle(db(), c["champion"]))
	var adv = db().adventures[c["adventure"]]
	var diff = int(adv.get("difficulty", 1))
	var dark = adv.get("nightmare", false)
	var set_no = StarSets.number(db(), c["set"])
	return [
		{"title": str(champ["name"]).to_upper(), "lines": ["%s, level %d" % [kind, prog().level(c["champion"])], CardLibrary.clean_region(region)],
			"art": db().art_file(champ["card"]), "stars": prog().stars(c["champion"]), "of": 6, "words": ""},
		{"title": str(db().constellations.get(c["set"], {}).get("name", "Its own stars")).to_upper(), "lines": ["Star set %d" % set_no if set_no > 0 else "Its own stars"],
			"art": set_picture(c["champion"], c["set"]), "stars": 0, "of": 0, "words": StarSetGuide.line(db(), c["set"])},
		{"title": str(adv["name"]).to_upper(), "lines": ["Nightmare %d" % diff if dark else "Difficulty %d" % diff],
			"art": ArtFolder.find("adventures", c["adventure"]), "stars": 0 if dark else diff, "of": 0 if dark else diff, "words": ""}]

# The painting of a spare set's own card; a champion's first set shows its champion spell.
func set_picture(champ_id, const_id) -> String:
	for m in StarSets.moved(db(), const_id, "in"):
		if str(m[0]).contains(":set_"):
			return db().art_file(m[0])
	var card = str(db().champions[champ_id].get("card", ""))
	var spell = db().champion_spell_for(card)
	return db().art_file(spell if spell != "" else card)

func start() -> bool:
	var c = choice
	close()
	return ui.start_surprise(c)
