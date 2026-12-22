extends RefCounted
# Every button answers a press (2026-12-12, game feel: many buttons gave no sound and no motion). It dips a little
# under the pointer or finger and springs back when let go, and a button whose press made no sound of its own clicks.
# main._sound_control hooks every new button here (only in the running game, so tests hear nothing extra). A button
# that something else already scales (a breathing ring, a growing reward) keeps its own size. A button with meta
# "quiet" never clicks.

const UITheme = preload("res://src/ui/ui_theme.gd")
const DIP = 0.95          # the pressed size
const DOWN_TIME = 0.05
const BACK_TIME = 0.18
const LIFT = 1.025        # under the mouse a button comes a little closer (UI overhaul 2026-12-22)
const LIFT_TIME = 0.11
const LIFT_MAX_W = 460.0  # wide rows stay put: growing a whole row would push into its neighbours

static func hook(b: BaseButton, host):
	if b.has_meta("press_feel") or b is CheckBox or b is CheckButton or b is OptionButton:
		return
	b.set_meta("press_feel", true)
	b.button_down.connect(_down.bind(b, host))
	b.button_up.connect(_up.bind(b))
	b.pressed.connect(_pressed.bind(b, host))
	if not UITheme.touch and not b.has_method("hover_scale"):   # (a finger has no hover; a card has its own)
		b.mouse_entered.connect(_near.bind(b, true))
		b.mouse_exited.connect(_near.bind(b, false))

# Under the mouse: a small lift. Only a button nobody else scales (scale 1, or our own lift).
static func _near(b: BaseButton, on: bool):
	if not is_instance_valid(b) or UITheme.reduced_motion or not b.is_inside_tree() or b.disabled or b.has_meta("press_dip"):
		return
	if on and (b.scale != Vector2.ONE or b.size.x > LIFT_MAX_W or b.has_meta("no_lift")):
		return
	if not on and not b.has_meta("press_lift"):
		return
	if on:
		b.set_meta("press_lift", true)
		b.pivot_offset = b.size / 2.0
	else:
		b.remove_meta("press_lift")
	b.create_tween().tween_property(b, "scale", Vector2(LIFT, LIFT) if on else Vector2.ONE, LIFT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func _down(b: BaseButton, host):
	if not is_instance_valid(b):
		return
	b.set_meta("press_mark", _heard(host))
	if UITheme.reduced_motion or not b.is_inside_tree() or (b.scale != Vector2.ONE and not b.has_meta("press_lift")):
		return
	b.set_meta("press_dip", true)
	b.pivot_offset = b.size / 2.0
	var t = b.create_tween()
	t.tween_property(b, "scale", Vector2(DIP, DIP), DOWN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func _up(b: BaseButton):
	if not is_instance_valid(b) or not b.has_meta("press_dip"):
		return
	b.remove_meta("press_dip")
	if not b.is_inside_tree():
		b.scale = Vector2.ONE
		return
	var t = b.create_tween()
	t.tween_property(b, "scale", Vector2(LIFT, LIFT) if b.has_meta("press_lift") else Vector2.ONE, BACK_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Runs after the button's own callbacks (it is connected last): a press that played nothing clicks.
static func _pressed(b: BaseButton, host):
	if not is_instance_valid(b) or not b.has_meta("press_mark") or b.has_meta("quiet"):
		return   # pressed by code or the keyboard without a press: no extra sound
	var mark = int(b.get_meta("press_mark"))
	b.remove_meta("press_mark")
	if host == null or host.sound == null or _heard(host) != mark:
		return
	host.sound.play(host.click_sound(b.text) if host.has_method("click_sound") else "click")

static func _heard(host) -> int:
	return int(host.sound.heard) if host != null and host.sound != null else 0
