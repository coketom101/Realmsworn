extends RefCounted
# PoC look and feel, part 4 (2026-12-06): the adventure screens the way card roguelikes show them. The map fills the
# screen with your champion's portrait standing on the road, tapping a battle shows who waits there before you go,
# and the run panel (details, powers, deck) waits behind a DECK button instead of always taking a third of the
# screen. All drawn in code, our own design. The pure parts are tested (tests/suites/poc_adventure_feel.gd).
const Gilded = preload("res://src/adventure/gilded.gd")   # golden foes
const UITheme = preload("res://src/ui/ui_theme.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const Giants = preload("res://src/adventure/giants.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const NightUI = preload("res://src/ui/night_ui.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Foes = preload("res://src/adventure/foes.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const Oaths = preload("res://src/adventure/oaths.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const BattlefieldView = preload("res://src/ui/battlefield_view.gd")
const BossChoice = preload("res://src/adventure/boss_choice.gd")
const Plans = preload("res://src/adventure/plans.gd")
const MissionUI = preload("res://src/ui/mission_ui.gd")
const MonsterUI = preload("res://src/ui/monster_ui.gd")

const BATTLE_TYPES = ["encounter", "elite", "boss"]

# Tapping a stop: a battle opens its preview (open or not, so you can look ahead); any other open stop is entered.
static func previews(n) -> bool:
	return BATTLE_TYPES.has(str(n.get("type", "")))

# Where your champion's token stands on the map: the stop you are at, else (a fresh run) the first stop.
static func token_stop(state, nodes) -> String:
	var at = str(state.get("position", ""))
	for n in nodes:
		if n["id"] == at:
			return at
	return "" if nodes.is_empty() else str(nodes[0]["id"])

# The words on a preview's go button.
static func go_text(n) -> String:
	if n.get("hunter", false):
		return "TURN AND FIGHT"
	match str(n.get("type", "")):
		"boss":
			if not Bounties.of_enemy(n.get("enemy")).is_empty():
				return "ENTER ITS LAIR" if n.get("lair", false) else "FACE IT"
			return "FACE THE BOSS" if Giants.of_enemy(n.get("enemy")).is_empty() else "FACE THE GIANT"
		"elite":
			return "FIGHT THE ELITE"
	return "FIGHT"

# ---------- champion token ----------

# Where the token stands for a stop centred at `center`: just above it.
# On a road that runs up the screen (upright phones) the next stop is above, so the token stands beside its stop.
static func token_spot(center: Vector2, token_size: Vector2, node_size: Vector2, direction = "across") -> Vector2:
	if direction == "up":
		return center + Vector2(node_size.x * 0.5 + 2, -token_size.y * 0.6)
	return center - Vector2(token_size.x / 2, token_size.y + node_size.y * 0.12)

# How long the token takes to walk from `from` to `to` (0 when it is already there): quicker per pixel on long roads.
static func walk_time(from: Vector2, to: Vector2) -> float:
	var d = from.distance_to(to)
	if d < 2.0:
		return 0.0
	return clamp(0.25 + d / 900.0, 0.35, 0.8)

# The token's place `f` (0 to 1) of the way along its walk: a straight line with a small hop over the middle.
static func walk_point(from: Vector2, to: Vector2, f: float) -> Vector2:
	var hop = min(22.0, from.distance_to(to) * 0.12)
	return from.lerp(to, f) - Vector2(0, sin(f * PI) * hop)

# A champion's face in a round frame, as the token, the run bar's portrait and their second champion wear it.
class Kit:
	static func face_disc(on: CanvasItem, tex, c: Vector2, r: float, points := 36):
		if tex == null:
			on.draw_circle(c, r, Color(0.14, 0.16, 0.3))
			return
		var ts = tex.get_size()
		var side_len = min(ts.x, ts.y) * 0.62
		var src = Rect2(Vector2((ts.x - side_len) * 0.5, ts.y * 0.08), Vector2(side_len, side_len))
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		for i in range(points):
			var d = Vector2.from_angle(TAU * i / points)
			pts.append(c + d * r)
			uvs.append((src.position + src.size * (Vector2(0.5, 0.5) + d * 0.5)) / ts)
		on.draw_colored_polygon(pts, Color.WHITE, uvs, tex)

# Your champion's portrait in a gold ring, standing above a stop and bobbing gently.
class ChampionToken extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	const CardWidget = preload("res://src/ui/card_widget.gd")
	var art_file = ""
	var bob = 0.0
	var moving = true
	var ring = UITheme.GOLD          # the road rival's portrait wears its own colour (src/ui/rival_ui.gd)
	var ring_bright = UITheme.GOLD_BRIGHT
	var mate_file = ""               # the second champion of a pair (src/adventure/pair_run.gd), a step behind the first
	var beside = 0                   # 1: it stands to the right of its stop and points left at it, -1: to the left (0: above it)

	func setup(file):
		name = "ChampionToken"
		art_file = file
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(64, 80)
		return self

	func _process(delta):
		if moving:
			bob = fmod(bob + delta * 1.6, TAU)
			queue_redraw()

	func _draw():
		var lift = sin(bob) * 3.0
		var c = Vector2(32, 30 + lift)
		var r = 24.0
		# shadow on the road, a pointer down to the stop
		if beside != 0:
			var edge = Vector2(beside * (2 - r), 0)
			draw_colored_polygon(PackedVector2Array([c + edge - Vector2(0, 9), c + edge + Vector2(0, 9), Vector2(32 - beside * 38, 30 + lift * 0.5)]), ring)
		else:
			draw_circle(Vector2(32, 76), 10 - lift * 0.6, Color(0, 0, 0, 0.35))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, r - 2), c + Vector2(9, r - 2), Vector2(32, 68 + lift * 0.5)]), ring)
		if mate_file != "":
			var m = Vector2(65, 37 + sin(bob - 0.9) * 2.5)
			draw_circle(m, 20, Color(0.02, 0.03, 0.09, 0.95))
			Kit.face_disc(self, CardWidget.card_texture(mate_file, 64, false), m, 17.0, 28)
			draw_arc(m, 18.5, 0, TAU, 32, ring, 2.5, true)
		for i in range(5):
			draw_circle(c, r + 9 - i * 1.6, Color(ring, 0.05 + i * 0.03))
		draw_circle(c, r + 3, Color(0.02, 0.03, 0.09, 0.95))
		Kit.face_disc(self, CardWidget.card_texture(art_file, 64, false) if art_file != "" else null, c, r, 28)
		draw_arc(c, r + 1.5, 0, TAU, 40, ring_bright, 3.0, true)

