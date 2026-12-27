extends RefCounted
# The phone/PC download offers (card art and music packs) and the in-game update box on the home corner and in
# Settings. Split out of src/ui/menu_screens.gd (refactor, 2026-12-11); MenuScreens loads it on first use and forwards
# its public calls here. `host` is the MenuScreens, `ui` the running main.gd; MenuScreens' constants and inner classes
# are read as Host.<NAME>.
const Host = preload("res://src/ui/menu_screens.gd")

var ui
var host:
	get: return ui.menus

func _init(screens):
	ui = screens.ui

func _pack_words(kind) -> Dictionary:
	if kind == "music":
		return Host.PACK_WORDS["music_pc"] if host.ui.MusicPack.sounds() else Host.PACK_WORDS["music"]
	return Host.PACK_WORDS["art_pc"] if host.ui.PcArt.split() else Host.PACK_WORDS["art"]

func _pack(kind):
	return host.ui.MusicPack if kind == "music" else host.ui.art_pack()

func _pack_download(kind):
	return host.ui.music_download if kind == "music" else host.ui.art_download

func pack_busy(kind) -> bool:
	var dl = _pack_download(kind)
	return dl != null and (dl.busy or dl.installing)

func _pack_wanted(kind) -> bool:
	var hidden = host.ui.music_offer_hidden if kind == "music" else host.ui.art_offer_hidden
	return pack_busy(kind) or (_pack(kind).status() in ["missing", "outdated", "unchecked"] and not hidden)

# Which download the home screen offers now ("art", "music" or "").
func pack_offer_kind() -> String:
	for kind in ["art", "music"]:
		if pack_busy(kind):
			return kind
	for kind in ["art", "music"]:
		if _pack_wanted(kind):
			return kind
	return ""

func _pack_offer(parent, kind):
	var w = _pack_words(kind)
	var pack = _pack(kind)
	var nm = w["node"]
	var panel = PanelContainer.new()
	panel.name = nm + "Offer"
	panel.add_theme_stylebox_override("panel", Host.UITheme.panel_box(14))
	_corner(parent).add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var status = pack.status()
	var outdated = status in ["outdated", "unchecked"]
	Host.UITheme.heading(host.ui._add_label(v, w["new_title"] if outdated else w["title"], 14), 14, Host.UITheme.GOLD, 3, 700)
	var dl = _pack_download(kind)
	if dl != null and (dl.busy or dl.installing):
		var text = host.ui._add_label(v, dl.status_text(), 14)
		text.name = nm + "Status"
		var bar = ProgressBar.new()
		bar.name = nm + "Progress"
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.value = dl.progress()
		v.add_child(bar)
		var cancel = host.ui._add_button(v, "Cancel", func():
			dl.cancel()
			host.show_menu())
		cancel.name = nm + "Cancel"
		cancel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var timer = Timer.new()
		timer.wait_time = 0.25
		timer.autostart = true
		timer.timeout.connect(func():
			text.text = dl.status_text()
			bar.value = dl.progress())
		panel.add_child(timer)
		return
	host.ui._add_label(v, (w["check"] if status == "unchecked" else w["newer"] if outdated else w["offer"]) % pack.size_text(), 14)
	if dl != null and dl.last_error != "":
		host.ui._add_label(v, dl.last_error, 13, Color(1.0, 0.6, 0.55)).name = nm + "Error"
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	Host.UITheme.primary(host.ui._add_button(row, "Download" if status == "unchecked" else "Download (%s)" % pack.size_text(), func():
		if kind == "music":
			host.ui.start_music_download()
		else:
			host.ui.start_art_download()
		host.show_menu())).name = nm + "Download"
	host.ui._add_button(row, "Install from file", _pick_pack_file.bind(kind)).name = nm + "FromFile"
	host.ui._add_button(row, "Later", func():
		if kind == "music":
			host.ui.music_offer_hidden = true
		else:
			host.ui.art_offer_hidden = true
		host.show_menu()).name = nm + "Later"

# Offline install: the .pck from the release page, picked with the system file picker.
func _pick_pack_file(kind):
	var shown = host.ui.open_file_window()
	if shown != null:
		shown.grab_focus()   # one file window at a time
		return
	var dialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray([str(_pack_words(kind).get("ext", "*.pck")) + " ; " + _pack_words(kind)["filter"]])
	dialog.title = "Choose %s" % _pack(kind).file_name()
	if OS.has_feature("android"):
		dialog.use_native_dialog = true   # the system file picker; it hands back a content:// path FileAccess can read
	dialog.size = Vector2i(900, 600)
	dialog.file_selected.connect(func(path):
		dialog.queue_free()
		if kind == "music":
			host.ui.install_music_file(path)
		else:
			host.ui.install_art_file(path))
	dialog.canceled.connect(func(): dialog.queue_free())
	host.ui.add_child(dialog)
	dialog.popup_centered()

