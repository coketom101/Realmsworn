extends RefCounted
# Phone buzzes on the battle's impacts (game feel round 18, 2026-12-12): every screen shake in a battle (a heavy card
# landing, a big blow, a Nexus hit, a level-up, the finishing blow) also gives a short buzz, longer and stronger for a
# bigger shake. Before, the phone only buzzed when a long-press opened card details. Settings > Controls "Vibrate"
# turns both off; never on PC. Buzzes closer together than GAP_MS are one buzz, and none play while the board
# fast-forwards (a held move or the enemy hurrying the last move's after-touches).

static var on = false   # main.apply_settings: the vibrate setting on a phone
static var _last_ms = -100000
const GAP_MS = 90
const MIN_STRENGTH = 1.5   # the gentlest shakes (a small card settling) stay silent

# Milliseconds of buzz for a shake of `strength` pixels (2 = a light card, 11 = the heaviest landing, 18 = the
# finishing blow).
static func length_ms(strength: float) -> int:
	return clampi(int(round(8.0 + strength * 2.5)), 10, 55)

# How hard the motor runs (0-1; phones that can't set it ignore it).
static func amplitude(strength: float) -> float:
	return clampf(0.25 + strength / 20.0, 0.25, 1.0)

# Whether a shake at `now_ms` buzzes (pure: tests call it with their own clock).
static func due(strength: float, now_ms: int, last_ms: int, hurry: float) -> bool:
	return strength >= MIN_STRENGTH and hurry <= 1.0 and now_ms - last_ms >= GAP_MS

static func thump(strength: float, hurry := 1.0):
	if not on:
		return
	var now = Time.get_ticks_msec()
	if not due(strength, now, _last_ms, hurry):
		return
	_last_ms = now
	Input.vibrate_handheld(length_ms(strength), amplitude(strength))
