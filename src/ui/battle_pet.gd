extends "res://src/ui/pet.gd"
# Your pet in battle (src/progression/pets.gd): it sits in a free spot in the bottom-right corner (free_spot.gd), hops for
# your kills, Nexus hits, level-ups and wins, droops at big hits and losses, dozes off when nothing happens, and
# can be petted. Lives on main (not the page), like Posy, so the battle redrawing after every move does not reset
# it; poll() reads the battle and does everything, so tests drive it without the scene tree.

const SIDE = 84.0
const FreeSpot = preload("res://src/ui/free_spot.gd")
const PC_SIDES = [140.0, 120.0, 100.0, 84.0, 72.0, 60.0]   # as big as the free corner allows (Thomas, 2026-12-08: "rise the size limit")
const PHONE_SIDES = [104.0, 88.0, 76.0, 64.0, 56.0, 48.0]

var ui                     # main.gd
var _game = null
var _fx_seen = 0
var _moves = 0
var _foes = 0
var _over = false
var _place_t = 0.0
var _spot_key = []
var _settled_in = -1     # the battle whose spot is taken (battle_serial)
var spot = null          # where it stands now (global Rect2), null = the old place under Auto pass

func _init(main_ui = null):
	super("", SIDE)
	ui = main_ui
	name = "BattlePet"
	z_index = 40
	visible = false
	if ui != null:
		on_pat = ui.pet_patted
		on_sound = ui.pet_sound

# On the table now: a battle against the AI that you are playing (not a replay), with a pet worn.
func active() -> bool:
	return ui != null and ui.screen == "combat" and ui.game != null and ui.ai_enabled and not ui.watching and ui.pet_kind() != ""

func _process(delta):
	poll(delta)
	if visible:
		queue_redraw()

func poll(delta = 0.0):
	if ui == null:
		return
	visible = active()
	if not visible:
		_game = null
		return
	set_kind(ui.pet_kind())
	step(delta)
	var game = ui.game
	if not is_same(game, _game):
		_game = game
		_fx_seen = game.fx.size()
		_moves = game.history.size()
		_foes = game.players[1 - ui.ME]["board"].size()
		_over = game.phase == "over"
		quiet = 0.0
		if mood == "sleep":
			mood = ""
	_read(game)
	_place_t -= delta
	if (_place_t <= 0.0 or not settled()) and is_inside_tree():
		_place_t = 0.25
		_place()
	if is_inside_tree() and not settled():
		visible = false   # out of sight until its spot for this battle is taken (it never jumps in front of you)

func _read(game):
	if game.fx.size() < _fx_seen:
		_fx_seen = 0
	var best = ""
	for e in game.fx.slice(_fx_seen):
		var m = Pets.mood_for_fx(e, ui.ME)
		if m == "happy" or (m == "sad" and best == ""):
			best = m
	_fx_seen = game.fx.size()
	var foes = game.players[1 - ui.ME]["board"].size()
	if foes < _foes and best == "":
		best = "happy"   # an enemy unit left the board
	_foes = foes
	if game.history.size() != _moves:
		_moves = game.history.size()
		quiet = 0.0
		if mood == "sleep":
			act("")
	if game.phase == "over" and not _over:
		_over = true
		best = "happy" if game.winner == ui.ME else "sad"
	if best != "":
		act(best)

# In the bottom-right corner (Thomas, 2026-12-08: a spot that "does not cover anything", then "I think right is
# better for pet"): the lowest, rightmost free square there, a size smaller when the corner is tight; under the Auto pass switch only when the
# corner has no room at all. Taken once per battle and kept (see below).
func _place():
	var root = ui.screen_root if is_instance_valid(ui.screen_root) else null
	if root == null or not root.is_inside_tree():
		return
	if ui.game == null or ui.game.phase == "mulligan":
		return   # the opening hand: it waits off the table, so the cards moving away never move it
	var view = get_viewport_rect().size
	# Once per battle (2.6 playtest, Thomas: "pets and posy keep moving", in the opening hand too): the spot is taken
	# when the battle page is first laid out after the opening hand, and kept until the battle ends (or the window
	# changes size). The hand's whole strip counts as taken, since the hand fans wider as it grows.
	var key = [ui.battle_serial, view, UITheme.phone]
	if key != _spot_key:
		spot = pick_spot(FreeSpot.solids(root, view, [self]) + FreeSpot.reserved(ui), view, PHONE_SIDES if UITheme.phone else PC_SIDES)
		if FreeSpot.laid_out(ui):
			_spot_key = key
			_settled_in = ui.battle_serial
	if spot != null:
		size = spot.size
		custom_minimum_size = spot.size
		global_position = spot.position
		return
	_old_place(root, view)

# The spot for a pet among `solid` rectangles: the first side in `sides` that fits the bottom-right corner.
static func pick_spot(solid: Array, view: Vector2, sides: Array) -> Variant:
	var places = [FreeSpot.bottom_right(view)]
	if view.y > view.x:   # upright that corner holds the dial and your Ultimate: anywhere free on the right (it stood on the enemy's deck)
		places.append(Rect2(view.x * 0.34, view.y * 0.03, view.x * 0.66 - 4.0, view.y * 0.97 - 4.0))
	for place in places:
		for s in sides:
			var r = FreeSpot.find(solid, place, s, 6.0, 6.0, true)
			if r != null:
				return r
	return null

# Under the Auto pass switch in the right column (before 2026-12-08), kept on the screen.
func _old_place(root, view):
	var ap = root.find_child("AutoPass", true, false)
	if ap == null or not ap.is_inside_tree():
		return
	size = Vector2(SIDE, SIDE)
	var r = ap.get_global_rect()
	var x = r.get_center().x - size.x / 2.0
	var y = r.end.y + 6.0
	global_position = Vector2(clamp(x, 0.0, view.x - size.x), clamp(y, 0.0, view.y - size.y))

# Its spot for this battle is taken (the opening hand is kept and the page laid out): until then it stays hidden.
func settled() -> bool:
	return ui != null and ui.game != null and ui.game.phase != "mulligan" and _settled_in == ui.battle_serial
