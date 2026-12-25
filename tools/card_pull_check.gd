extends "res://tools/hand_drag_check.gd"
# Dev tool: checks with real input that a dragged card is pulled to where it goes (src/ui/card_pull.gd) and lands with
# its region's sound (src/ui/land_sounds.gd): a unit's place lights up, the row makes room, the card is drawn in and
# then really lands on that place; a landmark too; a spell let go beside its target still hits it, further off it goes
# back to the hand.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/card_pull_check.gd -- [touch] [phone] [upright] [size=<w>x<h>] [shots=<dir>]
# shots=<dir> saves pull_<what>.png of each held card. Prints "card pull check: N failures".
const LandSounds = preload("res://src/ui/land_sounds.gd")

const UNIT = "base:glacier_titan"
const LANDMARK = "base:rime_hourglass"
const SPELL = "base:bolt"

var step = 0
var due = 40        # the frame the next step runs on
var was = {}        # what a step leaves for the next one
var heard_at = {}   # sound -> msec it was first heard since `since`
var since = 0

func _initialize():
	super()
	if OS.get_cmdline_user_args().has("upright"):
		DisplayServer.window_set_size(Vector2i(1080, 2400))
		root.size = Vector2i(1080, 2400)
		root.content_scale_size = TouchInput.layout_size(Vector2i(1080, 2400))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("size="):
			root.size = Vector2i(int(a.get_slice("=", 1).get_slice("x", 0)), int(a.get_slice("x", 1)))
			DisplayServer.window_set_size(root.size)
	root.get_child(root.get_child_count() - 1).visible = false   # (the pointer's ring would hide what is checked)

func _picture(what):
	if shots != "":
		root.get_texture().get_image().save_png("%s/pull_%s.png" % [shots, what])

func _place_of(uid) -> Rect2:
	var w = ui.target_widgets.get(uid)
	return Rect2(w.get_global_rect().position, w.size) if is_instance_valid(w) else Rect2()

# Moves the pointer there over some frames (a jump would be one motion event).
func _glide(to, frames):
	var from = pointer
	for i in range(1, frames + 1):
		var k = float(i) / frames
		plan.append([frame + i, func(): move(from.lerp(to, k))])