# Pictures that should be beside the game are not there: say so, and what to do. While it stands there it counts again
# every few seconds: a game started while Windows was still unpacking gets its pictures without a restart.
func wants_art_missing() -> bool:
	return not host.ui.PcArt.short_of().is_empty() and not host.ui.art_offer_hidden

func _missing_words() -> String:
	var short = host.ui.PcArt.short_of()
	var n = 0
	for kind in short:
		n += int(short[kind])
	return "%d pictures are not (yet) in the \"art\" folder beside Realmsworn.exe. If Windows is still unpacking the download, wait: they come in by themselves. If not, unzip the whole download again into a new, empty folder. Your saves are kept elsewhere." % n

func _art_missing(parent):
	var panel = PanelContainer.new()
	panel.name = "ArtMissing"
	panel.add_theme_stylebox_override("panel", Host.UITheme.panel_box(14))
	_corner(parent).add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	Host.UITheme.heading(host.ui._add_label(v, "PICTURES ARE MISSING", 14), 14, Host.UITheme.GOLD, 3, 700)
	var words = _wrapped(v, _missing_words())
	var timer = Timer.new()
	timer.name = "ArtMissingTimer"
	timer.wait_time = 3.0
	timer.autostart = true
	timer.timeout.connect(func():
		host.ui.PcArt.recount()
		if host.ui.PcArt.short_of().is_empty():
			host.ArtFolder.reset()
			host.ui.CardWidget._textures = {}
			host.show_menu()
		else:
			words.text = _missing_words())
	panel.add_child(timer)
	host.ui._add_button(v, "Later", func():
		host.ui.art_offer_hidden = true
		host.show_menu()).name = "ArtMissingLater"

func _corner(page) -> VBoxContainer:
	var col = page.get_node_or_null("CornerOffers")
	if col == null:
		col = VBoxContainer.new()
		col.name = "CornerOffers"
		col.custom_minimum_size.x = 520
		col.z_index = 5
		col.add_theme_constant_override("separation", 10)
		page.add_child(col)
		host._pin_bottom_right(col, Host.CORNER_RIGHT)
		col.offset_top = -Host.CORNER_BOTTOM
		col.offset_bottom = -Host.CORNER_BOTTOM
	return col

func update_signature() -> Array:
	var u = host.ui.updater
	if u == null:
		return []
	return [wants_update_offer(), "idle" if u.quiet() else u.phase, u.message if not u.quiet() else "", u.notice, str(u.offer().get("version", ""))]

func wants_update_offer() -> bool:
	var u = host.ui.updater
	if u == null:
		return false
	if (u.busy() and not u.quiet()) or u.phase in ["ready", "error"] or u.notice != "":
		return true
	return not host.ui.update_offer_hidden and Host.Updater.can_install(u.kind) and not u.offer().is_empty() and \
		Host.Updater.asset_name(u.offer(), u.kind) != ""

func _update_offer(parent):
	var panel = PanelContainer.new()
	panel.name = "UpdateOffer"
	panel.add_theme_stylebox_override("panel", Host.UITheme.panel_box(14))
	_corner(parent).add_child(panel)
	update_box(panel, false)

