extends SceneTree
# Dev tool: records keyword moments (src/ui/keyword_moments.gd) as PNG frames: a fight where Barrier, Tough,
# Overwhelm, Lifesteal, Quick Attack, Double Attack and Fury all do their job, then a spell round with
# Frostbite, Stun and keyword abilities (Bloom) going off.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/keyword_moments_frames.gd -- <out dir> [WxH]
const SLOW = 0.25
var ui
var frames = 0
var out = "user://kw_moments"
var view = Vector2i(1280, 800)

func _initialize():
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1 and "x" in args[1]:
		view = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
		DisplayServer.window_set_size(view)
		root.content_scale_size = view
	DirAccess.make_dir_recursive_absolute(out)
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _card(id, name, power, health, kws, extra = {}):
	var c = {"id": id, "name": name, "type": "unit", "cost": 3, "power": power, "health": health, "keywords": kws, "abilities": [], "text": ""}
	c.merge(extra, true)
	ui.db.cards[id] = c
	return id

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.start_game("base:enc_hours", 21)
		ui._on_confirm_mulligan()
		ui.profile["settings"]["enemy_pace"] = "instant"
		var g = ui.game
		var me = ui.ME
		var foe = ui.FOE
		for p in [me, foe]:
			g.players[p]["board"] = []
			g.players[p]["hand"] = []
		# borrow existing pictures so the cards look real
		var a1 = g.summon(me, _card("demo:crusher", "Crusher", 7, 6, ["overwhelm", "lifesteal"], {"art": {"image": ""}}))
		var a2 = g.summon(me, _card("demo:dart", "Dart", 3, 3, ["quick_attack", "fury"]))
		var a3 = g.summon(me, _card("demo:twin", "Twinblade", 2, 4, ["double_attack"]))
		var b1 = g.summon(foe, _card("demo:wall", "Warded Wall", 2, 4, ["barrier"]))
		var b2 = g.summon(foe, _card("demo:oak", "Oakhide", 1, 5, ["tough"]))
		var b3 = g.summon(foe, _card("demo:runt", "Runt", 1, 2, []))
		g.events.clear()
		g.phase = "main"
		g.priority = me
		g.players[me]["attack_token"] = true
		ui._refresh()
		set_meta("units", [a1, a2, a3, b1, b2, b3])
	if frames == 14:
		var g = ui.game
		var u = get_meta("units")
		Engine.time_scale = SLOW
		g.apply({"type": "attack", "player": ui.ME, "attackers": [{"attacker": u[0]["uid"]}, {"attacker": u[1]["uid"]}, {"attacker": u[2]["uid"]}]})
		g.apply({"type": "block", "player": ui.FOE, "blocks": {u[0]["uid"]: u[5]["uid"], u[1]["uid"]: u[3]["uid"], u[2]["uid"]: u[4]["uid"]}})
		ui._refresh()
	if frames == 20:
		ui._do({"type": "pass", "player": ui.ME})
	if frames >= 21 and frames <= 140 and frames % 3 == 0:
		root.get_texture().get_image().save_png("%s/f%03d.png" % [out, frames])
	if frames > 141:
		quit()
	return false
