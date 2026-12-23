extends RefCounted
# The adventure map page: the map with its stops, roads, fog and champion token, the map's bars and zoom buttons,
# stop names and details, the TRAVEL card, the enemy side panel (stop preview), trial badges, the token's walk and
# entering a stop. Split out of src/ui/adventure_screens.gd (refactor, 2026-12-18); AdventureScreens loads it on first
# use and forwards its calls here. `host` is the AdventureScreens (its vars stay there: map_token, map_centers,
# token_walking, last_walk ...), `ui` the running main.gd; AdventureScreens' constants are read as Host.<NAME>.
const Host = preload("res://src/ui/adventure_screens.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const BountyUI = preload("res://src/ui/bounty_ui.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const Giants = preload("res://src/adventure/giants.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const CardView = preload("res://src/ui/card_view.gd")
const Heist = preload("res://src/adventure/heist.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const HunterUI = preload("res://src/ui/hunter_ui.gd")
const RivalUI = preload("res://src/ui/rival_ui.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const MapFog = preload("res://src/adventure/map_fog.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const MapLand = preload("res://src/ui/map_land.gd")
const MapMovers = preload("res://src/ui/map_movers.gd")
const MapPan = preload("res://src/ui/map_pan.gd")
const MapView = preload("res://src/ui/map_view.gd")
const Journey = preload("res://src/ui/drama/journey.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const NightUI = preload("res://src/ui/night_ui.gd")
const NodeButton = preload("res://src/ui/node_button.gd")
const PetScript = preload("res://src/ui/pet.gd")
const RunPacing = preload("res://src/adventure/run_pacing.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const StopGuide = preload("res://src/progression/stop_guide.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

var ui
var host:
	get: return ui.adventure_ui

func _init(screens):
	ui = screens.ui

# ---------- map ----------
func show_map():
	var parts = host._layout("Map", true)
	var main = parts[0]
	host.map_token = null
	host.token_walking = false
	var open = host.run().available_nodes()
	# what to do and the hint for hidden stops share one line where the page is wide (the road gets the height)
	var lines = main
	if not (UITheme.upright and UITheme.phone_pages):
		lines = HBoxContainer.new()
		lines.name = "MapLines"
		lines.add_theme_constant_override("separation", 18)
		main.add_child(lines)
	var ask_row = lines
	if lines == main and (MapHunter.active(host.run().state) or RoadRival.active(host.run().state) or Heist.on(host.run().state)):   # upright phones: the Hunter's or the rival's chip (or a heist's alarm) stands beside the question
		ask_row = HBoxContainer.new()
		main.add_child(ask_row)
	var ask = ui._add_label(ask_row, "Choose your next stop." if not open.is_empty() else "", 15, ui.PROMPT_COLOR)
	if lines != main:
		ask.autowrap_mode = TextServer.AUTOWRAP_OFF
	elif ask_row != main:
		ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_chaser_chip(ask_row)
	if ui.run != null and ui.run.state.has("dark"):
		ui.dark_ui().add_chip(ask_row)
	var light = ask_row   # when night falls or dawn comes (src/ui/night_ui.gd)
	if lines == main and ask_row != main:
		light = HBoxContainer.new()   # upright phones: the chaser's chip has the question's row
		main.add_child(light)
	elif lines == main:
		light = null
	if light != null:
		NightUI.add_chip(host, light)
	elif DayNight.forecast(host.run()) != "":
		ask_row = HBoxContainer.new()
		main.add_child(ask_row)
		main.move_child(ask_row, ask.get_index())
		ask.reparent(ask_row)
		ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		NightUI.add_chip(host, ask_row)
	var turned = NightUI.change(host.run())
	if turned != "" and ui.toasts != null:
		ui.toasts.say(turned)
	var bounty = Bounties.map_text(host.run())   # fresh tracks on this road, or how the hunt stands
	if bounty != "":
		var tracks = ui._add_label(lines, bounty, 14, BountyUI.GREEN)
		tracks.name = "BountyLine"
		if lines != main:   # beside the question: a wrapping label would be squeezed to a letter a line
			tracks.autowrap_mode = TextServer.AUTOWRAP_OFF
	if host.run().can_claim_comeback():
		var cb = UITheme.primary(ui._add_button(main, "Claim your comeback boon: a free power", host._on_comeback))
		cb.name = "ComebackBoon"
		cb.tooltip_text = "Your last adventure with this champion ended early. Choose a power for this one."
	if str(host.run().state.get("notice", "")) != "":
		ui._add_label(main, str(host.run().state["notice"]), 14, UITheme.GOLD_BRIGHT).name = "RunNotice"
	# Hints for hidden stops (at most two; stops hidden behind another hidden stop give none).
	var hints = []
	for n in host.run().adventure()["nodes"]:
		if host.run().is_hidden(n) and hints.size() < 2:
			var behind = n.get("secret", {}).get("visited", []).any(func(v): return host.run().node(v) != null and host.run().node(v).has("secret"))
			var h = host.run().secret_hint(n)
			if not behind and h != "" and not hints.has(h):
				hints.append(h)
	# one line for both (2.6 playtest, Thomas: the map's text repeated itself, two lines saying the same first half)
	if not hints.is_empty():
		var hint = ui._add_label(lines, host.secret_hint_line(hints), 13, Color(0.78, 0.6, 1.0))
		hint.name = "SecretHint"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# the map sits on a glass panel under a section title, like the run panel beside it
	# PoC's map (2026-12-08): the road fills the page on the painted backdrop, no box around it
	var panel = PanelContainer.new()
	panel.name = "MapPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	main.add_child(panel)
	var inner = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	# The map is bigger than its panel: MapPan moves it under the mouse or a finger and zooms it. It opens centred
	# on the stops you can go to next, at the zoom you last used.
	var pan = MapPan.new()
	pan.name = "MapPan"
	inner.add_child(pan)
	var view = MapView.new()
	var nodes = host.run().adventure()["nodes"].filter(func(n): return not host.run().is_hidden(n))
	var dir = host.map_dir()
	var centers = host.map_centers_for(nodes, host.run().adventure(), dir)
	var extent = Vector2.ZERO
	for id in centers:
		extent = extent.max(centers[id] + Host.NODE_SIZE / 2 + Host.MAP_PAD)
	if dir == "up":
		extent.y += 150.0   # the road starts at the bottom: room to scroll its first stops above the champion chip
		pan.foot_cover = 130.0   # ...and "you are here" opens in the middle of the part above it
	pan.zoom = clamp(ui.map_zoom if ui.map_zoom > 0.0 else host.auto_map_zoom(extent, dir), MapPan.ZOOM_MIN, MapPan.ZOOM_MAX)
	pan.set_content(view, extent)
	var night_sky = NightUI.add_sky(host.run(), pan, nodes, centers, dir)
	pan.zoom_changed = func(z): ui.map_zoom = z
	# "You are here": the middle of where you stand and the stops you can go to next. The map opens there; after a
	# stop it starts where the last map was and glides over, and Back to me returns there after looking around.
	var here = []
	for id in open:
		if centers.has(id):
			here.append(centers[id])
	if centers.has(host.run().state.get("position", "")):
		here.append(centers[host.run().state["position"]])
	if not here.is_empty():
		var lo = here[0]
		var hi = here[0]
		for c in here:
			lo = lo.min(c)
			hi = hi.max(c)
		var back = UITheme.primary(Button.new())
		back.name = "BackToMe"
		back.add_theme_font_size_override("font_size", UITheme.fs(13))
		back.text = "BACK TO ME"
		back.tooltip_text = "Centre the map on where you are."
		back.focus_mode = Control.FOCUS_NONE
		back.size = Vector2(132, 44 if UITheme.touch else 34)
		pan.set_home_button(back)
		var key = "%s|%s" % [host.run().state.get("adventure", ""), host.run().state.get("seed", 0)]
		pan.smooth = not UITheme.reduced_motion and ui.effects_level() != "off"
		pan.open_on((lo + hi) / 2, ui.map_last.get("offset") if ui.map_last.get("key", "") == key else null)
		pan.moved = func(o): ui.map_last = {"key": key, "offset": o}
	var done = host.run().state["completed"]
	var walked = []   # the roads you came along (they keep your footprints)
	for n in nodes:
		for nxt in n["next"]:
			if not centers.has(nxt):
				continue   # a secret stop that is still hidden
			var travelled = done.has(n["id"]) and (done.has(nxt) or open.has(nxt))
			var color = Color(0.89, 0.72, 0.35) if travelled else Color(0.45, 0.52, 0.85, 0.55)
			view.lines.append([centers[n["id"]], centers[nxt], color, 3.0 if travelled else 1.5, 1 if dir == "up" else 0])
			if done.has(n["id"]) and done.has(nxt):
				walked.append([centers[n["id"]], centers[nxt]])
	Journey.prints(ui, view, walked, 1 if dir == "up" else 0, _land())
	Journey.weather(pan, hash(host.run().state.get("seed", 0)), _land(), Journey.far(nodes, str(host.run().state.get("position", ""))))
	var gone = host.run().state.get("rival", {}).get("gone", {})
	var fog = MapFog.fogged(host.run().adventure(), host.run().state) if ui.has_method("map_fog_on") and ui.map_fog_on() else {}
	_lay_land(pan, view, nodes, centers, extent, dir, fog, night_sky)
	for n in nodes:
		var state = "open" if open.has(n["id"]) else ("done" if done.has(n["id"]) else "locked")
		if fog.has(str(n["id"])) and state == "locked":   # map fog: too far ahead to see
			var fb = NodeButton.new()
			fb.name = "Stop_" + str(n["id"]).validate_node_name()
			fb.set_meta("fogged", true)
			fb.setup("fog", "locked", "UNKNOWN", "", 24.0)
			fb.position = centers[n["id"]] - fb.center()
			host._hover(fb, "Too far ahead to see. Come closer to find out what waits here (champion levels raise your map sight: %d steps)." % MapFog.sight(host.run().state))
			view.add_child(fb)
			continue
		if n["id"] == host.run().state.get("position", "") and not open.has(n["id"]):
			state = "current"
		var b = NodeButton.new()
		b.name = "Stop_" + str(n["id"]).validate_node_name()
		var giant = not Giants.of_enemy(n.get("enemy")).is_empty()   # a giant boss: a bigger stop in a ring of stones
		var label = ("SECRET " + host.node_label(n).to_upper()) if n.has("secret") else host.node_label(n)
		b.setup(Host.NODE_GLYPHS.get(n["type"], "battle"), state, label, n.get("name", ""),
			36.0 if giant else 30.0 if n["type"] == "boss" or n.has("secret") else 24.0)
		b.giant = giant
		var fx = host.run().node_effect(n)
		if fx != "" and state != "done":
			b.mark = host.db().ability_source(fx)["name"]
		b.tier = host.run().stop_tier(n)
		b.golden = state != "done" and Host.Gilded.is_golden(host.run(), n)   # a golden foe (src/adventure/gilded.gd)
		b.grudge = typeof(n.get("grudge")) == TYPE_DICTIONARY and state != "done"   # a red claw mark (grudge foes)
		if state == "open" and host.run().trial_for(n) != "":
			b.trial = "taken" if host.run().trial_taken(n) else "offered"   # an amber trial badge (battle trials)
		if state != "done" and host.run().portent_for(n) != "":
			b.portent = true   # a blue badge: a portent, a rule both sides play under (src/adventure/portents.gd)
		if state != "done" and host.run().battlefield_for(n) != "":
			b.ground = Battlefield.kinds(host.run().battlefield_for(n))   # its lanes burn, freeze or flood
		var mission = host.run().mission_for(n) if state != "done" else {}
		if not mission.is_empty():
			b.mission = AdventureFeel.MissionUI.colour(mission["kind"])   # a flag: a battle with a mission (src/adventure/missions.gd)
		b.monster = state != "done" and host.run().monster_for(n) != ""   # a green claw: a wild monster joins (src/adventure/monsters.gd)
		if n["type"] in ["encounter", "elite", "boss"]:   # battles show the face of who you meet there
			var face = AdventureFeel.enemy_art(host.db(), n)
			if face != "":
				b.picture = ui.CardWidget.card_texture(face, 128, false)
		b.tracks = Bounties.tracks_at(host.run().state, n["id"]) != ""   # a green paw: fresh tracks (src/progression/bounties.gd)
		b.claimed = gone.has(str(n["id"]))   # the rival took this stop: their pennant (src/adventure/road_rival.gd)
		b.position = centers[n["id"]] - b.center()
		if state == "open":
			b.set_meta("primary", 2)   # the keyboard starts on the next stop to take (KeyNav; over DECK & POWERS)
		b.pressed.connect(host._on_stop.bind(n["id"]))
		host._hover(b, host.node_details(n))
		if AdventureFeel.previews(n) and state != "done":
			b.set_meta("preview_stop", str(n["id"]))   # hold (phone) or right-click (PC): its preview, open or not
		view.add_child(b)
		if b.trial != "":
			view.add_child(host._trial_badge(b, str(n["id"])))
	# a way to give up the run, under the map (asks first: main.ask_abandon_run; Thomas, 2.2 playtest). Guided runs
	# have their own Skip tutorial in the coach's box.
	if not host.run().state.has("guided") and not host.run().is_over():
		var foot = host.page_footer()
		var row = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		foot.add_child(row)
		if lines != main and _chaser_chip(row) != null:   # the Hunter's or the rival's chip, clear of the zoom buttons at its left
			var before = Control.new()
			before.custom_minimum_size.x = 124
			row.add_child(before)
			row.move_child(before, 0)
			var gap = Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(gap)
		HeistUI.add_exit(host, row)   # a heist: leave now with what you have
		# the quick power switch (power dials, Thomas 2026-12-09: Balanced any time, from the next battle on)
		var pw = ui._add_button(row, "POWER: " + ui.power_preset_name().to_upper(), func():
			ui.toggle_balanced()
			host.show_map())
		pw.name = "MapPowerSwitch"
		pw.flat = true
		pw.focus_mode = Control.FOCUS_NONE
		pw.tooltip_text = "Tap to switch between Balanced (fair fights, +25% XP and gold) and Power Fantasy, from the next battle on. More choices in Settings > Power."
		pw.add_theme_font_size_override("font_size", UITheme.fs(12))
		pw.add_theme_color_override("font_color", UITheme.GOLD_DIM)
		pw.custom_minimum_size = Vector2(150, 44 if UITheme.touch else 26)
		var ab = ui._add_button(row, "ABANDON RUN", ui.ask_abandon_run)
		ab.name = "MapAbandonRun"
		ab.flat = true
		ab.focus_mode = Control.FOCUS_NONE
		ab.tooltip_text = "End this adventure now (asks first). Its rewards are lost."
		ab.add_theme_font_size_override("font_size", UITheme.fs(12))
		ab.add_theme_color_override("font_color", UITheme.FAINT)
		ab.add_theme_color_override("font_hover_color", Color(1.0, 0.62, 0.55))
		ab.custom_minimum_size = Vector2(150, 44 if UITheme.touch else 26)
	# your champion stands on the road where you are (PoC feel part 4)
	var at = AdventureFeel.token_stop(host.run().state, nodes)
	if centers.has(at):
		var champ = str(host.run().state.get("champion", ""))
		var token = AdventureFeel.ChampionToken.new().setup(str(host.db().art_file(champ)) if host.db().cards.has(champ) else "")
		token.moving = not UITheme.reduced_motion and ui.effects_level() != "off"
		token.position = AdventureFeel.token_spot(centers[at], token.size, Host.NODE_SIZE, dir)
		view.add_child(token)
		# your pet walks beside the champion (src/progression/pets.gd); it moves with the token
		if ui.pet_kind() != "":
			var pet = PetScript.new(ui.pet_kind(), 52.0)
			pet.name = "MapPet"
			pet.can_sleep = false
			pet.position = Vector2(-58, token.size.y - 50) if dir != "up" else Vector2(token.size.x + 4, token.size.y - 50)   # beside the token, clear of the stop
			pet.on_pat = ui.pet_patted
			pet.on_sound = ui.pet_sound
			token.add_child(pet)
		host.map_token = token
		host.map_centers = centers
	host.hunter_token = HunterUI.add_token(host, view, centers, dir, Host.NODE_SIZE)   # and the Hunter behind you
	RivalUI.add_token(host, view, centers, dir)   # ... or the rival at the stop they race you to
	host._map_hud(pan)
	view.queue_redraw()
	ui.render_count += 1

# The painted land under the roads (src/ui/map_land.gd). The map keeps its plain look without it.
func _lay_land(pan, view, nodes, centers, extent, dir, fog, night_sky):
	if not SettingsModel.value(ui.profile.get("settings", {}), "living_map"):
		return
	var state = host.run().state
	var key = absi(hash(state.get("seed", 0))) % 99991 + int(state.get("floor", 1)) * 101
	var land = MapLand.add(ui, pan, {"slug": MapLand.land_of(_land(), key), "nodes": nodes, "centers": centers, "extent": extent, "dir": dir, "key": key,
		"roads": view.lines.map(func(l): return [l[0], l[1]]), "hidden": fog, "haunts": MapMovers.haunts(host.run(), nodes, centers, fog),
		"night": DayNight.now(host.run()), "dark": state.has("dark"), "margins": ui.edge_margins})
	if land == null:
		return
	view.on_land = true
	land.sky = night_sky
	if land.built() and night_sky != null:
		land.take_sky()

# The chip of whoever is on this road with you: the Hunter behind you or the rival ahead (never both). A heist has
# neither: there it is the alarm.
func _chaser_chip(row) -> Variant:
	if Heist.on(host.run().state):
		return HeistUI.add_meter(host, row)
	var b = HunterUI.add_chip(host, row)
	return b if b != null else RivalUI.add_chip(host, row)

# Zoom in, zoom out and back to me in the map's bottom corner (the run's numbers are in the run bar). Over the map, not in the page's column, so the road keeps its room.
func _map_hud(pan):
	var layer = Control.new()
	layer.name = "MapHud"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 12
	ui.screen_root.add_child(layer)
	# bottom left, level with the footer's POWER and ABANDON RUN, where no stop is ever under them; upright phones
	# (the road runs up the middle) have them above the footer at the right, under the thumb
	var up = UITheme.upright and UITheme.phone_pages
	var side = VBoxContainer.new() if up else HBoxContainer.new()
	side.name = "MapZoom"
	side.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if up else Control.PRESET_BOTTOM_LEFT)
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN if up else Control.GROW_DIRECTION_END
	side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if up:
		var lift = 64.0 if host._footer != null and is_instance_valid(host._footer) and host._footer.visible else 0.0
		side.offset_right = -14
		side.offset_top = -12 - lift
		side.offset_bottom = -12 - lift
	else:
		side.offset_left = 4
	side.add_theme_constant_override("separation", 8)
	layer.add_child(side)
	for z in [["+", 1.2, "Zoom in"], ["-", 1.0 / 1.2, "Zoom out"]]:
		var b = ui._add_button(side, z[0], func(): pan.zoom_at(pan.size / 2.0, z[1]))
		b.name = "MapZoom" + ("In" if z[1] > 1.0 else "Out")
		b.custom_minimum_size = Vector2(52, 52) if UITheme.touch else Vector2(44, 44)
		b.tooltip_text = z[2]
		b.set_meta("compact", true)
		b.add_theme_font_size_override("font_size", UITheme.fs(22))

# Map caption of a stop: a boss with more stops after it is a mid-boss; item stops for champions say so.
func node_label(n):
	if HeistUI.label(host.run(), n) != "":
		return HeistUI.label(host.run(), n)
	if typeof(n.get("grudge")) == TYPE_DICTIONARY:   # src/adventure/grudges.gd
		return "Grudge boss" if n["type"] == "boss" else "Grudge"
	if n.get("hunter", false):
		return "On your trail"
	if not Giants.of_enemy(n.get("enemy")).is_empty():
		return "Giant"
	if n.get("rival", false):
		return "Your rival"
	if not Bounties.of_enemy(n.get("enemy")).is_empty():
		return "Its lair" if n.get("lair", false) else "Sighting"
	if host.run().is_midboss(n):
		return "Mid-boss"
	if n["type"] == "item" and n.get("reward", {}).get("target", "") == "champion":
		return "Champion item"
	return Host.NODE_LABELS.get(n["type"], n["type"])

# drawn: the stop preview draws the enemy's style and powers itself (AdventureFeel.enemy_brief), so leave them out.
func node_details(n, drawn = false):
	var lines = ["%s: %s" % [host.node_label(n), n.get("name", "")]]
	if n.get("description", "") != "":
		lines.append(n["description"])
	if typeof(n.get("grudge")) == TYPE_DICTIONARY and not drawn:
		lines.append(Grudges.brief(host.db(), n["grudge"]))
	if n["type"] in ["encounter", "elite", "boss"]:
		var foe = host.run().foes().playable(n["enemy"])
		var deck_name = host.db().decks[foe["deck"]]["name"] if foe.has("deck") and host.db().decks.has(foe["deck"]) else "custom deck"
		var nexus = host.run().enemy_base_nexus(n)
		var grown = host.run().enemy_nexus_bonus(nexus)
		var mission = host.run().mission_for(n)
		var more = int(round(float(nexus + grown) * float(mission.get("nexus_percent", 0)) / 100.0))
		lines.append("Enemy: %s, Nexus %d%s%s" % [deck_name, nexus + grown + more, (" (+%d for your strength)" % grown) if grown > 0 else "", (" (+%d for the mission)" % more) if more > 0 else ""])
		if not mission.is_empty() and not drawn:
			lines.append("Mission: %s. %s and you win." % [mission["name"], mission["short"]])
		if Host.Gilded.is_golden(host.run(), n) and not drawn:
			lines.append(Host.Gilded.golden_text())
		var style = host.run().foes().archetype_text(foe)
		if style != "" and not drawn:
			lines.append(style)
		var growth = host.run().enemy_power_growth()
		if growth > 0.0:
			var mult = host.run().enemy_power_mult(growth)
			var gems = host.run().enemy_extra_gems(growth)
			lines.append("Enemy grows with your powers: stats +%d%%, effects +%d%%%s" % [int(round((mult["unit_stats"] - 1.0) * 100)),
				int(round((mult["effects"] - 1.0) * 100)), (", +%d starting mana" % gems) if gems > 0 and not foe.has("gems") else ""])
		var fx = host.run().node_effect(n)
		if fx != "" and not drawn:
			lines.append("Enemy effect: %s - %s" % [host.db().ability_source(fx)["name"], host.db().ability_source(fx)["text"].trim_prefix("Enemy effect. ")])
		for pw in ([] if drawn else foe.get("powers", [])):
			lines.append("Enemy power: %s - %s" % [host.db().ability_source(pw)["name"], host.db().ability_source(pw)["text"]])
		# Run pacing (src/adventure/run_pacing.gd): a mid-boss win gives back some of the health lost.
		var back = RunPacing.recovery_percent(host.run().adventure())
		if host.run().is_midboss(n) and not n.has("secret") and back > 0:
			lines.append("Win: recover %s of the Nexus health you have lost." % ("all" if back >= 100 else "%d%%" % back))
	var night = NightUI.stop_text(host.run(), n)
	if night != "" and not (drawn and n.has("enemy")):   # (the stop preview draws it as chips)
		lines.append(night)
		var dark = DayNight.effect(host.run(), n)
		if dark != "" and not drawn:
			lines.append("Night effect: %s - %s" % [host.db().ability_source(dark)["name"], host.db().ability_source(dark)["text"].trim_prefix("Enemy effect. ")])
	var chase = MapHunter.stop_text(host.run().state, n)   # what resting here means with the Hunter behind you
	if chase != "" and host.run().available_nodes().has(n["id"]):
		lines.append(chase)
	var trail = Bounties.stop_text(host.run(), n)
	if trail != "" and not drawn:
		lines.append(trail)
	if not drawn:
		var race = RoadRival.stop_text(host.run(), n)   # who gets what if you go here
		var took = str(host.run().state.get("rival", {}).get("gone", {}).get(str(n["id"]), ""))
		if took != "":
			race = "%s took this stop: %s." % [RoadRival.first_name(host.run().state["rival"]["name"]), took]
		if race != "":
			lines.append(race)
	var watch = HeistUI.stop_text(host.run(), n)   # a heist's alarm: what waits there because of it
	if watch != "":
		lines.append(watch)
	if n["type"] == "healer":
		lines.append("Heals %d Nexus health." % int(n.get("heal", host.run().adventure().get("healer_amount", 8))))
	if n["type"] == "upgrade":
		lines.append("Choose one of your cards to upgrade for the rest of this adventure.")
	if n["type"] == "removal":
		var k = int(n.get("removals", 1))
		lines.append("Remove up to %d card%s from your deck for free." % [k, "" if k == 1 else "s"])
	if n["type"] == "treasure" and not n.has("reward"):
		lines.append("Gold and a choice of rare or better powers.")
	if n.has("secret"):
		lines.append("A secret stop: it appeared because you met its condition.")
	var tier = host.run().stop_tier(n)
	if tier != "common":
		lines.append(host.tier_text(tier))
	if n["type"] == "trader":
		var t = host.run().wayfarers().trader_for(n)
		var wares = []
		for sv in t.get("services", []):
			wares.append(sv.get("label", sv.get("service", "")))
		if not wares.is_empty():
			lines.append("Sells: " + ", ".join(PackedStringArray(wares)))
	var r = n.get("reward", {})
	var bits = []
	if r.has("gold"):
		bits.append("%d gold" % int(r["gold"]))
	var step = r
	while typeof(step) == TYPE_DICTIONARY:
		if step.get("choose", "") == "item" and step.get("target", "") == "champion":
			bits.append("choose an item for a champion")
		elif step.get("choose", "") == "champion":
			bits.append("choose a support champion (their support cards come with items)" if int(step.get("support_items", 1)) > 0 else "choose a support champion")
		elif step.get("choose", "") != "":
			bits.append("choose a " + step["choose"])
		step = step.get("then")
	if not bits.is_empty() and not drawn:   # (the stop preview draws what a win pays as chips, UI pass 55)
		lines.append("Reward: " + ", ".join(PackedStringArray(bits)))
	return CardView.join_lines(lines)

# What a rare or epic stop adds, for the map hover and the trader screen.
func tier_text(tier) -> String:
	var cfg = host.run().wayfarers().tier_rules().get("tiers", {}).get(tier, {})
	var bits = []
	if int(cfg.get("extra_options", 0)) > 0:
		bits.append("+%d option" % int(cfg["extra_options"]))
	if int(cfg.get("bonus_gold", 0)) > 0:
		bits.append("+%d gold" % int(cfg["bonus_gold"]))
	if str(cfg.get("min_rarity", "")) != "":
		bits.append("powers and relics %s or better" % cfg["min_rarity"])
	if int(cfg.get("heal_bonus", 0)) > 0:
		bits.append("healers +%d" % int(cfg["heal_bonus"]))
	if float(cfg.get("price_mult", 1.0)) < 1.0:
		bits.append("prices -%d%%" % int(round(100 - 100 * float(cfg["price_mult"]))))
	return "%s stop: %s." % [tier.capitalize(), ", ".join(PackedStringArray(bits))]

func _on_comeback():
	host.run().claim_comeback()
	ui.save_run()
	ui.show_run()

# A stop on the map was pressed. An open stop is entered at once (Thomas, 0.40 playtest: a box before every battle
# got in the way); a battle you can't reach yet shows who waits there (StopPreview, without a go button), and so
# does every battle stop with Settings > Gameplay "Battle details before going in" on. Hovering a stop, or a
# long-press on a phone, still shows its details.
func _on_stop(id):
	var n = host.run().node(id)
	if Heist.on(host.run().state) and str(id) == Heist.EXIT and Heist.why_not_leave(host.run()) == "":
		HeistUI.open_sheet(host, true)   # the way out: what you carry and what waits there
		return
	if n != null and AdventureFeel.previews(n) and (not host.run().available_nodes().has(id) or host.preview_battles()):
		host.open_stop_preview(id)
	elif n != null and host.run().available_nodes().has(id) and not host.run().state.has("guided") and host.preview_battles() and not host.token_walking:
		host.open_stop_popup(id)
	else:
		host._on_node(id)

# Any other open stop (PoC's flow, 2026-12-08): a small card above it with its picture, what it is and TRAVEL.
# Tapping the map elsewhere closes it. Off with "Battle details before going in" (then a tap goes straight there).
func open_stop_popup(id):
	host.close_stop_preview()
	var n = host.run().node(id)
	var veil = Control.new()
	veil.name = "StopPopup"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.z_index = 30
	veil.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			host.close_stop_preview())
	var panel = PanelContainer.new()
	panel.name = "StopPopupPanel"
	var sb = UITheme.glass(false, 10)
	sb.bg_color = Color(0.03, 0.04, 0.10, 0.97)
	sb.border_color = Color(UITheme.GOLD, 0.6)
	sb.shadow_size = 14
	sb.shadow_color = Color(0, 0, 0, 0.6)
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var w = 330.0 if UITheme.phone_pages else 300.0
	panel.custom_minimum_size = Vector2(w, 0)
	veil.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var pic = AdventureFeel.EnemyBanner.new()
	pic.name = "StopPopupArt"
	pic.art_file = host.scene_file(host.scene_id(n), "")
	if pic.art_file == "":
		pic.art_file = ArtFolder.find("adventures", str(host.run().state.get("adventure", "")))
	# a sideways phone has little height: with the stop's sentence the picture gets shorter, so the card still fits
	# above or below a stop at the map's closest zoom (tools/stop_popup_check.gd)
	var pic_h = 110 if UITheme.phone_pages else 120
	var chase = MapHunter.stop_text(host.run().state, n)
	var race = RoadRival.stop_text(host.run(), n)
	var night = NightUI.stop_text(host.run(), n)
	var trail = Bounties.stop_text(host.run(), n)
	if (StopGuide.purpose(host.run(), n) != "" or chase != "" or race != "" or night != "" or trail != "") and UITheme.phone_pages and not UITheme.upright:
		pic_h = 64
	pic.custom_minimum_size = Vector2(w - 24, pic_h)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	if (chase != "" or race != "" or night != "" or trail != "") and UITheme.phone_pages and not UITheme.upright:
		pic.visible = false   # the Hunter's or the rival's line takes the picture's place where there is so little height
	var kind = ui._add_label(box, host.node_label(n).to_upper(), 22, UITheme.GOLD)
	UITheme.heading(kind, 22, UITheme.GOLD, 4, 700)
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if str(n.get("name", "")) != "":
		var nm = ui._add_label(box, str(n["name"]), 14, UITheme.TEXT)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size.x = w - 24   # its wrap width from the start, so the card knows its real height
	# What the stop does (engagement round 36: on a phone there are no hover details), with NEW on a kind of stop a
	# new player has never entered (src/progression/stop_guide.gd).
	var what = StopGuide.purpose(host.run(), n)
	if what != "":
		if StopGuide.is_new(ui.progression, str(n.get("type", ""))):
			var fresh = ui._add_label(box, "NEW TO YOU", 12, UITheme.GOLD)
			UITheme.heading(fresh, 12, UITheme.GOLD, 3, 700)
			fresh.name = "StopPopupNew"
			fresh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var wl = ui._add_label(box, what, 13, UITheme.DIM)
		wl.name = "StopPopupWhat"
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.custom_minimum_size.x = w - 24
	if chase != "":
		var hl = ui._add_label(box, chase, 13, HunterUI.RED_SOFT)
		hl.name = "StopPopupHunter"
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size.x = w - 24
	if night != "":
		var dl = AdventureFeel.tinted_line(box, "StopPopupNight", night, NightUI.MOON, 13)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.custom_minimum_size.x = w - 24
	if race != "":
		var rl = AdventureFeel.tinted_line(box, "StopPopupRival", race, RoadRival.SOFT, 13)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.custom_minimum_size.x = w - 24
	if trail != "":
		var tl = AdventureFeel.tinted_line(box, "StopPopupBounty", trail, BountyUI.GREEN, 13)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.custom_minimum_size.x = w - 24
	var go = UITheme.primary(ui._add_button(box, "TRAVEL", host.go_from_preview.bind(str(id))))
	go.name = "StopTravel"
	go.custom_minimum_size.y = 54 if UITheme.phone_pages else 46
	host.stop_preview = veil
	ui.screen_root.add_child(veil)
	# Above the stop when there is room, else below it, else beside it, and always wholly on the screen (2.6
	# playtest, Thomas: the card opened below a stop and he had to drag the map up to reach TRAVEL). Placed again
	# whenever the card's size settles, so the guess before layout never leaves it cut off.
	var stop = ui.screen_root.find_child("Stop_" + str(id).validate_node_name(), true, false)
	var place = func():
		if not is_instance_valid(panel) or not is_instance_valid(veil):
			return
		var screen = veil.get_global_rect()
		if veil.is_inside_tree():
			screen = screen.intersection(veil.get_viewport_rect())
		var at = Rect2()
		if is_instance_valid(stop) and stop.is_inside_tree():
			at = stop.get_global_rect()
		panel.reset_size()   # a wrapped name first asks for a tall card; the card shrinks back once it has its width
		panel.global_position = host.popup_spot(at, panel.size, screen)
	panel.resized.connect(place)
	# The page is a MarginContainer: it fits the veil inside the screen's edge margins only at its next sort, after
	# this first placement, and that moved the card down and right past the screen's edge on a sideways phone.
	veil.item_rect_changed.connect(place)
	place.call()
	AdventureFeel.ease_in(ui, veil, panel, "pop")
	ui.sfx("click")

# Holding a finger on a battle stop (or right-clicking it) shows its preview even when a tap would go straight in
# (main.zoom_at asks here when no card is under the point). True when one opened.
func preview_at(pos) -> bool:
	if ui.run == null or ui.screen != "adventure" or str(ui.run.state.get("status", "")) != "map" or host.stop_preview != null \
			or not is_instance_valid(ui.screen_root):
		return false
	var hit = host._stop_at(ui.screen_root, pos)
	if hit == null:
		return false
	host.open_stop_preview(str(hit.get_meta("preview_stop")))
	return host.stop_preview != null

func _stop_at(n, pos) -> Variant:
	if n is CanvasItem and not n.visible:
		return null
	if n is Control and n.clip_contents and not n.get_global_rect().has_point(pos):
		return null
	if n is Control and n.has_meta("preview_stop"):
		return n if n.get_global_rect().has_point(pos) else null
	for c in n.get_children():
		var hit = host._stop_at(c, pos)
		if hit != null:
			return hit
	return null

# Battle trials: a tap on a stop still goes straight in (Thomas, 0.40 playtest), so the trial has its own small
# button on the orb's badge; it opens the stop's preview, where TAKE THE TRIAL is.
func _trial_badge(b, id) -> Control:
	var tb = Button.new()
	tb.name = "TrialBadge_" + id.replace(":", "_")
	tb.flat = true
	tb.focus_mode = Control.FOCUS_NONE
	var side = 34.0 if UITheme.touch else 24.0
	tb.custom_minimum_size = Vector2(side, side)
	tb.size = tb.custom_minimum_size
	var c = b.position + b.center() + Vector2(-b.radius * 0.72, -b.radius * 0.72)
	tb.position = c - tb.size / 2
	for st in ["normal", "hover", "pressed", "focus"]:
		tb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	tb.tooltip_text = ("Trial taken: the enemy has one more effect, and you win more gold" if b.trial == "taken"
		else "Optional trial: give this enemy one more effect for extra gold. Tap to see it.")
	tb.pressed.connect(host.open_stop_preview.bind(id))
	return tb

func preview_battles() -> bool:
	return bool(SettingsModel.value(ui.profile.get("settings", {}), "stop_preview"))

func open_stop_preview(id):
	host.close_stop_preview()
	var n = host.run().node(id)
	if n == null:
		return
	if str(id) == MapHunter.ID:   # it shows what turning on it pays
		n = n.duplicate(true)
		n["reward"] = MapHunter.reward_for(host.run(), true)
	host.stop_preview = AdventureFeel.stop_preview(host, n, host.run().available_nodes().has(id) or (str(id) == MapHunter.ID and MapHunter.can_fight(host.run().state)))
	ui.screen_root.add_child(host.stop_preview)
	AdventureFeel.ease_in(ui, host.stop_preview, host.stop_preview.find_child("StopPreviewPanel", false, false), "sheet" if UITheme.upright and UITheme.phone_pages else "slide")
	host._show_stop_above_sheet(id)

# Upright phones: the stop preview is a sheet over the lower part of the page, so the map moves the chosen stop into
# the part still showing above it.
func _show_stop_above_sheet(id):
	if not (UITheme.upright and UITheme.phone_pages):
		return
	var pan = ui.screen_root.find_child("MapPan", true, false)
	if pan == null:
		return
	var nodes = host.run().adventure()["nodes"].filter(func(x): return not host.run().is_hidden(x))
	var centers = host.map_centers_for(nodes, host.run().adventure(), host.map_dir())
	if not centers.has(id):
		return
	var sheet_top = ui.screen_root.get_global_rect().size.y * AdventureFeel.UPRIGHT_SHEET_TOP
	pan.show_above(centers[id], sheet_top)

func close_stop_preview():
	if host.stop_preview != null and is_instance_valid(host.stop_preview):
		if host.stop_preview.get_parent() != null:
			host.stop_preview.get_parent().remove_child(host.stop_preview)
		host.stop_preview.queue_free()
	host.stop_preview = null
	var pan = ui.screen_root.find_child("MapPan", true, false) if ui.screen_root != null else null
	if pan != null and pan.get("tail") != null:
		pan.clear_tail()

func go_from_preview(id):
	host.close_stop_preview()
	host._on_node(id)

func _on_node(id):
	if str(id) == MapHunter.ID and MapHunter.can_fight(host.run().state) and not host.token_walking:
		host._enter_node(id)   # you turn on the Hunter: no road to walk
		return
	if not host.run().available_nodes().has(id):
		ui.message = "You can't go there now. Pick a stop with a green border."
		host.show_map()
		return
	if host.token_walking or host._walk_token_to(id):
		return   # the champion walks there first; the stop opens when the token arrives
	host._enter_node(id)

func _enter_node(id, sound = true):
	host.token_walking = false
	ui.message = ""
	if sound:
		ui.sfx("map_move")
	var n = host.run().node(id)
	if n != null and ui.progression != null:
		if StopGuide.saw(ui.progression, str(n.get("type", ""))):
			ui.save_profile()
	host.run().enter(id)
	ui.save_run()
	ui.show_run()

func _map_nodes() -> Array:
	return host.run().adventure().get("nodes", [])

# The land this road runs through (what is underfoot and in the air).
func _land() -> String:
	var r = str(host.run().adventure().get("region", ""))
	return ui.backgrounds.region_key(r) if ui.backgrounds != null else r

func _walk_token_to(id) -> bool:
	if not is_instance_valid(host.map_token) or not host.map_token.is_inside_tree() or host.map_token.is_queued_for_deletion():
		return false
	if not host.map_centers.has(id) or ui.effects_level() == "off" or UITheme.reduced_motion:
		return false
	var from = host.map_token.position
	var to = AdventureFeel.token_spot(host.map_centers[id], host.map_token.size, Host.NODE_SIZE, host.map_dir())
	var time = Journey.walk_time(AdventureFeel.walk_time(from, to))
	if time <= 0.0:
		return false
	host.token_walking = true
	host.last_walk = {"stop": id, "from": from, "to": to, "time": time}
	host.close_stop_preview()
	ui.sfx("map_move")
	var token = host.map_token
	HunterUI.follow(host, host.hunter_token, str(id), host.map_centers, host.map_dir(), Host.NODE_SIZE, time)
	var t
	if Journey.Drama.on():   # step by step along the road
		var at = AdventureFeel.token_stop(host.run().state, _map_nodes())
		t = Journey.walk(ui, token.get_parent(), token, from, to, host.map_centers.get(at, host.map_centers[id]), host.map_centers[id],
			1 if host.map_dir() == "up" else 0, time, _land(), Journey.far(_map_nodes(), str(id)))
	else:
		MenuFx.walk(ui, token, time)
		t = token.create_tween()
		t.tween_method(func(f): token.position = AdventureFeel.walk_point(from, to, f), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		t.tween_interval(0.08)
	t.tween_callback(host._enter_node.bind(id, false))
	return true
