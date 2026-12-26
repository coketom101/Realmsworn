extends RefCounted
# The loot page of a heist (2026-12-22; rules src/adventure/heist.gd): after a fight you may lift one of three pieces,
# or leave them. At the top the alarm as the fight left it, and why it rose; under it each piece with its picture, what
# it pays and the noise it makes. Choosing one shows on the alarm what it would do; TAKE IT puts it in the bag.
# RewardScreens.show_reward opens it for the reward kind "haul". `host` is the AdventureScreens, `ui` main.gd.
const Host = preload("res://src/ui/adventure_screens.gd")
const Heist = preload("res://src/adventure/heist.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const TOP_H = 58.0          # the alarm's row
const TITLE_H = 44.0        # PC and upright: the page's big title
const PANEL_MAX = Vector2(330, 470)
const ROW_MAX_H = 210.0     # an upright phone's piece
const SIDE_PHONE_W = 420.0  # a sideways phone's piece

var ui
var host:
	get: return ui.adventure_ui
var picked = -1
var pieces = []
var meter = null
var take = null
var _after = null

func _init(screens):
	ui = screens.ui

func show():
	var run = host.run()
	var s = run.state
	var options = s["offer"]["options"]
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var side_phone = phone and not upright
	var vault = str(s["node"]) == Heist.VAULT
	picked = -1
	pieces = []
	var title = "Inside the vault" if vault else "What do you lift?"
	var page = host._layout(title, true)[0]
	_space(page)
	if not side_phone:
		var big = ui._add_label(page, title.to_upper(), 22 if phone else 30)
		big.name = "HaulTitle"
		UITheme.heading(big, 22 if phone else 30, UITheme.GOLD_BRIGHT, 2 if upright else 6, 700)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# the alarm and what the fight added to it
	var top = HBoxContainer.new() if not upright else VBoxContainer.new()
	top.name = "HaulAlarm"
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 16 if not upright else 4)
	page.add_child(top)
	meter = HeistUI.add_meter(host, top)
	meter.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var said = ui._add_label(top, rise_text(s["heist"].get("rise", {})), 14 if phone else 16, UITheme.DIM)
	said.name = "HaulRise"
	said.autowrap_mode = TextServer.AUTOWRAP_OFF
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var room = host.reward_room()
	room.y -= (TOP_H + (24.0 if upright else 0.0)) + (TITLE_H if not side_phone else -6.0)
	var row = VBoxContainer.new() if upright else HBoxContainer.new()
	row.name = "HaulRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12 if phone else 22)
	page.add_child(row)
	var n = max(1, options.size())
	var gap = 12.0 if phone else 22.0
	var box = Vector2(min(room.x, 560.0), min((room.y - 12.0 * (n - 1)) / n, ROW_MAX_H)) if upright \
		else Vector2(min((room.x - gap * (n - 1)) / n, SIDE_PHONE_W if phone else PANEL_MAX.x * (1.25 if ui._content_w() >= 1500.0 else 1.0)), min(room.y, PANEL_MAX.y * (1.15 if room.y > 620.0 else 1.0)))
	for i in range(options.size()):
		pieces.append(_piece(row, i, options[i], box.floor(), phone))
	_after = ui._add_label(page, "Tap a piece to see what it does to the alarm.", 14 if phone else 16, UITheme.DIM)
	_after.name = "HaulAfter"
	_after.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_space(page)
	var foot = HBoxContainer.new()
	foot.name = "RewardButtons"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	host.page_footer().add_child(foot)
	take = UITheme.primary(ui._add_button(foot, "TAKE IT", _take))
	take.name = "HaulTake"
	take.custom_minimum_size = Vector2(220, 56 if phone else 48)
	take.disabled = true
	var skip = ui._add_button(foot, "Leave it", _leave_it)
	skip.name = "HaulSkip"
	skip.custom_minimum_size = Vector2(150, 56 if phone else 48)
	skip.tooltip_text = "Take nothing: the alarm stays as it is"
	ui.render_count += 1

func _space(page):
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(gap)

# "The fight +1, it took 8 rounds +1".
static func rise_text(rise: Dictionary) -> String:
	var bits = rise.get("why", []).map(func(w): return "%s +%d" % [w[0], int(w[1])])
	return ",  ".join(PackedStringArray(bits))

static func noise_text(noise: int) -> String:
	return "Silent" if noise <= 0 else "Alarm +%d" % noise

