extends RefCounted
# Battle drama (Thomas, 2026-12-22: eight game feel effects): how much of it is shown. main.apply_settings sets
# `level` from Settings > Display "Battle drama" (auto / full / light / off; auto is light on phones). The effects:
#   unit_reactions.gd  units flinch, brace, cheer and slump        finishers.gd    a champion's own final blow
#   death_looks.gd     deaths by what killed them                  board_scars.gd  cracks and scorches that stay
#   battle_music.gd    the music follows the fight                 reward_chest.gd hold a chest to crack it open
#   gold_pour.gd       coins pour into your purse               fight_layers.gd the drums and the heartbeat over the music
# and the second set (Thomas, the same day: "Is more game feels you can add"):
#   camera.gd          the screen leans in on great moments        living_hand.gd  playable cards rise, partners glow
#   portraits.gd       the heroes wince, gloat and crack           weather.gd      each land's weather, on table and map
#   mood_light.gd      gold when you lead, red when you trail      journey.gd      footsteps along the map's roads
#   ground_sounds.gd   the steps' and menus' sounds, made in code  menu_weight.gd  relics lock in, pages turn, stars ring
#   signature.gd       each legendary card's own way in            instant_replay.gd the best moment again after a win
# and faces.gd (2026-12-25), the champions' painted faces, happy, hurt and worried, which portraits.gd cuts to.
# light: the same moments with fewer pieces and fewer units moving; off: battles and rewards as they were before.
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const BLOW_LANDS = 0.62   # seconds a champion's final blow takes to land (finishers.gd); the sounds and buzzes know it too
static var level = "full"

static func on() -> bool:
	return level != "off"

static func full() -> bool:
	return level == "full"

# `n` pieces at full, about half at light.
static func pieces(n: int) -> int:
	return n if full() else maxi(1, ceili(n / 2.0))

# A tween at the battle's own speed (1x, 2x, 3x and the animation speed setting).
static func tween(node) -> Tween:
	var t = node.create_tween()
	t.set_speed_scale(clamp(Painted.speed, 0.25, 8.0))
	return t

static func tint(c: Color, k := 1.0) -> Array:
	return [lerp(1.0, c.r, k), lerp(1.0, c.g, k), lerp(1.0, c.b, k)]
