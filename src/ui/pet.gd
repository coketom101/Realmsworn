extends Control
# A pet on screen (src/progression/pets.gd): draws itself with src/ui/pet_art.gd and keeps its own clock and mood.
# Tap it to pet it (hearts, a chime, and one towards the "Best Friends" achievement through `on_pat`). Used on the
# Cosmetics screen, beside the champion token on the adventure map and, as BattlePet (src/ui/battle_pet.gd), in battle.
# step(delta) does all the timekeeping, so tests drive a pet without the scene tree.

const PetArt = preload("res://src/ui/pet_art.gd")
const Pets = preload("res://src/progression/pets.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const TRICK_EVERY = 5

var kind = ""
var t = 0.0
var mood = ""
var mood_t = -10.0
var quiet = 0.0          # seconds since anything happened (it dozes off after Pets.SLEEP_AFTER)
var can_sleep = true
var pats = 0             # times petted (tests read it)
var on_pat = Callable()  # called after each pat (main counts it for the achievement)
var on_sound = Callable()  # called with (kind, mood) when its mood changes (main.pet_sound plays it)
var face_left = false    # mirror it (it looks the other way)
var frame_gap = 0.0      # seconds between redraws (0 = every frame; the Pets page's tiles draw at 20 a second)
var _since_draw = 0.0

func _init(pet_kind = "", side = 72.0):
	kind = str(pet_kind)
	name = "Pet"
	custom_minimum_size = Vector2(side, side)
	size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_STOP
	t = float(abs(hash(kind)) % 97) / 10.0   # pets of a kind do not blink in step with each other
	_tip()

func _tip():
	tooltip_text = "" if kind == "" else "Tap to pet"

func set_kind(k):
	if str(k) == kind:
		return
	kind = str(k)
	mood = ""
	quiet = 0.0
	_tip()
	queue_redraw()

func act(m):
	mood = str(m)
	mood_t = t
	quiet = 0.0
	_sound(mood)

func _sound(m):
	if m != "" and kind != "" and on_sound.is_valid():
		on_sound.call(kind, m)

# 1 right after the mood started, easing to 0 (sleep holds at 1 until something happens).
func mood_amount() -> float:
	if mood == "sleep":
		return 1.0
	if mood == "":
		return 0.0
	var k = clamp(1.0 - (t - mood_t) / float(Pets.MOOD_FOR.get(mood, 1.5)), 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)

func pose() -> Dictionary:
	return {"t": t, "mood": mood, "k": mood_amount(), "mt": t - mood_t, "still": UITheme.reduced_motion, "seed": float(abs(hash(kind)) % 7)}

func step(delta):
	t += delta
	quiet += delta
	if mood != "" and mood != "sleep" and t - mood_t > float(Pets.MOOD_FOR.get(mood, 1.5)):
		mood = ""
	if mood == "" and can_sleep and quiet > Pets.SLEEP_AFTER:
		mood = "sleep"
		mood_t = t
		_sound("sleep")

func _process(delta):
	if not is_visible_in_tree() or kind == "":
		return
	step(delta)
	_since_draw += delta
	if _since_draw >= frame_gap:
		_since_draw = 0.0
		queue_redraw()

func _draw():
	if kind == "":
		return
	PetArt.draw(self, kind, Rect2(Vector2.ZERO, size), pose(), face_left)

func pat():
	if kind == "":
		return
	pats += 1
	act("trick" if pats % TRICK_EVERY == 0 else "pet")   # every fifth pat it shows off its own trick
	if on_pat.is_valid():
		on_pat.call()

func _gui_input(event):
	var tap = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if tap or (event is InputEventScreenTouch and event.pressed):
		accept_event()
		pat()
