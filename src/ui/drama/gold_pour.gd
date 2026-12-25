extends RefCounted
# Gold you win pours into your purse: coins burst from where it is named (the reward page's gold line, else the
# middle of the page), hang for a moment, then stream into the run bar's gold count, which jumps as they arrive.
# coins() and path() are pure; pour() draws them on the page as a few small coin icons, gone in a second.
const Drama = preload("res://src/ui/drama/drama.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const FLY = 0.62
const GAP = 0.035
const START = 0.12

# How many coins stand for this much gold.
static func coins(gold: int) -> int:
	return Drama.pieces(clampi(4 + int(sqrt(float(max(0, gold))) * 1.1), 5, 22)) if gold > 0 else 0

# Where a coin is at k (0..1): thrown up out of the pile, then drawn into the purse.
static func path(from: Vector2, to: Vector2, throw: Vector2, k: float) -> Vector2:
	var out = from + throw * (1.0 - pow(1.0 - min(1.0, k * 2.2), 2.0))
	return out.lerp(to, pow(clampf((k - 0.3) / 0.7, 0.0, 1.0), 2.4))

# count: the gold number in the run bar, just built; it is placed by the next frame.
static func pour(ui, count, gold: int):
	if not Drama.on() or UITheme.reduced_motion or not ui.is_inside_tree() or gold <= 0:
		return
	var tree = ui.get_tree()   # (kept: the page may be gone after the first frame)
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(ui) or not ui.is_inside_tree() or not is_instance_valid(count) or not count.is_inside_tree():
		return
	var page = ui.screen_root
	var chest = page.find_child("RewardChest", true, false)
	if chest != null and not chest.opened:   # the gold is in the chest: it flies out as the lid breaks
		await chest.cracked
		if not is_instance_valid(count) or not count.is_inside_tree() or not is_instance_valid(page):
			return
		count._roll(count.value - gold, count.value)
	var line = page.find_child("RewardGoldLine", true, false) if chest == null else null
	var from = line.get_global_rect().get_center() if line != null and line.is_visible_in_tree() else page.get_global_rect().get_center()
	var to = count.get_global_rect().get_center()
	var layer = Control.new()
	layer.name = "GoldPour"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 45
	page.add_child(layer)
	var rng = RandomNumberGenerator.new()
	rng.seed = gold
	var n = coins(gold)
	var home = layer.get_global_transform().affine_inverse()
	var purse = weakref(count)   # (the bar may be made anew while coins are in the air)
	for i in range(n):
		var c = StatIcon.make("coin", 22)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.pivot_offset = Vector2(11, 11)
		c.modulate.a = 0.0
		layer.add_child(c)
		var throw = Vector2(rng.randf_range(-130, 130), rng.randf_range(-95, 25))
		var turns = rng.randf_range(2.0, 4.0)
		var t = c.create_tween()
		t.tween_interval(START + GAP * i)
		t.tween_callback(func(): c.modulate.a = 1.0)
		t.tween_method(func(k):
			c.position = home * path(from, to, throw, k) - Vector2(11, 11)
			c.scale = Vector2(0.35 + 0.65 * abs(cos(k * TAU * turns)), 1.0) * (1.25 - 0.45 * k), 0.0, 1.0, FLY)
		t.tween_callback(func():
			c.hide()
			if purse.get_ref() != null:
				_bump(purse.get_ref())
			if i % 4 == 0:
				ui.sfx("coins" if i == 0 else "pick"))
	var end = layer.create_tween()
	end.tween_interval(START + GAP * n + FLY + 0.1)
	end.tween_callback(layer.queue_free)

static func _bump(count):
	count.pivot_offset = count.size / 2
	var t = count.create_tween()
	t.tween_property(count, "scale", Vector2.ONE * 1.28, 0.03)
	t.tween_property(count, "scale", Vector2.ONE, 0.1)
