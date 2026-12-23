extends RefCounted
# The road rival on screen (2026-12-22; rules in src/adventure/road_rival.gd): their portrait on the stop they race you
# to, the chip with their name and how much they have taken, and the words for the run bar's road. The portrait and the
# chip open the duel's own stop preview (RoadRival.ID): what they carry so far and how the race works.
const RoadRival = preload("res://src/adventure/road_rival.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const HunterUI = preload("res://src/ui/hunter_ui.gd")
const Movers = preload("res://src/ui/map_movers.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const BLUE = RoadRival.COLOR
const BLUE_SOFT = RoadRival.SOFT
const BESIDE = 32.0   # from a stop's centre to their portrait's box: just clear of the stop's ring

static var last = {}   # {"run": key, "at": stop id} where their portrait stood on the last map

# The stop they stand at: the one they race you to, else the last boss's (they wait there for you).
static func stands_at(run) -> String:
	if not RoadRival.active(run.state):
		return ""
	var at = RoadRival.eye(run.state)
	if at != "":
		return at
	for n in run.adventure().get("nodes", []):
		if RoadRival.bars(run, n) and not n.has("secret"):
			return str(n["id"])
	return ""

# Puts their portrait on the map's view; it walks there from where the last map showed it. Null without a rival.
static func add_token(host, view, centers, dir) -> Variant:
	var run = host.run()
	var at = stands_at(run)
	if not centers.has(at):
		return null
	var ui = host.ui
	var token = Token.new().setup(str(host.db().art_file(face(run))))
	token.portrait.moving = not UITheme.reduced_motion and ui.effects_level() != "off"
	token.tooltip_text = "%s, your rival\n%s" % [run.state["rival"]["name"], RoadRival.rules_text()]
	token.pressed.connect(host.open_stop_preview.bind(RoadRival.ID))
	var side = side_of(at, centers, dir, RoadRival.eye(run.state) == "")
	token.portrait.beside = side
	var to = spot(centers[at], side)
	token.position = to
	token.axis = 1 if dir == "up" else 0
	if view.on_land:   # on the living map they walk under their portrait
		token.embody(side)
	view.add_child(token)
	var key = "%s|%s|%s" % [run.state.get("adventure", ""), run.state.get("seed", 0), run.state.get("floor", 1)]
	if token.portrait.moving and last.get("run", "") == key and str(last["at"]) != at and centers.has(str(last["at"])):
		HunterUI.walk(token, spot(centers[str(last["at"])], side), to, 0.35)
	last = {"run": key, "at": at}
	return token

# They stand beside their stop (above it they would hide the name of the stop overhead): on its far side while they race
# you there (1), before it once they bar the way to the last boss (-1). On a road up the screen the stops on the right
# have the page's edge beside them, so there they stand on the left.
static func side_of(at: String, centers, dir, barring: bool) -> int:
	if barring:
		return -1
	if dir == "up":
		for id in centers:
			if centers[id].x > centers[at].x + 1.0:
				return 1
		return -1
	return 1

static func spot(center: Vector2, side: int) -> Vector2:
	return center + Vector2(BESIDE if side > 0 else -BESIDE - 64, -30)

static func face(run) -> String:
	return str(run.db.champions[run.state["rival"]["champion"]]["card"])

# "RIVAL: KAITO, 3 TAKEN": opens their preview. Null without a rival.
static func add_chip(host, row) -> Variant:
	var run = host.run()
	if not RoadRival.active(run.state):
		return null
	var waiting = RoadRival.eye(run.state) == ""
	return HunterUI.chip(host, row, "RivalChip", RoadRival.chip_text(run.state), RoadRival.ID, RoadRival.rules_text(), BLUE, BLUE_SOFT, waiting)

# Their portrait in a blue ring, pressed to open the preview.
class Token extends Button:
	var portrait
	var axis = 0
	var figure = null   # Movers.Figure on the living map
	func setup(file):
		name = "RivalToken"
		flat = true
		size = Vector2(64, 60)
		custom_minimum_size = size
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		portrait = AdventureFeel.ChampionToken.new().setup(file)
		portrait.name = "RivalPortrait"
		portrait.ring = BLUE
		portrait.ring_bright = BLUE_SOFT
		portrait.bob = PI   # out of step with yours
		add_child(portrait)
		return self

	func embody(side: int):
		figure = Movers.Figure.new().setup("cloak", BLUE, 44.0, Vector2(32 + side * 4, 56), 7.0)
		figure.moving = portrait.moving
		figure.look = -side   # towards the stop
		portrait.beside = 0
		portrait.scale = Vector2(0.72, 0.72)
		portrait.position = Vector2(9 + side * 4, -50)
		add_child(figure)
		move_child(figure, 0)
