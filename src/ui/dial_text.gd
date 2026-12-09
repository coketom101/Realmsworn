extends RefCounted
# Card text with the numbers the power dials give (power dials phase 3, 2026-12-09; plan: "card text and hover
# panels show the numbers you will actually get, with the printed number beside it where they differ").
# Only damage, healing, drain and stat buffs scale (Effects.SCALED_OPS and buffs through Combat.effect_amount), so
# only "Deal N", "Heal N", "Drain N" and "+P|+H" are rewritten: "Deal 2 (3)" when the dials make a printed 3 into 2.
# Used for cards in your hand when your side's card multiplier is below 1 (Balanced and the steps under Power
# Fantasy); Power Fantasy cards read exactly as before.
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")

static var _verb_re: RegEx
static var _buff_re: RegEx

static func _res():
	if _verb_re == null:
		_verb_re = RegEx.new()
		_verb_re.compile("\\b(Deal|deal|Heal|heal|Drain|drain)( an?)? (\\d+)\\b")
		_buff_re = RegEx.new()
		_buff_re.compile("\\+(\\d+)\\|\\+(\\d+)")

# The text with every scaled number shown at `mult` and its printed value beside it.
static func rewrite(text: String, mult: float) -> String:
	if is_equal_approx(mult, 1.0) or text == "":
		return text
	_res()
	var out = text
	# right to left so earlier offsets stay valid
	var hits = _verb_re.search_all(out)
	hits.reverse()
	for m in hits:
		var n = int(m.get_string(3))
		var now = PowerFantasy.scale(n, mult)
		if now != n:
			out = out.substr(0, m.get_start(3)) + "%d (%d)" % [now, n] + out.substr(m.get_end(3))
	hits = _buff_re.search_all(out)
	hits.reverse()
	for m in hits:
		var p = int(m.get_string(1))
		var h = int(m.get_string(2))
		var np = PowerFantasy.scale(p, mult)
		var nh = PowerFantasy.scale(h, mult)
		if np != p or nh != h:
			out = out.substr(0, m.get_start()) + "+%d|+%d (+%d|+%d)" % [np, nh, p, h] + out.substr(m.get_end())
	return out
