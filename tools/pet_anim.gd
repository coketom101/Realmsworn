extends SceneTree
# Dev tool: a short clip of pets (and Posy) moving through their moods, drawn the way the game draws them
# (PetArt.draw for pets, the real Cheerleader node for Posy). Writes PNG frames; make a video with ffmpeg.
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/pet_anim.gd -- <frames dir> [kinds=posy,pebble,harry]
#   [cell=360] [fps=20] [code]      (code: the code drawings instead of the painted frames)
const PetArt = preload("res://src/ui/pet_art.gd")
const PetSprites = preload("res://src/ui/pet_sprites.gd")
const Pets = preload("res://src/progression/pets.gd")
const Cheerleader = preload("res://src/ui/cheerleader.gd")

# [mood, from second, to second]; happy and pet are set off again every RETRIGGER seconds so they keep going
const PET_PLAN = [["", 0.0, 3.0], ["happy", 3.0, 5.0], ["pet", 5.0, 6.6], ["trick", 6.6, 8.6], ["sad", 8.6, 11.0],
	["sleep", 11.0, 13.6], ["", 13.6, 15.0]]
const POSY_PLAN = [["", 0.0, 3.0], ["cheer", 3.0, 5.0], ["dance", 5.0, 7.0], ["shield", 7.0, 8.6], ["sad", 8.6, 11.0],
	["think", 11.0, 13.6], ["", 13.6, 15.0]]
const SHOWN = {"": "idle", "pet": "petted", "sleep": "asleep", "think": "giving a hint", "shield": "Heart Shield", "dance": "you won!"}
const RETRIGGER = 1.2
const LENGTH = 15.0

var out = "user://pet_anim"
var kinds = ["posy", "pebble", "harry"]
var cell = 360
var fps = 20
var frame = -2
var sub: SubViewport
var stage: Stage
var posy = null

class Stage extends Control:
	var kinds = []
	var cell = 360
	var t = 0.0
	var labels = {}
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#070a1c"))
		var font = ThemeDB.fallback_font
		for i in range(kinds.size()):
			var r = Rect2(Vector2(i * cell, 0), Vector2(cell, cell))
			draw_rect(r.grow(-4), Color("#0d1230"))
			var kind = kinds[i]
			if kind != "posy":
				var p = _pose(t, i)
				PetArt.draw(self, kind, r.grow(-cell * 0.08), p)
			var name = "Posy" if kind == "posy" else str(Pets.entry(kind).get("name", kind))
			draw_string(font, Vector2(r.position.x, cell + 30), name, HORIZONTAL_ALIGNMENT_CENTER, cell, 24, Color("#f2e6c8"))
			draw_string(font, Vector2(r.position.x, cell + 58), labels.get(kind, ""), HORIZONTAL_ALIGNMENT_CENTER, cell, 18, Color("#9fb0d8"))

	func _pose(now, i) -> Dictionary:
		for step in PET_PLAN:
			if now >= step[1] and now < step[2]:
				var mood = step[0]
				var since = now - step[1]
				if mood in ["happy", "pet"]:
					since = fmod(since, RETRIGGER)
				var k = 1.0 if mood == "sleep" else clamp(1.0 - since / float(Pets.MOOD_FOR.get(mood, 1.5)), 0.0, 1.0)
				if mood == "trick":
					k = 1.0
				labels[kinds[i]] = SHOWN.get(mood, mood)
				return {"t": now, "mood": mood, "k": k, "mt": since, "still": false, "seed": float(i)}
		return {"t": now, "mood": "", "k": 0.0, "mt": 0.0, "still": false, "seed": float(i)}

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kinds="):
			kinds = Array(a.substr(6).split(","))
		elif a.begins_with("cell="):
			cell = int(a.substr(5))
		elif a.begins_with("fps="):
			fps = int(a.substr(4))
		elif a == "code":
			PetSprites.on = false
		else:
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	sub = SubViewport.new()
	sub.size = Vector2i(cell * kinds.size(), cell + 72)
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub.transparent_bg = false
	root.add_child(sub)
	stage = Stage.new()
	stage.kinds = kinds
	stage.cell = cell
	stage.size = Vector2(sub.size)
	sub.add_child(stage)
	var at = kinds.find("posy")
	if at >= 0:
		posy = Cheerleader.new(null)
		posy.set_process(false)
		posy.visible = true
		var sc = cell / Cheerleader.SIDE * 0.5
		posy.scale = Vector2(sc, sc)
		posy.position = Vector2(at * cell + (cell - Cheerleader.SIDE * sc) / 2.0, cell * 0.38)
		stage.add_child(posy)

func _set_posy(now):
	if posy == null:
		return
	posy.t = now
	for step in POSY_PLAN:
		if now >= step[1] and now < step[2]:
			var mood = step[0]
			var since = now - step[1]
			if mood == "cheer":
				since = fmod(since, RETRIGGER)
			posy.mood = "" if mood == "cheer" else mood
			posy.mood_t = now - since
			if mood in ["cheer", "dance", "shield"]:
				posy.cheer_t = now - since
			elif mood == "":
				posy.cheer_t = -10.0
			stage.labels["posy"] = {"cheer": "cheering", "": "idle"}.get(mood, SHOWN.get(mood, mood))
			break
	posy.queue_redraw()

func _process(_delta):
	# frame n is drawn on one step and saved on the next (the viewport renders in between)
	if frame >= 0:
		sub.get_texture().get_image().save_png("%s/f%04d.png" % [out, frame])
	frame += 1
	var now = frame / float(fps)
	if now >= LENGTH:
		print("wrote %d frames to %s" % [frame, out])
		quit()
		return false
	stage.t = max(0.0, now)
	_set_posy(max(0.0, now))
	stage.queue_redraw()
	return false