# The update panel's contents, shared by the main menu and Settings > Updates (`in_settings`).
func update_box(parent, in_settings):
	var u = host.ui.updater
	var v = VBoxContainer.new()
	v.name = "UpdateBox"
	v.add_theme_constant_override("separation", 6)
	parent.add_child(v)
	var rel = u.offer(in_settings) if u != null else {}
	if u == null:
		Host.UITheme.heading(host.ui._add_label(v, "YOUR VERSION", 14), 14, Host.UITheme.GOLD, 3, 700)
		_wrapped(v, "This is Realmsworn %s. Updates are checked in the installed game (Windows download and Android). This copy runs from the Godot editor or a tool, so it never updates itself." % host.ui.VERSION)
		_releases_button(v)
		return
	var title = "YOUR VERSION" if in_settings else "UPDATES"
	match "idle" if u.quiet() and not in_settings else u.phase:
		"checking":
			title = "CHECKING FOR UPDATES"
		"downloading", "unpacking":
			title = "UPDATING"
		"ready":
			title = "UPDATE READY"
		"error":
			title = "UPDATE PROBLEM"
		_:
			if u.notice != "" and not in_settings:
				title = "UPDATED" if u.notice.begins_with("Updated") else "UPDATE PROBLEM"
			elif not rel.is_empty():
				title = "UPDATE AVAILABLE"
	Host.UITheme.heading(host.ui._add_label(v, title, 14), 14, Host.UITheme.GOLD, 3, 700)
	if u.notice != "" and not in_settings and not u.busy() and u.phase != "ready":
		_wrapped(v, u.notice)
		host.ui._add_button(v, "OK", func():
			u.notice = ""
			host.show_menu()).name = "UpdateNoticeOk"
		return
	if u.phase in ["downloading", "unpacking"]:
		var text = _wrapped(v, u.status_text())
		text.name = "UpdateStatus"
		var bar = ProgressBar.new()
		bar.name = "UpdateProgress"
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.value = max(0.0, u.progress())
		v.add_child(bar)
		if u.phase == "downloading":
			var cancel = host.ui._add_button(v, "Cancel", u.cancel)
			cancel.name = "UpdateCancel"
			cancel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var timer = Timer.new()
		timer.wait_time = 0.25
		timer.autostart = true
		timer.timeout.connect(func():
			text.text = u.status_text()
			bar.value = max(0.0, u.progress()))
		v.add_child(timer)
		return
	if u.phase == "ready":
		_wrapped(v, u.message)
		var go = Host.UITheme.primary(host.ui._add_button(v, "Restart and update" if u.kind == "windows_zip" else "Install update", u.install))
		go.name = "UpdateInstall"
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		return
	if u.phase == "error" or (u.message != "" and in_settings):
		var l = _wrapped(v, u.message)
		l.name = "UpdateMessage"
		if u.phase == "error":
			l.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
	if in_settings:
		_wrapped(v, "This is Realmsworn %s (%s)." % [host.ui.VERSION, _build_name(u.kind)], Host.UITheme.DIM)
	if u.kind == "store":
		_wrapped(v, "Updates come from the Microsoft Store.", Host.UITheme.DIM)
		return
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if not rel.is_empty():
		var asset = Host.Updater.asset_name(rel, u.kind)
		_wrapped(v, "Realmsworn %s is out (you have %s).%s" % [rel["version"], host.ui.VERSION,
			" You skipped it earlier." if in_settings and str(u.state().get("skipped", "")) == str(rel["version"]) else ""])
		# The menu panel stays short so it fits under the card fan (Thomas, 2026-12-07: "not cover the cards");
		# Settings shows the notes.
		var notes = Host.Updater.notes_preview(rel.get("notes", ""), 8) if in_settings else ""
		if notes != "":
			_wrapped(v, notes, Host.UITheme.DIM, 12).name = "UpdateNotes"
		v.add_child(row)
		if asset != "":
			var mb = max(1, int(round(int(rel["assets"][asset]["size"]) / 1000000.0)))
			Host.UITheme.primary(host.ui._add_button(row, "Update now (%d MB)" % mb, u.download)).name = "UpdateNow"
		if not in_settings:
			host.ui._add_button(row, "Later", func():
				host.ui.update_offer_hidden = true
				host.show_menu()).name = "UpdateLater"
			host.ui._add_button(row, "Skip version", u.skip.bind(rel["version"])).name = "UpdateSkip"
	else:
		v.add_child(row)
	if in_settings or u.phase == "error":
		if u.phase == "error" and not rel.is_empty():
			host.ui._add_button(row, "Try again", u.download).name = "UpdateRetry"
		else:
			host.ui._add_button(row, "Check now", u.check.bind(true)).name = "UpdateCheck"
		_releases_button(row)
		var toured = host.ui.Tours.versions(host.ui.VERSION)
		if in_settings and not toured.is_empty():
			var b = host.ui._add_button(v, "What's new in %s" % toured[0], func(): host.ui.whats_new().read(toured[0]))
			b.name = "UpdateWhatsNew"
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _build_name(kind) -> String:
	match kind:
		"windows_zip":
			return "Windows download"
		"android":
			return "Android"
		"store":
			return "Microsoft Store"
	return "not an installed build"

func _releases_button(parent):
	var b = host.ui._add_button(parent, "Releases page", func(): OS.shell_open(Host.Updater.RELEASES_PAGE))
	b.name = "UpdateReleases"
	b.tooltip_text = Host.Updater.RELEASES_PAGE
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _wrapped(parent, text, colour = null, size = 14):
	var l = host.ui._add_label(parent, text, size, colour if colour != null else host.ui.TEXT_COLOR)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440
	return l

# The update service changed: rebuild what shows it.
func refresh_update_box():
	if host.ui.screen == "menu":
		if update_signature() != host._update_sig:
			host.show_menu()
	elif host.ui.screen == "settings" and host.settings_screen != null and host.settings_screen.tab == "updates":
		host.show_settings()
