extends "res://src/ui/pet.gd"
# Your pet in battle (src/progression/pets.gd): it sits under the Auto pass switch in the right column, hops for
# your kills, Nexus hits, level-ups and wins, droops at big hits and losses, dozes off when nothing happens, and
# can be petted. Lives on main (not the page), like Posy, so the battle redrawing after every move does not reset
# it; poll() reads the battle and does everything, so tests drive it without the scene tree.

const SIDE = 84.0

var ui                     # main.gd
var _game = null
var _fx_seen = 0
var _moves = 0
var _foes = 0
var _over = false
var _place_t = 0.0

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
	if _place_t <= 0.0 and is_inside_tree():
		_place_t = 0.25
		_place()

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

# Under the Auto pass switch in the right column (PC and phone layouts alike), kept on the screen.
func _place():
	var root = ui.screen_root if is_instance_valid(ui.screen_root) else null
	var ap = root.find_child("AutoPass", true, false) if root != null else null
	if ap == null or not ap.is_inside_tree():
		return
	var r = ap.get_global_rect()
	var view = get_viewport_rect().size
	var x = r.get_center().x - size.x / 2.0
	var y = r.end.y + 6.0
	global_position = Vector2(clamp(x, 0.0, view.x - size.x), clamp(y, 0.0, view.y - size.y))
