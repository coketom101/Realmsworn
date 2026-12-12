extends RefCounted
# A card you can't play now says so at once (2026-12-12, game feel: dragging one did nothing at all, and a tap only
# changed the prompt line). The card shakes its head, the reason rises over it in a small red plate, and when the
# mana is short your mana counter flashes red. The low buzz ("deny") is played by the caller.
# Reduced motion keeps the words and the flash and drops the shake. Nothing here touches the battle.

const UITheme = preload("res://src/ui/ui_theme.gd")
const SHAKE = [-7.0, 6.0, -4.0, 2.0, 0.0]   # degrees, each step SHAKE_STEP long
const SHAKE_STEP = 0.05
const RISE = 46.0       # how far the reason floats up (pixels)
const SHOW = 1.1        # seconds the reason stays before it fades
const RED = Color(1.0, 0.42, 0.38)

# The short words for a refusal (Combat.why_not_playable gives a sentence; the plate wants a few capitals).
static func words(reason: String, short_of_mana: bool) -> String:
	if short_of_mana:
		return "NOT ENOUGH MANA"
	var r = reason.strip_edges()
	if r == "":
		return "CAN'T PLAY THAT NOW"
	if r.begins_with("Only spells") or r.begins_with("Slow and Focus"):
		return "NOT DURING A FIGHT"
	if r.begins_with("Your board is full"):
		return "BOARD FULL"
	if r.begins_with("There is no valid target"):
		return "NO TARGET"
	if r.ends_with("is already on your board."):
		return "ALREADY IN PLAY"
	return r.trim_suffix(".").to_upper()

# The prompt line beside the plate: for a mana shortfall it adds what the plate can't say (what you have), instead
# of repeating "Not enough mana" (UI pass 55, from the game feel thread); other reasons keep their sentence.
static func prompt(game, p: int, i: int) -> String:
	var c = game.card(game.players[p]["hand"][i])
	if game.can_afford(p, c):
		return str(game.why_not_playable(p, i))
	var have = int(game.players[p]["mana"])
	var spell = int(game.players[p]["spell_mana"]) if c["type"] in game.SPELL_MANA_TYPES else 0
	return "%s costs %d mana. You have %d%s." % [c["name"], int(game.play_cost(p, c)), have + spell, " with spell mana" if spell > 0 else ""]

# Plays the refusal on hand card `card` (a CardWidget in the tree). mana: your mana widget to flash, or null.
# layer: a full-screen Control to float the words on (the battle page).
static func play(card: Control, text: String, mana, layer: Control):
	if not is_instance_valid(card) or not card.is_inside_tree():
		return
	if not UITheme.reduced_motion:
		var rot = card.rotation_degrees
		card.pivot_offset = card.size / 2
		var t = card.create_tween()
		for d in SHAKE:
			t.tween_property(card, "rotation_degrees", rot + d, SHAKE_STEP).set_trans(Tween.TRANS_SINE)
	var flash = card.create_tween()
	card.self_modulate = Color(1.0, 0.7, 0.7)
	flash.tween_property(card, "self_modulate", Color.WHITE, 0.35)
	if is_instance_valid(mana) and mana is CanvasItem and mana.is_inside_tree():
		var mt = mana.create_tween()
		mt.tween_property(mana, "modulate", Color(1.6, 0.45, 0.4), 0.08)
		mt.tween_property(mana, "modulate", Color.WHITE, 0.12)
		mt.tween_property(mana, "modulate", Color(1.6, 0.45, 0.4), 0.08)
		mt.tween_property(mana, "modulate", Color.WHITE, 0.25)
	if is_instance_valid(layer) and text != "":
		_words(card, text, layer)

static func _words(card: Control, text: String, layer: Control):
	for old in layer.get_children():
		if old.name == "RefuseWords":
			old.queue_free()   # one at a time: a second refusal replaces the first
	# a plain full-page holder: the battle page is a container, which would stretch the plate over the whole screen
	var holder = Control.new()
	holder.name = "RefuseWords"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 60
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(holder)
	var plate = PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0.12, 0.03, 0.04, 0.92)
	box.border_color = RED
	box.set_border_width_all(1)
	box.set_corner_radius_all(5)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	plate.add_theme_stylebox_override("panel", box)
	var label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.84))
	label.add_theme_font_size_override("font_size", UITheme.fs(13))
	var font = UITheme.display(700, 1)
	if font != null:
		label.add_theme_font_override("font", font)
	plate.add_child(label)
	holder.add_child(plate)
	var size = plate.get_combined_minimum_size()
	plate.size = size
	plate.modulate.a = 0.0
	# the plate rides over the card as it rises (the hand may still be settling into place after a redraw)
	var place = func(k: float):
		if not is_instance_valid(card) or not is_instance_valid(plate) or not card.is_inside_tree():
			return
		var r = card.get_global_rect()
		var at = Vector2(r.get_center().x - size.x / 2.0, r.position.y - size.y - 6.0) - layer.get_global_rect().position
		at.x = clamp(at.x, 4.0, max(4.0, layer.size.x - size.x - 4.0))
		at.y = max(4.0 + RISE, at.y) - RISE * k
		plate.position = at
	place.call(0.0)
	var t = plate.create_tween().set_parallel(true)
	t.tween_property(plate, "modulate:a", 1.0, 0.12)
	t.tween_method(place, 0.0, 1.0, SHOW + 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.chain().tween_property(plate, "modulate:a", 0.0, 0.3).set_delay(SHOW - 0.3)
	t.chain().tween_callback(holder.queue_free)
