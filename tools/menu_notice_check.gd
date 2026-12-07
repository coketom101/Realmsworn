extends SceneTree
# Main menu notices with a made-up newer release (no network): the update offer, the tutorial offer with it, and
# the phone card art offer. Every panel and button must end on the screen (2.0 and 2.1 put Update now below it),
# and the update and card art panels must not cover the card fan (Thomas, 2026-12-07).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/menu_notice_check.gd -- <out dir> <w> <h> [phone] [phone_layout]
# Prints "NOTICE problems 0" when all fit; screenshots <pc|phone>_<w>x<h>_<update|tutorial_update|art>.png.
const UpdateService = preload("res://src/update/update_service.gd")
const Updater = preload("res://src/update/updater.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const ArtPack = preload("res://src/content/art_pack.gd")
var ui
var out = ""
var phone = false
var frame = 0
var step = 0
var view = Vector2i(1422, 800)
var problems = 0
const ROOT = "user://fake_shot"

func _initialize():
	var args = OS.get_cmdline_user_args()
	out = str(args[0])
	view = Vector2i(int(args[1]), int(args[2]))
	phone = args.has("phone")
	DirAccess.make_dir_recursive_absolute(out)
	if phone:
		TouchInput.force = true
	TouchInput.force_phone = args.has("phone_layout")   # the phone layout (give its canvas, e.g. 1333 600)
	DisplayServer.window_set_size(view)
	root.content_scale_size = view
	Updater.remove_tree(ROOT)
	DirAccess.make_dir_recursive_absolute(ROOT + "/game")
	Updater.state_path = ROOT + "/update_state.json"
	var notes = FileAccess.get_file_as_string("res://docs/releases/2.1.md").replace("2.1", "9.9")
	var kind = "android" if phone else "windows_zip"
	var asset = "realmsworn-9.9-android.apk" if phone else "realmsworn-9.9-windows.zip"
	var rel = {"version": "9.9", "tag": "v9.9", "name": "v9.9", "notes": notes, "page": "x", "published": "",
		"assets": {asset: {"url": "x", "size": 67600000 if phone else 1233000000}, "SHA256SUMS.txt": {"url": "x", "size": 400}}}
	Updater.save_state({"latest": rel, "last_check": int(Time.get_unix_time_from_system()) + 100000})
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = ROOT + "/profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func say(t):
	print("NOTICE ", t)

func inside(name):
	var n = ui.find_child(name, true, false)
	if n == null:
		say("%s: missing" % name)
		problems += 1
		return
	var r = n.get_global_rect()
	var ok = r.position.y >= 0 and r.end.y <= view.y - 4 and r.position.x >= 0 and r.end.x <= view.x
	var over = ""
	var fan = ui.find_child("CardFan", true, false)
	if fan != null and name.ends_with("Offer"):
		for c in fan.get_children():
			var t = c.get_global_transform()
			var box = Rect2(t * Vector2.ZERO, Vector2.ZERO)
			for p in [Vector2(c.size.x, 0), Vector2(0, c.size.y), c.size]:
				box = box.expand(t * p)
			if box.intersects(r):
				over = " COVERS A CARD (%s)" % box
	if not ok or over != "":
		problems += 1
	say("%s %s %s%s" % [name, r, "ok" if ok else "OFF SCREEN", over])

func _process(_delta):
	frame += 1
	if frame < 20 or frame % 25 != 0:
		return false
	var tag = "phone" if phone else "pc"
	match step:
		0:
			var u = UpdateService.new(ui.VERSION, "android" if phone else "windows_zip")
			u.install_dir = ProjectSettings.globalize_path(ROOT + "/game")
			ui.updater = u
			ui.add_child(u)
			ui.profile["tutorial_prompted"] = true
			ui.menus.show_menu()
		1:
			say("text: " + str(ui.find_child("UpdateNotes", true, false).text if ui.find_child("UpdateNotes", true, false) else ""))
			inside("UpdateOffer"); inside("UpdateNow"); inside("UpdateSkip")
			root.get_texture().get_image().save_png(out.path_join("%s_%dx%d_update.png" % [tag, view.x, view.y]))
			ui.profile["tutorial_prompted"] = false
			ui.menus.show_menu()
		2:
			inside("StartTutorial"); inside("UpdateNow")   # a new player's two notices may reach the cards
			root.get_texture().get_image().save_png(out.path_join("%s_%dx%d_tutorial_update.png" % [tag, view.x, view.y]))
			ui.profile["tutorial_prompted"] = true
			ui.update_offer_hidden = true
			var mf = FileAccess.open(ROOT + "/manifest.json", FileAccess.WRITE)
			mf.store_string(JSON.stringify({"art_id": "abc", "sha256": "00", "bytes": 93600000, "file": "x.pck", "url": "x", "version": "9.9"}))
			mf.close()
			ArtPack.manifest_path = ROOT + "/manifest.json"
			ArtPack.folder = ROOT + "/art"
			DirAccess.make_dir_recursive_absolute(ArtPack.folder)
			ArtPack.reread()
			ui.menus.show_menu()
		3:
			inside("ArtOffer"); inside("ArtDownload"); inside("ArtLater")
			root.get_texture().get_image().save_png(out.path_join("%s_%dx%d_art.png" % [tag, view.x, view.y]))
			say("problems %d" % problems)
			Updater.remove_tree(ROOT)
			quit(1 if problems > 0 else 0)
	step += 1
	return false
