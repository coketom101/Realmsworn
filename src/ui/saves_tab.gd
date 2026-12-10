extends RefCounted
# Settings > Saves: move progress between devices (PC <-> phone). Export writes the whole profile (champions,
# currencies, relics, quests, the adventure in progress, match and run history) to a .json file or a code on the
# clipboard; Import reads one, shows what it holds and asks before it replaces anything. Every import backs up
# this device's files first (SaveTransfer, src/save/save_transfer.gd), and "Undo last import" puts them back.
# On phones the file pickers are the system's own (as Packs > Browse), which hand back content:// paths.
const UITheme = preload("res://src/ui/ui_theme.gd")
const SaveTransfer = preload("res://src/save/save_transfer.gd")

var ui
var screen          # the settings screen (show() redraws the tab)
var pending = null  # a checked bundle waiting for the player's yes
var pending_from = ""
var keep_device = true
var note = ""
var note_bad = false
var last_export_path = ""

func _init(settings_screen):
	screen = settings_screen
	ui = settings_screen.ui

func _say(text, bad = false):
	note = text
	note_bad = bad

# ---------- the tab ----------
func build(v):
	_heading(v, "Move your progress")
	screen._hint(v, "Play on another computer or phone: export here, move the file to the other device (USB cable, cloud drive, or email it to yourself), then import it in Realmsworn there. Your champions, levels, stars, currencies, relics, quests, the adventure in progress and your match history all come along. Import replaces that device's progress, and keeps a backup you can undo.")
	if note != "":
		var l = ui._add_label(v, note, 14, UITheme.bad() if note_bad else UITheme.GOLD)
		l.name = "SavesNote"
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if pending != null:
		_confirm_box(v)
		return
	var row = screen._button_row(v, "Export")
	UITheme.primary(ui._add_button(row, "Save to file", pick_export_file)).name = "SaveExportFile"
	ui._add_button(row, "Copy as code", copy_code).name = "SaveExportCode"
	screen._hint(v, "The code is the same save as one long line of text: paste it into a note or a message to yourself, then use Paste code on the other device. Big saves are easier as a file.")
	row = screen._button_row(v, "Import")
	UITheme.primary(ui._add_button(row, "Open a save file", pick_import_file)).name = "SaveImportFile"
	ui._add_button(row, "Paste code", paste_code).name = "SaveImportCode"
	var backups = SaveTransfer.backups(ui.saves, ui.PROFILE)
	if not backups.is_empty():
		row = screen._button_row(v, "Undo")
		ui._add_button(row, "Undo last import", undo_import).name = "SaveUndoImport"
		screen._hint(row if not (row is HFlowContainer) else v, "Puts back the progress this device had before the last import (%s)." % _when(SaveTransfer.backup_time(backups[0], ui.PROFILE)))
	if ui.PROFILE == "sandbox":
		screen._hint(v, "You are in the sandbox: export and import here move the sandbox profile, not your normal progress.")

func _heading(v, text):
	var l = ui._add_label(v, text.to_upper(), 16, UITheme.GOLD)
	UITheme.heading(l, 16, UITheme.GOLD, 3, 700)