# One piece as a button: picture, name, words, what it pays and its noise. `wide` (phones): the picture at the left.
func _piece(parent, i: int, id: String, box: Vector2, wide: bool) -> Button:
	var p = Heist.piece(id)
	var phone = UITheme.phone_pages
	var noise = int(p["noise"])
	var b = Button.new()
	b.name = "Haul%d" % i
	b.custom_minimum_size = box
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = "%s: %s" % [p["name"], p["text"]]
	b.clip_contents = true
	_dress(b, noise, false)
	b.pressed.connect(_pick.bind(i))
	parent.add_child(b)
	var pad = 10.0
	var inner = BoxContainer.new()
	inner.vertical = not wide
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(pad))
	inner.add_theme_constant_override("separation", 12 if wide else 6)
	b.add_child(inner)
	var words_h = 150.0 if phone else 172.0
	var pic_box = Vector2(box.y - pad * 2.0, box.y - pad * 2.0) if wide else Vector2(box.x - pad * 2.0, max(70.0, box.y - pad * 2.0 - words_h))
	pic_box.x = min(pic_box.x, box.x * 0.42) if wide else pic_box.x
	inner.add_child(HeistUI.Picture.new().setup(HeistUI.art(id), pic_box))
	var col = VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3 if phone else 5)
	inner.add_child(col)
	var words_w = box.x - pad * 2.0 - (pic_box.x + 12.0 if wide else 0.0)
	var size = 16 if phone else 18
	var nm = ui._add_label(col, str(p["name"]).to_upper(), size)
	UITheme.heading(nm, size, UITheme.GOLD_BRIGHT, 1, 700)
	var tx = ui._add_label(col, str(p["text"]), 14 if phone else 15, UITheme.DIM)
	for l in [nm, tx]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = words_w
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HeistUI.pays_row(ui, col, Heist.worth(host.run(), id), 17 if phone else 19, bool(p.get("relic", false)), true).name = "HaulPays"
	var hush = ui._add_label(col, noise_text(noise).to_upper(), 14 if phone else 15)
	hush.name = "HaulNoise"
	UITheme.heading(hush, 14 if phone else 15, _noise_tone(noise), 1, 700)
	hush.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hush.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

static func _noise_tone(noise: int) -> Color:
	return HeistUI.TONES[["quiet", "suspicious", "searching"][clamp(noise, 0, 2)]]

static func _dress(b, noise: int, on: bool):
	var c = _noise_tone(noise)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var hot = st.begins_with("hover")
		var sb = UITheme.box(Color(0.05, 0.06, 0.13, 0.9) if not on else Color(0.22, 0.165, 0.08, 0.95), UITheme.GOLD_BRIGHT if on else Color(c, 0.9 if hot else 0.4), 2 if on else 1, 10)
		if on or hot:
			sb.shadow_color = Color(UITheme.GOLD if on else c, 0.28)
			sb.shadow_size = 12 if on else 7
		b.add_theme_stylebox_override(st, sb)

# A tap chooses (a second tap takes it): the alarm shows what this piece would add.
func _pick(i: int):
	if picked == i:
		_take()
		return
	picked = i
	var options = host.run().state["offer"]["options"]
	for k in range(pieces.size()):
		_dress(pieces[k], int(Heist.piece(options[k])["noise"]), k == i)
	var level = Heist.alarm(host.run().state)
	var noise = int(Heist.piece(options[i])["noise"])
	meter.preview = min(noise, Heist.alarm_max() - level)
	take.disabled = false
	_after.text = after_text(level, noise)
	_after.add_theme_color_override("font_color", HeistUI.tone(level + noise))
	ui.sfx("click")

func after_text(level: int, noise: int) -> String:
	var to = min(level + noise, Heist.alarm_max())
	var st = Heist.stage_at(to)
	if noise <= 0:
		return "Silent: the alarm stays at %d." % level
	return "Alarm %d%s. %s" % [to, ": they go to %s" % st["name"] if st["id"] != Heist.stage_at(level)["id"] else "", HeistUI.effect_text(host.run().state, to)]

func _take():
	if picked < 0:
		return
	var flying = RewardFeel.take_away(ui, pieces[picked])
	ui.sfx("chest" if str(host.run().state["node"]) == Heist.VAULT else "coins")
	var before = Heist.stage(host.run().state)["id"]
	_go_on(picked)
	if Heist.stage(host.run().state)["id"] != before:
		ui.sfx("gong")
	if flying != null:
		RewardFeel.fly_home(ui, flying)

func _leave_it():
	ui.sfx("click")
	_go_on(-1)

func _go_on(index: int):
	host.run().choose_reward(index)
	ui.save_run()
	ui.show_run()