# PoC's corner portrait (2026-12-08): the champion's face in a gold ring with its level on a badge at the foot.
class RoundPortrait extends Button:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	const CardWidget = preload("res://src/ui/card_widget.gd")
	const MATE_ROOM = 0.52   # how much wider the portrait gets for a second champion, of its height
	var art_file = ""
	var level = 0
	var mate_file = ""       # the second champion of a pair, smaller and half behind the first
	var mate_level = 0

	func with_mate(file, lvl):
		mate_file = str(file)
		mate_level = int(lvl)
		custom_minimum_size.x += custom_minimum_size.y * MATE_ROOM

	func setup_round(file, lvl, side = 84.0) -> Button:
		art_file = str(file)
		level = int(lvl)
		text = ""
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(side, side)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		return self

	func _draw():
		var h = size.y
		var c = Vector2((size.x - (h * MATE_ROOM if mate_file != "" else 0.0)) / 2.0, h / 2.0 - 4)
		var r = min(size.x, h) / 2.0 - 8.0
		var rim = UITheme.GOLD_BRIGHT if is_hovered() else UITheme.GOLD
		if mate_file != "":
			var m = c + Vector2(r * 1.62, r * 0.12)
			draw_circle(m, r * 0.86 + 3, Color(0.02, 0.03, 0.09, 0.95))
			Kit.face_disc(self, CardWidget.texture_for(self, mate_file, 128), m, r * 0.86)
			draw_arc(m, r * 0.86 + 1.5, 0, TAU, 48, rim, 2.5, true)
			_level(m + Vector2(r * 0.2, r * 0.86 + 4), mate_level)
		for i in range(5):
			draw_circle(c, r + 8 - i * 1.5, Color(0.55, 0.85, 1.0, 0.04 + i * 0.025))
		draw_circle(c, r + 3, Color(0.02, 0.03, 0.09, 0.95))
		Kit.face_disc(self, CardWidget.texture_for(self, art_file, 128) if art_file != "" else null, c, r)
		draw_arc(c, r + 1.5, 0, TAU, 48, rim, 3.0, true)
		_level(c + Vector2(0, r + 2), level)

	func _level(b: Vector2, lvl: int):
		if lvl <= 0:
			return
		draw_circle(b, 13, Color(0.02, 0.03, 0.09))
		draw_arc(b, 13, 0, TAU, 24, UITheme.GOLD, 2.0, true)
		var font = UITheme.ui_font(600, 0)
		if font == null:
			font = get_theme_default_font()
		var t = str(lvl)
		var fs = 13
		var w = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, b + Vector2(-w / 2.0, fs * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD_BRIGHT)

# ---------- stop preview ----------

