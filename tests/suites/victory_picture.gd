extends "res://tests/suite.gd"
# The victory picture (Thomas, 2026-12-25): what dealt the best hit (battle_tale.gd, run_recap.gd), what the picture
# says (src/ui/victory_picture.gd), the panel it is saved and shared from (src/ui/share_win.gd) and the way out to a
# folder, the gallery and the share sheet (src/save/picture_share.gd; the real Android calls are tried on an emulator
# by .github/workflows/android-picture.yml).
const VictoryPicture = preload("res://src/ui/victory_picture.gd")
const ShareWin = preload("res://src/ui/share_win.gd")
const PictureShare = preload("res://src/save/picture_share.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const RunStory = preload("res://src/progression/run_story.gd")

# ---------- the best hit ----------
func test_a_strike_is_its_units_hit():
	var g = make_game()
	var u = runner.put(g, 0, "base:shieldbearer")
	u["power_mod"] = int(u.get("power_mod", 0)) + 9
	var hits = g.unit_power(u) if g.has_method("unit_power") else 0
	g._strike_nexus(u, 1)
	var best = g.tale.best[0]
	check(best.get("from", "") == "card:base:shieldbearer" and int(best.get("dmg", 0)) == int(g.players[1]["biggest_hit"]) and hits >= 0, "the unit that struck: " + str(best))
	check(int(best.get("round", 0)) == int(g.round_num), "and the round")
	g.damage_nexus(1, 1)
	check(g.tale.best[0] == best, "a smaller hit changes nothing")
	g.damage_nexus(1, 15)
	check(g.tale.best[0]["from"] == "" and int(g.tale.best[0]["dmg"]) == 15, "a bigger hit from nowhere known never borrows the last one's name: " + str(g.tale.best[0]))
	check(g.tale.best[1].is_empty(), "the other side has hit nothing")
	completed = true

func test_effects_say_who_they_are():
	var g = make_game()
	g.players[1]["nexus"] = 60   # room for all three hits: one is only as big as the Health it takes
	runner.run_effect(g, {"op": "damage", "amount": 7, "target": "enemy_nexus"}, {"power": "base:power_test#2"})
	check(g.tale.best[0].get("from", "") == "power:base:power_test", "a power, without its copy's number: " + str(g.tale.best[0]))
	runner.run_effect(g, {"op": "damage", "amount": 9, "target": "enemy_nexus"}, {"sheet_card": "base:bolt"})
	check(g.tale.best[0].get("from", "") == "card:base:bolt", "a spell: " + str(g.tale.best[0]))
	var u = runner.put(g, 0, "base:recruit")
	runner.run_effect(g, {"op": "drain", "amount": 11, "target": "enemy_nexus"}, {"source": u["uid"], "sheet_card": "base:bolt"})
	check(g.tale.best[0].get("from", "") == "card:base:recruit", "a unit's ability is the unit's: " + str(g.tale.best[0]))
	completed = true

func _state(battles):
	var st = {"champion_id": "base:champ_veyra", "adventure": "base:adv_ashen_road", "status": "won", "deck": ["base:recruit", "base:recruit", "base:bolt"], "powers": [],
		"stats": {}, "deck_id": "base:starter_veyra", "share_code": "ABCD-EFGH", "play_ms": 754000}
	for b in battles:
		RunRecap.add_battle(st, b)
	return st

func _entry(st):
	return RunStory.keep(RunRecap.history_entry(st, db, 1766700000), st, db)

func _battle(name, dmg, more = {}):
	var b = {"name": name, "type": "normal", "won": true, "rounds": 5, "dealt": 20, "best_hit": dmg, "cards": 8, "kills": 3, "left": 20, "max": 20,
		"hit": {"dmg": dmg, "from": "card:base:bolt", "round": 4}}
	b.merge(more, true)
	return b

func test_history_keeps_the_best_hit_and_the_form():
	var card = str(db.champions["base:champ_veyra"]["card"])
	var form = str(db.cards[card]["level_up"]["into"])
	var e = _entry(_state([_battle("Moor Hounds", 6), _battle("Iron Warden", 19, {"form": form, "hit": {"dmg": 19, "from": "card:base:recruit", "round": 7}}), _battle("Clockkeeper", 9, {"form": "base:recruit"})]))
	check(e["best_hit"] == {"dmg": 19, "from": "card:base:recruit", "round": 7, "foe": "Iron Warden"}, "the run's biggest hit: " + str(e["best_hit"]))
	check(e["form"] == form, "the form the champion reached, never another unit's: " + str(e["form"]))
	check(e["difficulty"] == int(db.adventures["base:adv_ashen_road"]["difficulty"]) and not e["nightmare"], "how hard the road was")
	check(JSON.parse_string(JSON.stringify(e)) != null, "it can be saved")
	var none = _entry(_state([_battle("Moor Hounds", 0)]))
	check(none["best_hit"].is_empty() and none["form"] == card, "no hit, no level-up: the first card")
	completed = true

# ---------- what the picture says ----------
func test_the_picture_tells_the_run():
	var e = _entry(_state([_battle("Moor Hounds", 6), _battle("Iron Warden", 19, {"hit": {"dmg": 19, "from": "card:base:recruit", "round": 7}})]))
	check(VictoryPicture.can_show(e), "a won run has a picture")
	var f = VictoryPicture.facts(e, db)
	check(f["name"] == "Veyra" and f["epithet"].begins_with("the "), "the name the run earned: %s %s" % [f["name"], f["epithet"]])
	check(f["hit"]["dmg"] == 19 and f["hit"]["name"] == db.cards["base:recruit"]["name"] and f["hit"]["line"] == "against Iron Warden, round 7", "the best hit: " + str(f["hit"]))
	check(f["cards"] == 3 and f["deck"].size() == 2 and f["files"].size() == 2 and f["rims"].size() == 2, "the final deck")
	check(f["code"] == "ABCD-EFGH" and f["stars"] == int(e["difficulty"]) and f["tags"].is_empty(), "the code and the road's stars")
	check(f["stats"].any(func(s): return s == ["TIME", "12:34"]), "the time played: " + str(f["stats"]))
	var line = VictoryPicture.caption(e, db)
	check(line.begins_with("Veyra the ") and line.contains("Best hit: 19.") and line.ends_with("ABCD-EFGH"), "the words sent with it: " + line)
	var hard = e.duplicate(true)
	hard.merge({"nightmare": true, "difficulty": 8, "ascent": 12, "prestige": 3, "floor": 4}, true)
	check(VictoryPicture.tags(hard) == ["NIGHTMARE 8", "ASCENT 12", "GOLD PRESTIGE", "FLOOR 4"] and VictoryPicture.facts(hard, db)["stars"] == 0, "what made it hard: " + str(VictoryPicture.tags(hard)))
	completed = true

func test_older_runs_have_a_picture_too():
	var e = _entry(_state([_battle("Moor Hounds", 13)]))
	for key in ["best_hit", "form", "difficulty", "nightmare", "ascent", "prestige", "deck", "epithet", "code", "seconds"]:
		e.erase(key)
	check(VictoryPicture.can_show(e), "a run from before today still has one")
	var f = VictoryPicture.facts(e, db)
	check(f["hit"] == {"dmg": 13, "name": "", "file": "", "line": ""} and f["art"] != "" and f["deck"].is_empty() and f["code"] == "", "with what it kept: " + str(f["hit"]))
	check(f["stats"].any(func(s): return s[0] == "FOES FELLED"), "and another number for the missing time")
	e["deck"] = [{"id": "gone:card", "n": 2, "new": false}, {"id": "base:bolt", "n": 1, "new": false}]
	check(VictoryPicture.facts(e, db)["cards"] == 1, "cards of a pack that is off are left out")
	e["status"] = "lost"
	check(not VictoryPicture.can_show(e) and not VictoryPicture.can_show({}), "a lost run has none")
	completed = true

func test_every_deck_fits():
	for room in [Vector2(984, 234), Vector2(984, 304)]:
		for n in range(0, 90):
			var d = VictoryPicture.deal(n, room)
			var places = d["cols"] * d["rows"]
			var in_all = d["shown"] + (1 if d["shown"] < n else 0)
			var rows = ceil(in_all / float(max(1, d["cols"])))
			check(in_all <= places and d["cols"] * (d["tile"].x + 8) - 8 <= room.x + 0.1 and rows * (d["tile"].y + 8) - 8 <= room.y + 0.1, "%d tiles stay inside %s: %s" % [n, room, d])
			check(n == 0 or d["tile"].x >= VictoryPicture.TILE_MIN - 0.01, "never too small to see: " + str(d))
			check(n > 40 or d["shown"] == n, "a usual deck is shown whole: %d %s" % [n, d])
	completed = true

func test_titles_keep_the_name():
	check(RunStory.first_name("Marshal Ottavia Linewright") == "Marshal Ottavia" and RunStory.first_name("Queen Isveig of the Long Winter") == "Queen Isveig", "a title is no name")
	check(RunStory.first_name("Corwen and Ilka") == "Corwen and Ilka" and RunStory.first_name("Old Kettu") == "Old Kettu" and RunStory.first_name("Veyra, the Red Vow") == "Veyra", "pairs and short names")
	completed = true

# ---------- the panel ----------
func _named(root, name) -> Variant:
	for i in range(root.get_child_count() - 1, -1, -1):
		var c = root.get_child(i)
		if c.is_queued_for_deletion():
			continue
		if c.name == name:
			return c
		var hit = _named(c, name)
		if hit != null:
			return hit
	return null

func test_won_runs_offer_it():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("run_story")
	var page = _named(ui.screen_root, "XpResults")
	check(_named(page, "EndRunCopyCode") == null, "the code went into the panel: no button more than before")
	_named(page, "EndRunShare").pressed.emit()
	var p = _named(ui.screen_root, "ShareWin")
	check(p != null and p.entry["status"] == "won" and p.shape == "wide", "the panel opens, wide on a PC")
	check(p.parts["save"].disabled and not p.parts.has("share"), "nothing to save before the picture is painted, and no share sheet on a PC")
	p.parts["code"].pressed.emit()
	check(ui.copied_code == p.entry["code"] and ui.copied_code != "", "the code is still one press away")
	p.take(Image.create(64, 36, false, Image.FORMAT_RGB8))
	check(not p.parts["save"].disabled and p.preview.texture != null, "then it shows and can be saved")
	p.show_shape("tall")
	check(p.parts["save"].disabled and p._view.size == Vector2i(1080, 1350), "the other shape is painted when asked for")
	p.take(Image.create(40, 50, false, Image.FORMAT_RGB8))
	p.show_shape("wide")
	check(not p.parts["save"].disabled and p._view == null, "each shape is painted once")
	p._saved({"ok": true, "path": "/tmp/x.jpg", "text": "Saved in /tmp."})
	check(p.parts["save"].text == "SHOW IN FOLDER" and p.status.text == "Saved in /tmp.", "saved: the button leads there")
	p.show_shape("tall")
	check(p.parts["save"].text == "SAVE PICTURE", "the other shape is not saved yet")
	p._saved({"ok": false, "path": "", "text": "No room."})
	check(p.parts["save"].text == "SAVE PICTURE" and p.status.text == "No room.", "a save that failed says so and can be tried again")
	p.close()
	ShareWin.last_shape = ""
	completed = true

func test_lost_runs_keep_their_code():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("run_story_lost")
	var page = _named(ui.screen_root, "XpResults")
	check(_named(page, "EndRunShare") == null and _named(page, "EndRunCopyCode") != null, "a lost run copies its code as before")
	completed = true

func test_past_wins_offer_it_too():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("run_story_history")
	var b = _named(ui.screen_root, "RunShareWin")
	check(b != null, "Battles > Runs offers it on a won run")
	b.pressed.emit()
	var p = _named(ui.screen_root, "ShareWin")
	check(p != null and p.entry == ui.run_history.runs[0], "with that run's story")
	ShareWin.last_shape = ""
	completed = true

# ---------- the way out ----------
func _picture():
	var img = Image.create(20, 25, false, Image.FORMAT_RGB8)
	img.fill(Color.RED)
	return img

func test_files():
	var name = PictureShare.file_name("Dr. Ignatius: \"Pike\"", 1766700000)
	check(name == "Realmsworn Dr Ignatius Pike 2025-12-25 22.00.00.jpg", "a name every system takes: " + name)
	check(PictureShare.file_name("", 0).begins_with("Realmsworn victory "), "a run without a name")
	var dir = ProjectSettings.globalize_path("user://test_pictures")
	var path = dir.path_join("a/b.jpg")
	check(PictureShare.write(path, _picture().save_jpg_to_buffer(0.9)) and Image.load_from_file(path).get_size() == Vector2i(20, 25), "the file is a whole picture")
	check(not PictureShare.write("/proc/no/such/b.jpg", PackedByteArray([1])), "a folder that takes nothing says so")
	DirAccess.remove_absolute(path)
	completed = true

# Stands in for every Java object the code touches: it writes down what it is asked.
class Java extends RefCounted:
	var log = []
	var SDK_INT = 34
	var fail = ""        # the call that throws
	var thrown = null
	var written = PackedByteArray()
	class Thrown extends RefCounted:
		func toString():
			return "java.io.IOException"
	func _did(what, more = null) -> Variant:
		log.append(what if more == null else "%s %s" % [what, more])
		if what == fail:
			thrown = Thrown.new()
			return null
		return self
	func get_exception() -> Variant:
		var t = thrown
		thrown = null
		return t
	func wrap(_n): return self
	func getActivity(): return self
	func getContentResolver(): return self
	func getPackageName(): return "a.b"
	func ContentValues(): return self
	func put(k, v): _did("put", "%s=%s" % [k, v])
	func parse(u): return _did("parse", u)
	func insert(_u, _v): return _did("insert")
	func openOutputStream(_u): return _did("open")
	func write(b):
		written = b
		_did("write")
	func close(): _did("close")
	func delete(_u, _w, _a): _did("delete")
	func File(p): return _did("file", p)
	func getUriForFile(_c, who, _f): return _did("lend", who)
	func Intent(a): return _did("intent", a)
	func setType(t): _did("type", t)
	func putExtra(k, _v): _did("extra", k)
	func newRawUri(_l, _u): return self
	func setClipData(_c): _did("clip")
	func addFlags(n): _did("flags", n)
	func createChooser(_i, _t): return self
	func startActivity(_i): _did("start")

func _on_phone(fail = "") -> Java:
	var j = Java.new()
	j.fail = fail
	PictureShare.wrapper = j
	PictureShare.runtime = j
	return j

func test_phone_gallery():
	var j = _on_phone()
	var r = PictureShare.save(_picture(), "x.jpg")
	check(r["ok"] and r["path"] == "" and r["text"].contains("gallery"), "saved in the gallery: " + str(r))
	check(j.log.has("put _display_name=x.jpg") and j.log.has("put relative_path=Pictures/Realmsworn") and j.log.has("close") and not j.log.has("delete"), "with its name and album: " + str(j.log))
	var back = Image.new()
	check(back.load_jpg_from_buffer(j.written) == OK and back.get_size() == Vector2i(20, 25), "the whole picture")
	for call in ["open", "write"]:
		j = _on_phone(call)
		r = PictureShare.save(_picture(), "x.jpg")
		check(not r["ok"] and j.log.has("delete"), "a phone that refuses (%s) keeps no empty picture: %s" % [call, j.log])
	j = _on_phone("insert")
	check(not PictureShare.save(_picture(), "x.jpg")["ok"], "a phone that refuses at once")
	j.SDK_INT = 26
	check(PictureShare.needs_picker(), "phones before Android 10 are asked where to")
	PictureShare.wrapper = null
	PictureShare.runtime = null
	check(not PictureShare.can_share() and not PictureShare.needs_picker(), "a PC has neither")
	completed = true

func test_phone_share_sheet():
	var j = _on_phone()
	for i in range(5):
		check(PictureShare.share(_picture(), "share%d.jpg" % i, "Best hit") == "", "the share sheet opens")
	check(j.log.has("lend a.b.fileprovider") and j.log.has("type image/jpeg") and j.log.has("extra android.intent.extra.STREAM") and j.log.has("extra android.intent.extra.TEXT") and j.log.has("flags 1") and j.log[-1] == "start", "the picture and the words, lent to one app: " + str(j.log.slice(-12)))
	check(DirAccess.get_files_at(PictureShare.LEND).size() == PictureShare.LEND_KEEP, "old copies are cleared away")
	for call in ["lend", "start"]:
		j = _on_phone(call)
		check(PictureShare.share(_picture(), "share.jpg", "") != "", "a phone that will not (%s) says so" % call)
	# the panel on a phone
	j = _on_phone()
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("run_story")
	var p = ShareWin.open_run(ui, ui.run.state)
	p.take(_picture())
	p.parts["share"].pressed.emit()
	check(j.log[-1] == "start" and p.status.text == "", "SHARE opens it from the panel")
	p.parts["save"].pressed.emit()
	check(p.parts["save"].text == "SAVED" and p.status.text.contains("gallery"), "SAVE PICTURE puts it in the gallery")
	PictureShare.wrapper = null
	PictureShare.runtime = null
	ShareWin.last_shape = ""
	for f in DirAccess.get_files_at(PictureShare.LEND):
		DirAccess.remove_absolute(PictureShare.LEND.path_join(f))
	completed = true
