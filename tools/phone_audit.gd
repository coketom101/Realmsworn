extends SceneTree
# Dev tool: measures every screen the way a phone shows it, in Android units (dp for sizes, sp for letters).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/phone_audit.gd -- [width height] [phone] [dp=<screen height in dp>] [shots=<dir>] [csv=<file>] [scenario ...]
# width height: the phone's screen in pixels, held sideways (default 2400 1080). The game lays its screens out at
# TouchInput.layout_size of that, so one layout pixel is dp/<layout height> dp on the real screen. dp: the
# screen's short side in dp (default 411, a 6.5-6.7 inch 20:9 phone; small phones are about 360).
# phone: the phone layout (Settings > Display "Layout"); without it the screens are the PC layout on a touch screen.
# For each screen it prints:
#  - taps: things a finger presses (buttons, tabs, boxes, sliders, cards), how many are smaller than 44 dp on their
#    short side (Apple's 44 pt and Android's 48 dp are the usual minimum) and the smallest;
#  - text: the share of visible letters under 12 sp (the smallest size phone guides call readable) and the median,
#    leaving out words printed on cards (a card opens full size to be read; their median is shown apart).
# The summary line at the end is what the phone layout work is measured by.
const TouchInput = preload("res://src/ui/touch_input.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const TAP_DP = 44.0
const TAP_FLOOR_DP = 32.0   # under this a finger often misses (the phone layout's buttons are about 38 dp)
const TEXT_SP = 12.0

var ui
var view = Vector2i(2400, 1080)
var layout = Vector2i(1778, 800)
var dp_tall = 411.0
var shots = ""
var csv = ""
var list = []
var at = 0
var frames = 0
var wait = 0
var rows = []

func _initialize():
	var nums = []
	var rest = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a.begins_with("dp="):
			dp_tall = float(a.substr(3))
		elif a == "phone":   # the phone layout (Settings > Display "Layout": Phone)
			TouchInput.force_phone = true
			TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
		elif a.begins_with("shots="):
			shots = a.substr(6)
			DirAccess.make_dir_recursive_absolute(shots)
		elif a.begins_with("csv="):
			csv = a.substr(4)
		else:
			rest.append(a)
	if nums.size() >= 2:
		view = Vector2i(nums[0], nums[1])
	list = rest if not rest.is_empty() else load("res://tools/scroll_check.gd").SCENARIOS
	TouchInput.force = true
	if TouchInput.force_phone == null:
		TouchInput.force_phone = false
	CardWidget.art_budget_usec = 0
	layout = TouchInput.layout_size(view)
	DisplayServer.window_set_size(layout)
	root.size = layout
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = layout
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://phone_audit_profiles"
	root.add_child(ui)

func dp(px) -> float:
	return float(px) * dp_tall / root.get_visible_rect().size.y   # battles keep the 800 canvas on the phone layout too

func _all(n, out):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func _visible_rect(c) -> Rect2:
	var r = c.get_global_rect().intersection(Rect2(Vector2.ZERO, Vector2(layout)))
	var p = c.get_parent()
	while p != null:
		if p is Control and (p.clip_contents or p is ScrollContainer):
			r = r.intersection(p.get_global_rect())
		p = p.get_parent()
	return r

func _is_tap(n) -> bool:
	if n is BaseButton or n is LineEdit or (n is Range and not (n is ProgressBar)) or n is TabBar or n is CardWidget:
		return true
	return false

# Words drawn on a card (its name, rules text): counted apart, since a card is opened full size to be read.
func _on_card(n) -> bool:
	var p = n.get_parent()
	while p != null and p != ui:
		if p is CardWidget:
			return true
		p = p.get_parent()
	return false

func _font_px(n) -> int:
	if n is RichTextLabel:
		return n.get_theme_font_size("normal_font_size")
	return n.get_theme_font_size("font_size")

func _text_of(n) -> String:
	if n is RichTextLabel:
		return n.get_parsed_text()
	if n is Label or n is Button or n is LineEdit:
		return n.text
	return ""

func measure():
	var taps = 0
	var small = 0
	var tiny_taps = 0
	var smallest = 9999.0
	var smallest_name = ""
	var letters = 0
	var tiny = 0
	var sizes = []
	var card_letters = 0
	var card_sizes = []
	for n in _all(ui, []):
		if not (n is Control) or not n.is_visible_in_tree():
			continue
		var vis = _visible_rect(n)
		if vis.size.x < 2 or vis.size.y < 2:
			continue
		if _is_tap(n) and not (n is BaseButton and n.disabled) and n.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			taps += 1
			var side = dp(min(n.size.x, n.size.y))
			if side < TAP_DP:
				small += 1
			if side < TAP_FLOOR_DP:
				tiny_taps += 1
			if side < smallest:
				smallest = side
				smallest_name = "%s \"%s\"" % [n.name, _text_of(n).left(18).replace("\n", " ")]
		var t = _text_of(n).strip_edges()
		if t != "" and _on_card(n):
			card_letters += t.length()
			card_sizes.append(dp(_font_px(n)))
		elif t != "":
			var px = _font_px(n)
			var sp = dp(px)
			var count = t.length()
			letters += count
			if sp < TEXT_SP:
				tiny += count
			for i in range(min(count, 200)):
				sizes.append(sp)
	sizes.sort()
	var median = sizes[sizes.size() / 2] if not sizes.is_empty() else 0.0
	card_sizes.sort()
	var card_median = card_sizes[card_sizes.size() / 2] if not card_sizes.is_empty() else 0.0
	var row = {"screen": list[at], "taps": taps, "small_taps": small, "tiny_taps": tiny_taps, "smallest_dp": smallest if taps > 0 else 0.0,
		"smallest": smallest_name, "letters": letters, "tiny_share": float(tiny) / max(1, letters), "median_sp": median, "card_sp": card_median}
	rows.append(row)
	print("%-24s taps %3d  under %d dp %3d (%3d%%)  under %d dp %3d  smallest %4.1f dp %-28s text %5d letters  under %d sp %3d%%  median %4.1f sp  card text %4.1f sp" % [
		row.screen, taps, TAP_DP, small, int(100.0 * small / max(1, taps)), TAP_FLOOR_DP, tiny_taps, row.smallest_dp, smallest_name.left(28),
		letters, TEXT_SP, int(100 * row.tiny_share), median, card_median])

func _finish():
	var taps = 0
	var small = 0
	var tiny_taps = 0
	var letters = 0.0
	var tiny = 0.0
	var medians = []
	for r in rows:
		taps += r.taps
		small += r.small_taps
		tiny_taps += r.tiny_taps
		letters += r.letters
		tiny += r.tiny_share * r.letters
		medians.append(r.median_sp)
	medians.sort()
	print("PHONE AUDIT %dx%d (layout %dx%d, %d dp tall): %d screens, taps under %d dp %d of %d (%d%%), under %d dp %d (%d%%), letters under %d sp %d%%, median text %.1f sp" % [
		view.x, view.y, layout.x, layout.y, int(dp_tall), rows.size(), TAP_DP, small, taps, int(100.0 * small / max(1, taps)),
		TAP_FLOOR_DP, tiny_taps, int(100.0 * tiny_taps / max(1, taps)),
		TEXT_SP, int(100.0 * tiny / max(1.0, letters)), medians[medians.size() / 2] if not medians.is_empty() else 0.0])
	if csv != "":
		var f = FileAccess.open(csv, FileAccess.WRITE)
		f.store_line("screen,taps,small_taps,tiny_taps,smallest_dp,letters,tiny_share,median_sp")
		for r in rows:
			f.store_line("%s,%d,%d,%d,%.1f,%d,%.3f,%.1f" % [r.screen, r.taps, r.small_taps, r.tiny_taps, r.smallest_dp, r.letters, r.tiny_share, r.median_sp])
	quit()

var opened = false
func _process(_d):
	frames += 1
	if frames < max(4, wait):
		return false
	if opened:
		if shots != "":
			root.get_texture().get_image().save_png(shots.path_join("%s.png" % list[at]))
		measure()
		at += 1
		opened = false
	if at >= list.size():
		_finish()
		return false
	ui.screenshot_setup(list[at])
	opened = true
	wait = frames + 8
	return false