# Opening motion for the map's stop cards (game feel round 6: they popped in with no easing). `kind` "slide"
# brings a side panel in from the right, "sheet" an upright sheet up from below, "pop" grows a small card from its
# foot (the stop under it); the veil fades in under all three. Skipped outside the tree, with reduced motion and
# with effects off. The panel's own offsets end where its layout put them.
const OPEN_TIME = 0.2
const SLIDE_BY = 48.0
static func ease_in(ui, veil, panel, kind):
	if not is_instance_valid(veil) or not veil.is_inside_tree() or UITheme.reduced_motion:
		return
	if ui != null and ui.has_method("effects_level") and ui.effects_level() == "off":
		return
	var t = veil.create_tween().set_parallel(true)
	veil.modulate.a = 0.0
	t.tween_property(veil, "modulate:a", 1.0, OPEN_TIME * 0.7)
	if not is_instance_valid(panel):
		return
	match kind:
		"slide", "sheet":
			var a = "offset_left" if kind == "slide" else "offset_top"
			var b = "offset_right" if kind == "slide" else "offset_bottom"
			var a0 = float(panel.get(a))
			var b0 = float(panel.get(b))
			panel.set(a, a0 + SLIDE_BY)
			panel.set(b, b0 + SLIDE_BY)
			t.tween_property(panel, a, a0, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			t.tween_property(panel, b, b0, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_:
			panel.pivot_offset = Vector2(panel.size.x * 0.5, panel.size.y)
			panel.scale = Vector2.ONE * 0.88
			t.tween_property(panel, "scale", Vector2.ONE, OPEN_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# A panel in the middle of the map saying what waits at a battle stop, with its go button (when you can go there)
# and Close. screens: the AdventureScreens; n: the stop; can_go: it is open.
# The enemy panel (Thomas, 2026-12-08, PoC's flow): a tall panel down the right of the map with the enemy's painting
# at the top, who they are and a line in their voice, their powers, the trial and the stop's details, and FIGHT at
# the foot. Tapping the map beside it closes it.
const PANEL_W = 470.0
const PHONE_PANEL_W = 500.0
const UPRIGHT_SHEET_TOP = 0.42   # where the upright sheet starts, a share of the page height
static func stop_preview(screens, n, can_go) -> Control:
	var veil = ColorRect.new()
	veil.name = "StopPreview"
	veil.color = Color(0.0, 0.0, 0.03, 0.35)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.z_index = 30
	veil.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			screens.close_stop_preview())
	var panel = PanelContainer.new()
	panel.name = "StopPreviewPanel"
	var sb = UITheme.glass(false, 0)
	sb.bg_color = Color(0.03, 0.04, 0.10, 0.97)
	sb.border_color = Color(UITheme.GOLD, 0.45)
	sb.shadow_size = 18
	sb.shadow_color = Color(0, 0, 0, 0.6)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	var w = PHONE_PANEL_W if UITheme.phone_pages else PANEL_W
	panel.anchor_left = 1.0
	panel.offset_left = -w
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0
	panel.custom_minimum_size = Vector2(w, 0)
	if UITheme.upright and UITheme.phone_pages:
		# upright phones: a sheet over the lower half, the map and the chosen stop still showing above it, the
		# buttons under the thumb (a 500 px side panel covered the whole 600 px page; UI pass 6)
		panel.anchor_left = 0.0
		panel.anchor_top = UPRIGHT_SHEET_TOP
		panel.offset_left = 0
		w = 560.0   # (the 600 wide page less its margins)
		panel.custom_minimum_size = Vector2(0, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var scroll = ScrollContainer.new()
	scroll.name = "StopDetailsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var inside = VBoxContainer.new()
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.add_theme_constant_override("separation", 8)
	scroll.add_child(inside)
	# the enemy's painting across the top, the name over its foot
	var art = enemy_art(screens.db(), n)
	if art == "" and n.get("hunter", false):   # the Hunter wears the picture of its strongest card
		var best = key_cards(screens.db(), enemy_cards(screens.db(), n["enemy"]))
		art = str(screens.db().art_file(best[0])) if not best.is_empty() else ""
	if art == "":
		art = ArtFolder.find("adventures", str(screens.run().state.get("adventure", "")))
	var banner = EnemyBanner.new()
	banner.name = "StopEnemyArt"
	banner.art_file = art
	# low enough that what the enemy can do shows without scrolling (clean-up 2026-12-23)
	banner.custom_minimum_size = Vector2(w - 28, (170 if UITheme.upright else 150) if UITheme.phone_pages else 230)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inside.add_child(banner)
	var kind = Label.new()
	kind.text = screens.node_label(n).to_upper()
	UITheme.heading(kind, 13, Color("#e07a7a") if n["type"] == "boss" else UITheme.GOLD, 4, 700)
	var names = VBoxContainer.new()   # over the foot of the painting, which melts into the panel there
	names.name = "StopNames"
	names.add_theme_constant_override("separation", -2)
	names.alignment = BoxContainer.ALIGNMENT_END
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(names)
	names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	names.offset_left = 10
	names.offset_right = -10
	names.add_child(kind)
	var title = Label.new()
	title.name = "StopName"
	title.text = str(n.get("name", ""))
	UITheme.heading(title, 26, UITheme.GOLD_BRIGHT, 2, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	names.add_child(title)
	if Gilded.is_golden(screens.run(), n):   # a golden foe (src/adventure/gilded.gd)
		var gold = Label.new()
		gold.name = "StopGolden"
		gold.text = Gilded.golden_text()
		gold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gold.add_theme_font_size_override("font_size", UITheme.fs(15))
		gold.add_theme_color_override("font_color", Color("#ffd264"))
		inside.add_child(gold)
	# Grudge foes (src/adventure/grudges.gd): who it beat, what it took, the trophy it pays
	if typeof(n.get("grudge")) == TYPE_DICTIONARY:
		var grudge = Label.new()
		grudge.name = "StopGrudge"
		grudge.text = Grudges.brief(screens.db(), n["grudge"])
		grudge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grudge.add_theme_font_size_override("font_size", UITheme.fs(15))
		grudge.add_theme_color_override("font_color", Grudges.COLOR)
		inside.add_child(grudge)
	if not Echoes.of_stop(n).is_empty():   # your own winning deck (src/adventure/echoes.gd)
		tinted_line(inside, "StopEcho", Echoes.brief(screens.db(), n["echo"]), Echoes.COLOR, 15)
	# the stakes at a glance (UI pass 55, from the engagement thread: a route choice must read before you pick it):
	# how hard this fight is against a plain one, and what a win pays
	var st = stakes(screens.run(), n, screens.ui.heroics_on(), screens.ui.plans_on()).filter(func(x): return x[1] != "BOSS FIGHT")   # (its name says so)
	var spoils = RelicForge.words(RelicForge.drop_of(screens.run(), n))   # what a boss leaves for the Relic Forge
	if spoils != "":
		st.append(["stone", spoils, PAYS])
	if not st.is_empty():
		var srow = HFlowContainer.new()
		srow.name = "StopStakes"
		srow.add_theme_constant_override("h_separation", 6)
		srow.add_theme_constant_override("v_separation", 6)
		inside.add_child(srow)
		for k in range(st.size()):
			_stake_chip(srow, st[k], "Stake%d" % k)
	if n.get("hunter", false):   # how the chase works, before anything else (src/adventure/map_hunter.gd)
		tinted_line(inside, "StopHunterRules", MapHunter.rules_text(screens.run().state), Color("#ff9a86"), 15)
	if screens.run() != null:   # the road rival (src/adventure/road_rival.gd): their own page, and what this stop means for the race
		var race = RoadRival.preview_text(screens.run(), n, RoadRival.record_text(screens.ui.profile, str(screens.run().state.get("rival", {}).get("champion", ""))))
		if race != "":
			tinted_line(inside, "StopRival", race, RoadRival.SOFT, 15)
	if screens.run() != null and Bounties.stop_text(screens.run(), n) != "":   # monster bounties (src/progression/bounties.gd)
		tinted_line(inside, "StopBounty", Bounties.stop_text(screens.run(), n), BOUNTY_GREEN, 15)
	# what the enemy plays: its style and deck at a glance (gap list #6, 2026-12-06), its style line as a quote
	var brief = enemy_brief(screens.run(), screens.db(), n)
	if brief["style_name"] != "" or brief["deck"]["total"] > 0:
		tinted_line(inside, "StopStyleLine", deck_line(brief), UITheme.DIM, 14)
	if brief["style_text"] != "":
		var style = Label.new()
		style.name = "StopStyle"
		style.text = "\u201c%s\u201d" % brief["style_text"]
		style.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		style.add_theme_font_size_override("font_size", UITheme.fs(15))
		style.add_theme_color_override("font_color", UITheme.TEXT)
		inside.add_child(style)
	# A battle with a mission (src/adventure/missions.gd): another way to win it.
	var mission = screens.run().mission_for(n) if previews(n) and screens.run() != null else {}
	if not mission.is_empty():
		inside.add_child(mission_section(mission))
	var listed = brief["powers"].filter(func(p): return not ["trial", "portent", "night"].has(p["kind"]))
	for group in [["ITS PARTS: BREAK ONE TO END ITS POWER", listed.filter(func(p): return p["kind"] == "part")],   # giant bosses
			["ITS HIDE: THE RIGHT TOOL OPENS IT", listed.filter(func(p): return p["kind"] == "hide")],   # a bounty's monster
			["ENEMY POWERS", listed.filter(func(p): return not p["kind"] in ["part", "hide"])]]:
		if group[1].is_empty():
			continue
		var cap = Label.new()
		cap.text = group[0]
		UITheme.caption(cap)
		inside.add_child(cap)
		for p in group[1]:
			inside.add_child(power_row(p))
	# Day and night (src/adventure/day_night.gd): what the dark adds to this battle.
	for p in brief["powers"].filter(func(p): return p["kind"] == "night"):
		var ncap = Label.new()
		ncap.name = "NightCaption"
		ncap.text = "AT NIGHT THE ENEMY ALSO HAS"
		UITheme.caption(ncap)
		ncap.add_theme_color_override("font_color", NIGHT_RING)
		inside.add_child(ncap)
		inside.add_child(power_row(p))
	# Portents (src/adventure/portents.gd): one rule both sides play under in this battle.
	for p in brief["powers"].filter(func(p): return p["kind"] == "portent"):
		var pcap = Label.new()
		pcap.name = "PortentCaption"
		pcap.text = "PORTENT: BOTH SIDES PLAY UNDER IT"
		UITheme.caption(pcap)
		pcap.add_theme_color_override("font_color", PORTENT_RING)
		inside.add_child(pcap)
		inside.add_child(power_row(p))
	# Living battlefields (src/engine/battlefield.gd): what the three lanes will do, round by round.
	var ground = screens.run().battlefield_for(n) if screens.run() != null and previews(n) else ""
	if ground != "":
		inside.add_child(BattlefieldView.section(ground))
	# Chains (src/engine/heroics.gd): named here only on a road that brings its extras one at a time.
	if screens.run() != null and previews(n) and screens.ui.heroics_on() and Spotlight.on(screens.run()) and Spotlight.chains(screens.run(), n):
		inside.add_child(chains_section())
	# Wild monsters (src/engine/monster.gd): who joins this fight, and the power its last hit pays.
	var monster = screens.run().monster_for(n) if screens.run() != null and previews(n) else ""
	if monster != "":
		inside.add_child(MonsterUI.section(screens.ui, monster))
	# Battle trials (AdventureRun.trial_for): one more enemy effect you may take on for gold when you win.
	var trial = trial_entry(screens.run(), screens.db(), n) if can_go else {}
	if not trial.is_empty():
		inside.add_child(trial_section(screens, n, trial))
	var details = Label.new()
	details.name = "StopDetails"
	# the first line repeats the kind and name shown above; style and powers are drawn above
	var lines = str(screens.node_details(n, true)).split("\n")
	if lines.size() > 1:
		lines = lines.slice(1)
	details.text = "\n".join(lines)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_font_size_override("font_size", UITheme.fs(14))
	details.add_theme_color_override("font_color", UITheme.DIM)
	inside.add_child(details)
	# a few of the cards they play (UI pass 66: the panel's lower half was empty glass), to open full size
	var foe = screens.run().foes().playable(n.get("enemy", {})) if previews(n) and screens.run() != null else {}
	var picks = key_cards(screens.db(), enemy_cards(screens.db(), foe))
	if not picks.is_empty():
		var cap2 = Label.new()
		cap2.text = "CARDS THEY PLAY"
		UITheme.caption(cap2)
		inside.add_child(cap2)
		var crow = HBoxContainer.new()
		crow.name = "StopEnemyCards"
		crow.add_theme_constant_override("separation", 8)
		inside.add_child(crow)
		var cw = floor((w - 28.0 - 8.0 * (KEY_CARDS - 1)) / KEY_CARDS)
		for cid in picks:
			var info = screens.ui._card_info(cid)
			var c = screens.ui._card_widget(crow, info, "none", Vector2(cw, round(cw * 1.4)), true, func(): screens.ui.open_card_zoom(info), "")
			c.set_meta("zoom_card", cid)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var close = UITheme.back(screens.ui._add_button(row, "Close", screens.close_stop_preview))
	close.name = "StopClose"
	close.text = "CLOSE"
	if can_go:
		var go = UITheme.primary(screens.ui._add_button(row, RoadRival.go_text(screens.run(), n, go_text(n)), screens.go_from_preview.bind(str(n["id"]))))
		go.name = "StopGo"
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.custom_minimum_size.y = 56 if UITheme.phone_pages else 50
	else:
		var why = Label.new()
		why.text = "Too far behind you to turn on." if n.get("hunter", false) else ("Waiting at the last boss." if n.get("rival", false) else "Not on your road yet.")
		why.add_theme_color_override("font_color", UITheme.DIM)
		why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(why)
	return veil

# A wrapped line in its own colour (the Hunter's and the rival's words, here and on the map's TRAVEL card).
static func tinted_line(box, name: String, text: String, tone: Color, size: int) -> Label:
	var l = Label.new()
	l.name = name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", UITheme.fs(size))
	l.add_theme_color_override("font_color", tone)
	box.add_child(l)
	return l

# The enemy's painting cut to a wide banner (cover), fading into the panel at its foot.
class EnemyBanner extends Control:
	var art_file = ""
	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("#0a0f26"))
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex != null:
			var ts = tex.get_size()
			var k = max(r.size.x / ts.x, r.size.y / ts.y)
			var src = r.size / k
			draw_texture_rect_region(tex, r, Rect2(Vector2((ts.x - src.x) * 0.5, (ts.y - src.y) * 0.22), src))
		for i in range(10):
			var t = float(i) / 10.0
			draw_rect(Rect2(0, size.y * (0.6 + 0.04 * i), size.x, size.y * 0.04 + 1), Color(0.03, 0.04, 0.10, 0.1 + 0.09 * i))
		draw_rect(r, Color(UITheme.GOLD, 0.35), false, 1.0)

# The card that stands for a battle stop's enemy: its deck's champion (or first champion card), else "".
static func enemy_face(db, n) -> String:
	var foe = n.get("enemy", {})
	var deck = db.decks.get(str(foe.get("deck", "")), {})
	var champ = str(deck.get("champion", ""))
	if champ != "" and db.cards.has(champ):
		return champ
	for id in foe.get("cards", deck.get("cards", [])):
		if db.cards.has(str(id)) and db.cards[str(id)].get("champion", false):
			return str(id)
	return ""

static func enemy_art(db, n) -> String:
	var giant = Giants.of_enemy(n.get("enemy"))   # a giant shows itself, not its deck's champion
	if not giant.is_empty() and ArtFolder.find("giants", giant["id"]) != "":
		return ArtFolder.find("giants", giant["id"])
	var beast = Bounties.of_enemy(n.get("enemy"))
	if not beast.is_empty() and ArtFolder.find("bounties", beast["id"]) != "":
		return ArtFolder.find("bounties", beast["id"])
	var id = enemy_face(db, n)
	if id == "" or not db.has_method("art_file"):
		return ""
	return str(db.art_file(id))

# ---------- what the enemy plays ----------

const POWER_ICON = 60
const BOUNTY_GREEN = Color("#a9e27c")   # fresh tracks, clues
const ENEMY_RING = Color("#e06a5a")
const EFFECT_RING = Color("#c08cff")
const TRIAL_RING = Color("#ffb85a")
const NIGHT_RING = Color("#a9b8ff")     # the night's own effect (src/adventure/day_night.gd)
const PORTENT_RING = Color("#7fd6ff")   # portents: a rule both sides play under

# What a battle stop's enemy brings, for the stop preview (pure data, tested):
# {style_name, style_text, personality, deck: {total, units, spells, other, avg_cost, keywords [names]},
#  powers: [{id, name, text, kind "power"|"effect", art_file}]}. run: the AdventureRun; n: the stop.
static func enemy_brief(run, db, n) -> Dictionary:
	var out = {"style_name": "", "style_text": "", "personality": "", "powers": [],
		"deck": {"total": 0, "units": 0, "spells": 0, "other": 0, "avg_cost": 0.0, "keywords": []}}
	if not previews(n) or run == null:
		return out
	var foe = run.foes().playable(n.get("enemy", {}))
	var foe_id = str(n.get("enemy", {}).get("foe", ""))
	if foe_id != "" and db.foes.has(foe_id):
		var arch = str(db.foes[foe_id].get("archetype", ""))
		out["style_name"] = arch.capitalize()
		out["style_text"] = run.foes().archetype_text(n["enemy"])
		# the archetype line starts with its own name: the chip already says it
		if out["style_text"].begins_with(out["style_name"] + ": "):
			var rest = out["style_text"].substr(out["style_name"].length() + 2)
			out["style_text"] = rest.left(1).to_upper() + rest.substr(1)
	out["personality"] = str(foe.get("personality", "")).capitalize()
	if out["style_name"] == "":
		out["style_name"] = out["personality"]
	out["deck"] = deck_summary(db, enemy_cards(db, foe))
	for e in run.stop_enemy_powers(n):
		var p = db.ability_source(e[0])
		var kind_dir = "relics" if db.relics.has(e[0]) else "powers"
		out["powers"].append({"id": e[0], "name": str(p.get("name", e[0])), "kind": e[1],
			"text": str(p.get("text", "")).trim_prefix("Enemy effect. ").trim_prefix("Enemy power. ").trim_prefix("Boss power. ").trim_prefix("Second phase. ").trim_prefix("Portent. ").trim_prefix("Monster hide. ").trim_prefix("Monster. "),
			"art_file": ArtFolder.find(kind_dir, e[0])})
	return out

# ---------- battles with a mission ----------

static func mission_section(m) -> Control:
	var box = VBoxContainer.new()
	box.name = "MissionSection"
	box.add_theme_constant_override("separation", 5)
	var cap = Label.new()
	cap.name = "MissionCaption"
	cap.text = "MISSION: " + str(m["name"]).to_upper()
	UITheme.caption(cap)
	cap.add_theme_color_override("font_color", MissionUI.colour(m["kind"]))
	box.add_child(cap)
	box.add_child(MissionUI.sample(m))
	var words = Label.new()
	words.name = "MissionText"
	words.text = "%s Mission done: +%d gold." % [MissionUI.Mission.words(m), int(m.get("gold", 0))]
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size", UITheme.fs(14))
	words.add_theme_color_override("font_color", UITheme.TEXT)
	box.add_child(words)
	return box

# What the chains of this battle pay (src/adventure/spotlight.gd says which battles have them).
static func chains_section() -> Control:
	var box = VBoxContainer.new()
	box.name = "ChainsSection"
	box.add_theme_constant_override("separation", 5)
	var cap = Label.new()
	cap.text = "CHAINS: PLAY SEVERAL CARDS A ROUND"
	UITheme.caption(cap)
	cap.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT)
	box.add_child(cap)
	for step in Heroics.chains():
		tinted_line(box, "Chain%d" % int(step["at"]), "Card %d of a round: %s" % [int(step["at"]), str(step["text"])], UITheme.TEXT, 14)
	tinted_line(box, "ChainsBoth", "The enemy chains cards too.", UITheme.DIM, 14)
	return box

# ---------- battle trials ----------

# The trial a battle stop offers, for the preview: {id, name, text, kind "trial", art_file, gold, taken}; {} when none.
static func trial_entry(run, db, n) -> Dictionary:
	if run == null or not run.has_method("trial_for"):
		return {}
	var pid = run.trial_for(n)
	if pid == "":
		return {}
	var p = db.ability_source(pid)
	return {"id": pid, "name": str(p.get("name", pid)), "kind": "trial", "gold": run.trial_gold(n), "taken": run.trial_taken(n),
		"text": str(p.get("text", "")).trim_prefix("Enemy effect. ").trim_prefix("Enemy power. "),
		"art_file": ArtFolder.find("relics" if db.relics.has(pid) else "powers", pid)}

static func trial_section(screens, n, t) -> Control:
	var box = VBoxContainer.new()
	box.name = "TrialSection"
	box.add_theme_constant_override("separation", 6)
	var cap = Label.new()
	cap.text = "OPTIONAL TRIAL:  +%d GOLD IF YOU WIN WITH IT" % int(t["gold"])
	UITheme.caption(cap)
	cap.add_theme_color_override("font_color", TRIAL_RING)
	box.add_child(cap)
	box.add_child(power_row(t))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var b = screens.ui._add_button(row, "TRIAL TAKEN: UNDO" if t["taken"] else "TAKE THE TRIAL", toggle_trial.bind(screens, str(n["id"])))
	b.name = "TrialToggle"
	if not t["taken"]:
		UITheme.pick(b)
	b.tooltip_text = "The enemy gains this effect for this battle; win it for %d extra gold. Your choice stays until you go in." % int(t["gold"])
	return box

static func toggle_trial(screens, id):
	var run = screens.run()
	if run.trial_taken(run.node(id)):
		run.drop_trial()
	else:
		run.take_trial(id)
	screens.ui.save_run()
	screens.open_stop_preview(id)

# The cards that stand for an enemy's deck in its stop panel: champions first, then the ones it holds most copies
# of, the costlier first; each once, at most `most`.
const KEY_CARDS = 4
static func key_cards(db, ids, most := KEY_CARDS) -> Array:
	var count = {}
	for id in ids:
		if db.cards.has(id):
			count[id] = int(count.get(id, 0)) + 1
	var keys = count.keys()
	keys.sort_custom(func(a, b):
		var ca = 1 if db.cards[a].get("champion", false) else 0
		var cb = 1 if db.cards[b].get("champion", false) else 0
		if ca != cb:
			return ca > cb
		if count[a] != count[b]:
			return count[a] > count[b]
		if int(db.cards[a].get("cost", 0)) != int(db.cards[b].get("cost", 0)):
			return int(db.cards[a].get("cost", 0)) > int(db.cards[b].get("cost", 0))
		return str(a) < str(b))
	return keys.slice(0, most)

# The card ids of an enemy's deck (inline list, counts, or a named deck), repeats included.
static func enemy_cards(db, foe) -> Array:
	var src = foe.get("cards", null)
	if src == null and db.decks.has(str(foe.get("deck", ""))):
		src = db.decks[str(foe["deck"])].get("cards", {})
	var out = []
	if typeof(src) == TYPE_ARRAY:
		for id in src:
			out.append(str(id))
	elif typeof(src) == TYPE_DICTIONARY:
		for id in src:
			for i in range(int(src[id])):
				out.append(str(id))
	return out

# Units, spells, the rest, average cost and the three keywords most of its cards carry.
static func deck_summary(db, ids) -> Dictionary:
	var out = {"total": 0, "units": 0, "spells": 0, "other": 0, "avg_cost": 0.0, "keywords": []}
	var cost = 0
	var kw = {}
	for id in ids:
		if not db.cards.has(id):
			continue
		var c = db.cards[id]
		out["total"] += 1
		cost += int(c.get("cost", 0))
		match str(c.get("type", "")):
			"unit":
				out["units"] += 1
			"spell":
				out["spells"] += 1
			_:
				out["other"] += 1
		for k in c.get("keywords", []):
			if db.keywords.has(k):
				kw[k] = kw.get(k, 0) + 1
	if out["total"] > 0:
		out["avg_cost"] = snappedf(float(cost) / out["total"], 0.1)
	var keys = kw.keys()
	keys.sort_custom(func(a, b): return kw[a] > kw[b] or (kw[a] == kw[b] and str(a) < str(b)))
	for k in keys.slice(0, 3):
		out["keywords"].append(str(db.keywords[k].get("name", k)))
	return out

# How the enemy plays, in one quiet line (clean-up 2026-12-23: it was a second row of chips under the stakes):
# "Control deck: 11 units, 6 spells, 3 other, average cost 2.2. Attune, Fated."
static func deck_line(brief) -> String:
	var d = brief["deck"]
	var out = (str(brief["style_name"]) + " deck") if brief["style_name"] != "" else "Their deck"
	if d["total"] > 0:
		var bits = ["%d units" % d["units"], "%d spells" % d["spells"]]
		if d["other"] > 0:
			bits.append("%d other" % d["other"])
		out += ": %s, average cost %s" % [", ".join(PackedStringArray(bits)), str(d["avg_cost"])]
	if not d["keywords"].is_empty():
		out += ". " + ", ".join(PackedStringArray(d["keywords"]))
	return out + "."

# What a battle stop puts at stake, as [icon kind, words, colour]: first the risk (elites and bosses fight harder
# than a plain battle), then each thing a win pays from the stop's reward chain (gold, powers, relics, cards...),
# and an Oath when one may be sworn after it. Pure (tests/suites/ui_pass_55.gd).
const RISK = Color("#e88a6a")
const PAYS = Color("#9fd89a")
# How long the guard of a boss stop is: shorter where your cards don't chain (src/adventure/spotlight.gd).
static func guard_pips(run, n) -> int:
	return int(BossGuard.config(Heroics.data()["guard"], n.get("next", []).is_empty(), run == null or Spotlight.chains(run, n)).get("pips", 0))

static func stakes(run, n, heroic = false, planning = false) -> Array:
	var out = NightUI.stakes(run, n)
	var t = str(n.get("type", ""))
	for h in HeistUI.stakes(run, n):   # a heist: what it does to the alarm, and what you may lift there
		out.append([h[0], h[1], PAYS if h[2] else RISK])
	if t == "elite":
		# 3-star roads and harder (RunPressure.hard_elite, boosted power settings): the elite opens with extra gems
		var hard = run != null and not n.get("rival", false) and RunPressure.applies(run) and RunPressure.hard_elite(run)
		out.append(["sword", ("TOUGHER: +%d MANA" % RunPressure.ELITE_GEMS) if hard else "TOUGHER FIGHT", RISK])
	elif t == "boss":
		var parts = Giants.of_enemy(n.get("enemy")).get("parts", []).size()
		out.append(["sword", "BOSS FIGHT" if parts == 0 else "GIANT: %d PARTS TO BREAK" % parts, RISK])
		if heroic:   # its guard bar (src/engine/boss_guard.gd)
			out.append(["shield", "GUARD %d: BREAK IT" % guard_pips(run, n), RISK])
		if planning and run != null and not Plans.for_stop(run, n).is_empty():   # its big moves (src/adventure/plans.gd)
			out.append(["bell", "PLANS: STOP ITS BIG MOVES", RISK])
		if run != null and run.is_scouted(n):
			out.append(["heart", "SCOUTED: %d%% LESS HEALTH" % run.SCOUT_PERCENT, PAYS])
	var r = n.get("reward", {})
	var gold = int(r["gold"]) if typeof(r) == TYPE_DICTIONARY and r.has("gold") else 0
	var at_night = NightUI.pay_stakes(run, n, PAYS, gold)
	if gold > 0 and at_night.is_empty():
		out.append(["coin", "%d gold" % gold, PAYS])
	out.append_array(at_night)
	if not Giants.of_enemy(n.get("enemy")).is_empty():
		out.append(["coin", "+%d gold per part" % int(Giants.numbers().get("gold", 0)), PAYS])
	var step = r
	var guard = 0
	while typeof(step) == TYPE_DICTIONARY and guard < 12:
		guard += 1
		var what = str(step.get("choose", ""))
		var rar = str(step.get("min_rarity", ""))
		var tag = (" (%s)" % rar) if rar == "legendary" else (" (%s+)" % rar) if rar != "" and rar != "common" else ""
		match what:
			"power":
				out.append(["power", "Power" + tag, PAYS])
			"relic":
				out.append(["relic", "Relic" + tag, PAYS])
			"card":
				out.append(["card", "Card" + tag, PAYS])
			"item":
				out.append(["item", "Item" + tag, PAYS])
			"champion":
				out.append(["unit", "Support champion", PAYS])
			"":
				pass
			_:
				out.append(["spark", what.capitalize() + tag, PAYS])
		if guard == 1 and run != null:   # its first choice, or the elite itself (src/adventure/recruits.gd)
			var recruit = Recruits.of_stop(run, n)
			if not recruit.is_empty():
				out.append(["unit", "or recruit " + str(run.db.cards[recruit["card"]]["name"]), Recruits.COLOR])
		step = step.get("then")
	if heroic and t == "boss" and not n.get("next", []).is_empty():
		out.append(["star", "Your Ultimate grows", PAYS])
	if run != null and BossChoice.prize_of(n) != "":   # what only this final boss pays
		out.append([BossChoice.prize(run, n)["icon"], BossChoice.prize(run, n)["name"], PAYS])
	if run != null and Oaths.offer_here(run, n):
		out.append(["star", "Oath", PAYS])
	return out

static func _stake_chip(row, st, chip_name):
	var p = PanelContainer.new()
	p.name = chip_name
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.12, 0.8)
	sb.border_color = Color(st[2], 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.corner_detail = 1
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(p)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	h.add_child(StatIcon.make(st[0], 15, st[2]))
	var l = Label.new()
	l.text = st[1]
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", UITheme.fs(13))
	l.add_theme_color_override("font_color", st[2].lerp(Color.WHITE, 0.35))
	h.add_child(l)

# One enemy power: its round picture, name and full words (phones have no hover, so the words are always shown).
static func power_row(p) -> Control:
	var row = HBoxContainer.new()
	row.name = "EnemyPower"
	row.set_meta("power_id", p["id"])
	row.add_theme_constant_override("separation", 12)
	var icon = PowerIcon.new().setup(p["art_file"], {"effect": EFFECT_RING, "trial": TRIAL_RING, "portent": PORTENT_RING, "night": NIGHT_RING, "hide": BOUNTY_GREEN}.get(p["kind"], ENEMY_RING), POWER_ICON)
	row.add_child(icon)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	var title = Label.new()
	title.name = "PowerName"
	title.text = p["name"].to_upper() + {"effect": "   STOP EFFECT", "phase": "   SECOND PHASE", "stolen": "   TAKEN FROM YOU"}.get(p["kind"], "")
	UITheme.heading(title, 15, UITheme.GOLD_BRIGHT, 1, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var words = Label.new()
	words.name = "PowerText"
	words.text = p["text"].trim_prefix("Giant part. ") if p["kind"] == "part" else p["text"]
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size", UITheme.fs(14))
	words.add_theme_color_override("font_color", UITheme.TEXT)
	col.add_child(words)
	return row

# A power's picture cut to a circle in a coloured ring (a drawn glyph when it has no picture).
class PowerIcon extends Control:
	const CardWidget = preload("res://src/ui/card_widget.gd")
	var art_file = ""
	var ring = Color.WHITE
	var _tex = null   # held here: the shared picture cache may drop it while this icon still draws it

	func setup(file, colour, side) -> Control:
		name = "PowerIcon"
		art_file = str(file)
		ring = colour
		custom_minimum_size = Vector2(side, side)
		size = custom_minimum_size
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _ready():
		set_process(false)

	func _picture() -> Variant:
		if _tex != null or art_file == "":
			return _tex
		CardWidget.pending_art = false
		_tex = CardWidget.card_texture(art_file, 256, is_inside_tree())
		if _tex == null and CardWidget.pending_art:
			set_process(true)
		return _tex

	func _process(_delta):
		if _picture() != null:
			set_process(false)
			queue_redraw()

	func _draw():
		var c = size / 2.0
		var r = min(size.x, size.y) / 2.0 - 3.0
		draw_circle(c, r + 3.0, Color(ring, 0.18))
		var tex = _picture()
		if tex != null:
			var pts = PackedVector2Array()
			var uvs = PackedVector2Array()
			var cols = PackedColorArray()
			var ts = tex.get_size()
			var side = min(ts.x, ts.y)
			var origin = Vector2((ts.x - side) / 2.0, (ts.y - side) * 0.3)
			for i in range(48):
				var dir = Vector2.RIGHT.rotated(TAU * i / 48.0)
				pts.append(c + dir * r)
				var px = origin + (Vector2(0.5, 0.5) + dir * 0.5) * side
				uvs.append(Vector2(px.x / ts.x, px.y / ts.y))
				cols.append(Color.WHITE)
			draw_polygon(pts, cols, uvs, tex)
		else:
			draw_circle(c, r, ring.darkened(0.78))
			# a small horned crest: the enemy's mark
			var h = r * 0.5
			draw_colored_polygon(PackedVector2Array([c + Vector2(-h, -h * 0.2), c + Vector2(-h * 0.5, h * 0.8), c + Vector2(0, h * 0.35),
				c + Vector2(h * 0.5, h * 0.8), c + Vector2(h, -h * 0.2), c + Vector2(h * 0.35, h * 0.15), c + Vector2(0, -h),
				c + Vector2(-h * 0.35, h * 0.15)]), Color(ring, 0.85))
		draw_arc(c, r + 0.5, 0, TAU, 48, Color("#0a0d18"), 4.0, true)
		draw_arc(c, r + 0.5, 0, TAU, 48, ring, 2.5, true)
