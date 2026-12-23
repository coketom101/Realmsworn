extends RefCounted
# The light on the board follows the fight (Thomas, 2026-12-22): warm gold while you have the upper hand, a cold dark
# red creeping over the line while you are losing, and plain in an even fight. When the lead changes hands a band of
# light crosses the table from the side that took it.
#   balance(game, me)   -1 (lost) .. 1 (won), from what both players can see (pure, tests/suites/game_drama2.gd)
#   play(...)           glides the table's glass (battle_table.gd `mood`) and the painting behind it (backdrop.gd
#                       set_turn) from the last light to this one, once the move's blows have landed
const Drama = preload("res://src/ui/drama/drama.gd")
const GLIDE = 1.3
const EVEN = 0.18      # less than this either way is an even fight
const GOLD = Color(1.0, 0.78, 0.4)
const RED = Color(0.95, 0.2, 0.16)

static var now = 0.0
static var _battle = -1

static func balance(game, me: int) -> float:
	var frac = [0.0, 0.0]
	var might = [0.0, 0.0]
	for s in range(2):
		var p = game.players[s]
		frac[s] = clampf(float(p["nexus"]) / max(1.0, float(p.get("max_nexus", p["nexus"]))), 0.0, 1.0)
		for u in p["board"]:
			might[s] += max(0.0, float(game.power_of(u))) + max(0.0, float(game.health_of(u)))
	var board = (might[me] - might[1 - me]) / (might[0] + might[1] + 12.0)
	return clampf(0.75 * (frac[me] - frac[1 - me]) + 0.6 * board, -1.0, 1.0)

# How strongly it shows: nothing while the fight is even, all of it from a clear lead on.
static func strength(b: float) -> float:
	return sign(b) * smoothstep(EVEN, 0.7, absf(b))

# Whether the lead went to the other side: -1, 0 or 1 (the side it went to, seen from yours).
static func turned(from: float, to: float) -> int:
	return int(sign(to)) if absf(to) > EVEN and (from <= EVEN if to > 0 else from >= -EVEN) else 0

static func play(table, backdrop, battle: int, b: float, at: float):
	if not Drama.on():
		b = 0.0
	if _battle != battle:
		_battle = battle
		now = 0.0
	var from = now
	now = b
	if not is_instance_valid(table):
		return
	var a = strength(from)
	var z = strength(b)
	table.mood = a
	if not table.is_inside_tree() or is_equal_approx(a, z):
		_light(table, backdrop, z)
		return
	_light(table, backdrop, a)
	var t = Drama.tween(table)
	t.tween_interval(max(0.001, at))
	if turned(from, b) != 0:
		t.tween_callback(func(): _wave(table, turned(from, b)))
	t.tween_method(func(k): _light(table, backdrop, k), a, z, GLIDE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

static func _light(table, backdrop, k: float):
	if is_instance_valid(table) and table.mood != k:
		table.mood = k
		table.queue_redraw()
	if is_instance_valid(backdrop):
		backdrop.set_turn(GOLD if k > 0.0 else RED, absf(k))

# The band of light: one still strip that is moved, never redrawn.
static func _wave(table, dir: int):
	var r = table.table_rect()
	if r.size.x <= 0:
		return
	var band = Wave.new()
	band.colour = GOLD if dir > 0 else RED
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h = r.size.y * 0.42
	band.size = Vector2(r.size.x, h)
	table.add_child(band)
	var low = r.end.y - h
	band.position = Vector2(r.position.x, low if dir > 0 else r.position.y)
	band.modulate.a = 0.0
	var t = Drama.tween(band).set_parallel(true)
	t.tween_property(band, "position:y", r.position.y if dir > 0 else low, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(band, "modulate:a", 1.0, 0.25)
	t.tween_property(band, "modulate:a", 0.0, 0.4).set_delay(0.55)
	t.chain().tween_callback(band.queue_free)

class Wave extends Control:
	var colour = Color.WHITE
	func _draw():
		var none = Color(colour, 0.0)
		var lit = Color(colour, 0.3)
		var m = size.y / 2.0
		for y in [0.0, m]:
			draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(size.x, y), Vector2(size.x, y + m), Vector2(0, y + m)]),
				PackedColorArray([none, none, lit, lit] if y == 0.0 else [lit, lit, none, none]))