func _confirm_box(v):
	var s = SaveTransfer.summary(pending)
	var panel = PanelContainer.new()
	panel.name = "ImportConfirm"
	v.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	ui._add_label(box, "Import this save?", 18, UITheme.GOLD)
	var lines = ["From %s%s%s." % [pending_from, (", made %s" % _when(s["exported_at"])) if s["exported_at"] > 0 else "",
		(" with Realmsworn %s" % s["game_version"]) if s["game_version"] != "" else ""],
		"%d champions levelled, %d adventures won, %d battles won and %d lost%s." % [s["champions"], s["adventures_won"], s["wins"], s["losses"],
			(", an adventure in progress (%s)" % _adventure_name(s["run"])) if s["run"] != "" else ", no adventure in progress"]]
	if s["sandbox"]:
		lines.append("This is a sandbox save.")
	var missing = SaveTransfer.missing_packs(pending, _enabled_packs())
	if not missing.is_empty():
		lines.append("It used content packs this device does not have turned on (%s): turn them on in Packs to play what came from them." % ", ".join(PackedStringArray(missing)))
	for line in lines:
		var l = ui._add_label(box, line, 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui._add_label(box, "This replaces the progress on this device. A backup is kept, and Undo last import puts it back.", 13, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var keep = CheckBox.new()
	keep.name = "KeepDeviceSettings"
	keep.text = "Keep this device's display, sound, accessibility and control settings"
	keep.button_pressed = keep_device
	keep.toggled.connect(func(on): keep_device = on)
	box.add_child(keep)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	UITheme.primary(ui._add_button(row, "Import and replace", confirm_import)).name = "ImportReplace"
	ui._add_button(row, "Cancel", cancel_import).name = "ImportCancel"

func _adventure_name(id) -> String:
	var a = ui.db.adventures.get(id) if ui.db != null else null
	return str(a.get("name", id)) if typeof(a) == TYPE_DICTIONARY else str(id)

func _when(t) -> String:
	if t <= 0:
		return "at an unknown time"
	var bias = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var d = Time.get_datetime_dict_from_unix_time(t + bias)
	return "%04d-%02d-%02d %02d:%02d" % [d["year"], d["month"], d["day"], d["hour"], d["minute"]]

func _enabled_packs() -> Array:
	var out = []
	if ui.packs == null:
		return out
	for id in ui.packs.ordered_ids():
		if ui.packs.is_enabled(id):
			out.append(id)
	return out

# ---------- export ----------
func make_bundle() -> Dictionary:
	ui.save_profile()
	ui.save_run()
	return SaveTransfer.bundle(ui.saves, ui.PROFILE, ui.VERSION, _enabled_packs())

func export_to(path) -> bool:
	var b = make_bundle()
	if b.is_empty():
		_say("There is no saved progress to export yet.", true)
		return false
	var err = SaveTransfer.write_file(path, SaveTransfer.to_text(b))
	if err != "":
		_say(err + " Try Copy as code instead.", true)
		return false
	last_export_path = path
	_say("Saved your progress to %s. Move that file to the other device and choose Open a save file there." % _shown_path(path))
	return true

func _shown_path(path) -> String:
	if path.begins_with("content://"):
		return "the file you chose"
	return ProjectSettings.globalize_path(path) if path.begins_with("user://") else path

func copy_code() -> String:
	var b = make_bundle()
	if b.is_empty():
		_say("There is no saved progress to export yet.", true)
		screen.show()
		return ""
	var code = SaveTransfer.to_code(b)
	DisplayServer.clipboard_set(code)
	var size = "%d KB" % ceili(code.length() / 1024.0)
	if code.length() > SaveTransfer.CODE_WARN_CHARS:
		_say("Copied the code (%s). That is long for a message: if it will not paste on the other device, use Save to file." % size)
	else:
		_say("Copied the code (%s) to the clipboard. On the other device, copy it and choose Paste code." % size)
	screen.show()
	return code

static var _dialog = null   # the open file window, if any (static: the tab is rebuilt on every redraw)

func pick_export_file():
	if is_instance_valid(_dialog) and _dialog.visible:
		_dialog.grab_focus()   # one file window at a time
		return
	var b = make_bundle()
	var dialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json ; Realmsworn saves"])
	dialog.title = "Save your progress"
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	dialog.current_file = SaveTransfer.file_name(b) if not b.is_empty() else "realmsworn-save.json"
	if OS.has_feature("android"):
		dialog.use_native_dialog = true   # the system's own picker; it hands back a content:// path FileAccess can write
	dialog.size = Vector2i(900, 600)
	dialog.file_selected.connect(func(path):
		dialog.queue_free()
		export_to(path)
		screen.show())
	dialog.canceled.connect(func(): dialog.queue_free())
	ui.add_child(dialog)
	_dialog = dialog
	dialog.popup_centered()

# ---------- import ----------
# Reads a save from text (a file's contents or a code). On success it waits for confirm_import().
func offer(text, from) -> bool:
	var r = SaveTransfer.read(text)
	if not r["ok"]:
		pending = null
		_say(r["error"], true)
		return false
	pending = r["bundle"]
	pending_from = from
	note = ""
	return true

func import_file(path) -> bool:
	if not FileAccess.file_exists(path) and not path.begins_with("content://"):
		_say("Could not find %s." % path, true)
		return false
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		_say("Could not open that file (%s)." % error_string(FileAccess.get_open_error()), true)
		return false
	if f.get_length() > SaveTransfer.MAX_BYTES:
		_say("That file is too big to be a Realmsworn save.", true)
		return false
	var text = f.get_as_text()
	f.close()
	return offer(text, "a save file" if path.begins_with("content://") else path.get_file())

func pick_import_file():
	if is_instance_valid(_dialog) and _dialog.visible:
		_dialog.grab_focus()   # one file window at a time
		return
	var dialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.json ; Realmsworn saves"])
	dialog.title = "Open a Realmsworn save"
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if OS.has_feature("android"):
		dialog.use_native_dialog = true   # the system file picker; it hands back a content:// path FileAccess can read
	dialog.size = Vector2i(900, 600)
	dialog.file_selected.connect(func(path):
		dialog.queue_free()
		import_file(path)
		screen.show())
	dialog.canceled.connect(func(): dialog.queue_free())
	ui.add_child(dialog)
	_dialog = dialog
	dialog.popup_centered()

func paste_code(text = null):
	if text == null and not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		_say("This screen has no clipboard to paste from. Use Open a save file instead.", true)
		screen.show()
		return
	var code = DisplayServer.clipboard_get() if text == null else text
	if code.strip_edges() == "":
		_say("The clipboard is empty. Copy the save code first (Copy as code on the other device).", true)
	else:
		offer(code, "a save code")
	screen.show()

func cancel_import():
	pending = null
	_say("Import cancelled. Nothing changed.")
	screen.show()

func confirm_import() -> bool:
	if pending == null:
		return false
	var r = SaveTransfer.apply(ui.saves, ui.PROFILE, pending, keep_device)
	if not r["ok"]:
		_say(r["error"], true)
		pending = null
		screen.show()
		return false
	var had_run = pending.get("run") != null
	pending = null
	ui.use_profile(ui.PROFILE)   # reloads the profile, quests, modes and histories from the imported files
	_say("Imported. Your progress from the other device is here now%s. Undo last import puts back what this device had." %
		(", and Continue on the main menu picks up its adventure" if had_run else ""))
	screen.show()
	return true

func undo_import() -> bool:
	var all = SaveTransfer.backups(ui.saves, ui.PROFILE)
	if all.is_empty():
		_say("There is no import to undo.", true)
		screen.show()
		return false
	var ok = SaveTransfer.restore(ui.saves, ui.PROFILE, all[0])
	if ok:
		ui.use_profile(ui.PROFILE)
		_say("Put back the progress this device had before the import.")
	else:
		_say("Could not put the backup back. Its files are still in %s." % ProjectSettings.globalize_path(all[0]), true)
	screen.show()
	return ok