func _steps() -> Array:
	return [
		[func():   # pick the unit up and bring it near its place, not onto it
			var place = ui.landing_place(ui.game.players[ui.ME]["hand"].find(UNIT))
			check(place.get("slot", false) and place["moves"].size() == 3, "the row has a place for a fourth unit")
			was["place"] = place["rect"]
			was["gap"] = _row_xs()
			press(_hand_widget(UNIT).get_global_rect().get_center(), true)
			_glide(place["rect"].get_center() + Vector2(70, 30), 24), 70],
		[func():
			var aim = ui.aim
			var bare = (pointer - aim.grab + aim.drag_w.size / 2.0).distance_to(was["place"].get_center())
			var held = (aim._place(aim.drag_w) + aim.drag_w.size / 2.0).distance_to(was["place"].get_center())
			check(held < bare * 0.75, "held near its place it is drawn in (%.0f px away instead of %.0f)" % [held, bare])
			check(aim.pull.near > 0.95, "its place is lit")
			var xs = _row_xs()
			check(xs.all(func(x): return x < was["gap"][xs.find(x)] - 10.0), "the others have moved over (%s from %s)" % [xs, was["gap"]])
			_picture("unit")
			since = Time.get_ticks_msec()
			heard_at = {}
			press(pointer, false), 150],
		[func():
			var u = ui.game.players[ui.ME]["board"][-1]
			check(u["card"] == UNIT, "letting go plays it")
			var r = _place_of(u["uid"])
			check(r.get_center().distance_to(was["place"].get_center()) < 5.0, "it lands on the place that was lit (%s, lit %s)" % [r, was["place"]])
			var name = LandSounds.name_of("Frostmere", 3)
			check(heard_at.has(name) and heard_at.has("land_3"), "it is heard landing in its region's sound (%s)" % [heard_at])
			check(heard_at.has(name) and heard_at[name] > 250, "as it hits the table, not as it leaves the hand")
			check(heard_at.has("theme:Frostmere"), "with the region's accent")
			_picture("unit_down")
			var place = ui.landing_place(ui.game.players[ui.ME]["hand"].find(LANDMARK))
			was["place"] = place["rect"]
			press(_hand_widget(LANDMARK).get_global_rect().get_center(), true)
			_glide(place["rect"].get_center() + Vector2(-60, 20), 20), 60],
		[func():
			_picture("landmark")
			since = Time.get_ticks_msec()
			heard_at = {}
			press(pointer, false), 150],
		[func():
			var l = ui.game.players[ui.ME]["landmarks"]
			check(l.size() == 1, "the landmark is played")
			if l.size() == 1:
				var r = _place_of(l[0]["uid"])
				check(r.get_center().distance_to(was["place"].get_center()) < 5.0, "it lands on its lit place (%s, lit %s)" % [r, was["place"]])
			check(heard_at.has(LandSounds.name_of("Frostmere", 0)) and heard_at.has("land_0"), "and is heard landing (%s)" % [heard_at])
			var foe = ui.game.players[ui.FOE]["board"][-1]
			was["foe"] = foe["uid"]
			was["health"] = ui.game.health_of(foe)
			var r = _place_of(foe["uid"])
			press(_hand_widget(SPELL).get_global_rect().get_center(), true)
			_glide(Vector2(r.end.x + 90, r.get_center().y), 20), 50],
		[func():
			check(ui.aim._magnet == -1, "far from a target the arrow is free")
			press(pointer, false), 20],
		[func():
			check(ui.game.players[ui.ME]["hand"].has(SPELL), "let go there the spell stays in the hand")
			var r = _place_of(was["foe"])
			press(_hand_widget(SPELL).get_global_rect().get_center(), true)
			_glide(Vector2(r.end.x + 22, r.get_center().y), 20), 50],
		[func():
			check(ui.aim._magnet == was["foe"] and ui.aim.hot_uid == was["foe"], "just beside it the arrow takes hold of it")
			_picture("spell")
			press(pointer, false), 40],
		[func(): _picture("throw"), 80],
		[func():
			check(not ui.game.players[ui.ME]["hand"].has(SPELL), "and letting go casts it")
			var foe = ui.game.players[ui.FOE]["board"].filter(func(u): return u["uid"] == was["foe"])
			check(foe.is_empty() or ui.game.health_of(foe[0]) < was["health"], "on that target")
			print("card pull check: %d failures" % failures)
			quit(1 if failures > 0 else 0), 0],
	]

func _row_xs() -> Array:
	return ui.board_rows[ui.ME].get_children().map(func(c): return round(c.get_global_rect().get_center().x))

var _seen = 0
func _process(_delta):
	frame += 1
	if frame == 3:
		ui.profile["settings"]["enemy_pace"] = "slow"
		ui.start_game("base:enc_hours", 21)
		ui._on_confirm_mulligan()
	if frame == 10:
		var g = ui.game
		g.players[ui.ME]["hand"] = [LANDMARK, SPELL, UNIT, "base:wisp"]
		g.players[ui.ME]["mana"] = 20
		for p in range(2):
			for i in range(3):
				g.summon(p, "base:recruit" if p == 0 or i < 2 else "base:hill_giant" if g.db.cards.has("base:hill_giant") else "base:frost_colossus")
		g.events.clear()
		g.stack.clear()
		g.phase = "main"
		g.priority = ui.ME
		g.players[ui.ME]["mana"] = 20
		ui._refresh()
	if ui.sound != null and since > 0:
		for name in ui.sound.played:
			if not heard_at.has(name) and ui.sound.heard > _seen:
				heard_at[name] = Time.get_ticks_msec() - since
		_seen = ui.sound.heard
	for p in plan:
		if p[0] == frame:
			p[1].call()
	if frame == due:
		if ui.game.priority != ui.ME:
			ui.game.priority = ui.ME   # (whatever the enemy does is not looked at here)
		var steps = _steps()
		ui.sound.played.clear()
		var wait = steps[step][1]
		steps[step][0].call()
		step += 1
		due = frame + wait
	return false
