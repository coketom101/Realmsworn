extends RefCounted
# How a phone battle shares out its height (2026-12-25, Thomas: "bigger cards on phones, less around the edges"). Pure
# sums (tests/suites/phone_table.gd); battle_screen._table_dims applies them on every redraw.
# The table's bands from the top: the enemy's hand, its back row and lane, the centre line, your lane, your back row,
# and under it your hand. All of them together always keep the height the plain table (main.PHONE_TABLE,
# main.UPRIGHT_TABLE) has, so the columns beside the table never notice. What moves is who gets it:
#   no fight on: the two lanes stand empty, so they fold to thin strips and your hand and both back rows grow.
#     Yours stays the wider one: you drop attackers there.
#   a fight:     the lanes open. A back row whose units are all in the fight stands empty, so it folds and the lanes
#     get its height (sideways, and on short upright screens; a tall upright one has big lanes anyway).
const HAND = Vector2(120, 168)        # main.PHONE_HAND_CARD
const FOE_LANE = 24                   # the folded lanes...
const MY_LANE = 48
const SHARED_LANE = 52                # ...and what each keeps when something stands in them (a wild monster, living ground)
const EMPTY_BACK = 40                 # a back row whose units all fight: still a place to drag one home to
const SMALL_ENEMY_HAND = 8            # the enemy's cards only peek out (18 on the plain table, which a giant's plates need)
const STRIP = 62                      # the hand strip in a fight: the names of your cards (main.PHONE_HAND_STRIP)
const HAND_FOOT = 2                   # a whole resting hand card ends this far under its strip
const PAD = 10                        # a band's height over its cards
const BACK_SHAPE = 126.0 / 92.0       # width over height of a back-row card with room to spare
const LANE_SHAPE = 156.0 / 96.0
const TALLEST = 1.25                  # a card in a crowded row gets narrower, down to this height over width
const HAND_SHARE = {"side": 0.42, "tall": 0.5}   # what the hand gets of the folded lanes' height
const HAND_MOST = {"side": 1.35, "tall": 1.4}    # and how much its cards grow at most
const BACK_MOST = {"side": 160, "tall": 200}
const LANE_MOST = 150

# base: {enemy_hand, back, lane} of the plain table (upright: already grown to the screen); spare: height the screen has
# beyond the 600 the sideways table is made for (short, wide phones and tablets).
# state: {fight, foe_empty, my_empty, shared, giant, cards (in the fuller back row), room (the table's width),
#   hand_widest (the widest hand card that lies side by side with the others)}
# -> {enemy_hand, foe_back, foe_lane, my_lane, my_back, strip (sideways), hand (scale of the hand cards), folded}
static func plan(base: Dictionary, upright: bool, state: Dictionary, spare: float = 0.0) -> Dictionary:
	var kind = "tall" if upright else "side"
	var row = int(base["enemy_hand"]) if state.get("giant", false) else SMALL_ENEMY_HAND
	# everything the bands and the hand share (upright the hand strip follows its cards, so only their growth counts)
	var total = float(base["enemy_hand"] + 2 * (base["back"] + base["lane"]) + (0 if upright else STRIP)) + maxf(0.0, spare)
	if state.get("fight", false):
		return _fight(base, upright, state, total, row)
	var foe = SHARED_LANE if state.get("shared", false) else FOE_LANE
	var mine = SHARED_LANE if state.get("shared", false) else MY_LANE
	var rest = total - row - foe - mine
	var whole = 0.0 if upright else HAND.y - HAND_FOOT   # the strip that shows a plain hand card whole
	var over = maxf(0.0, rest - 2.0 * base["back"] - whole)
	# a crowded row's cards are only as tall as their width allows, a crowded hand's only as wide as leaves its names in
	# view: what one can't use goes to the other
	var tall = maxi(int(base["back"]), mini(BACK_MOST[kind], back_need(int(state.get("cards", 0)), float(state.get("room", 0.0)), upright)))
	var most = minf(HAND_MOST[kind], maxf(1.0, float(state.get("hand_widest", INF)) / HAND.x))
	var wish = maxf(over * HAND_SHARE[kind], over - 2.0 * (tall - base["back"]))
	var k = floorf((1.0 + minf(most - 1.0, wish / HAND.y)) * 100.0) / 100.0
	var hand = whole + roundf(HAND.y * (k - 1.0))
	var back = mini(tall, int(floorf((rest - hand) / 2.0)))
	var left = int(rest - hand) - 2 * back   # what the caps leave goes back to the lanes
	return {"enemy_hand": row, "foe_back": back, "my_back": back, "foe_lane": foe + left / 2, "my_lane": mine + left - left / 2,
		"strip": hand, "hand": k, "folded": true}

# How tall a back row with n cards can use, `room` wide (0 = any): its cards at their tallest shape.
static func back_need(n: int, room: float, upright: bool) -> int:
	if room <= 0.0:
		return 9999
	var c = maxi(n, 3 if upright else 1)
	return int(floorf((room - 4.0 * (c - 1)) / c * TALLEST)) + PAD

static func _fight(base, upright, state, total, row) -> Dictionary:
	# a screen with height to spare shows the hand whole in a fight too, before the lanes grow
	var strip = 0 if upright else int(clampf(total - row - 2 * (base["back"] + base["lane"]), STRIP, HAND.y - HAND_FOOT))
	var foe_back = int(base["back"])
	var my_back = int(base["back"])
	var most = maxi(LANE_MOST, int(base["lane"]))
	var lane = 0
	for fold in [false, true]:
		if fold and lane < most:
			foe_back = EMPTY_BACK if state.get("foe_empty", false) else foe_back
			my_back = EMPTY_BACK if state.get("my_empty", false) else my_back
		lane = mini(most, int(floorf((total - row - strip - foe_back - my_back) / 2.0)))
	var left = int(total - row - strip - foe_back - my_back) - 2 * lane
	if upright:   # nothing under the table takes it: the rows keep it, the enemy's first
		foe_back += left / 2
		my_back += left - left / 2
	else:
		strip += left
	return {"enemy_hand": row, "foe_back": foe_back, "my_back": my_back, "foe_lane": lane, "my_lane": lane, "strip": strip, "hand": 1.0, "folded": false}

# The card of a back row or a lane that is `height` tall, at most `widest` wide.
static func card(height: float, shape: float, widest: float = INF) -> Vector2:
	var h = maxf(24.0, height - PAD)
	var w = minf(widest, floorf(h * shape))
	return Vector2(w, minf(h, floorf(w * TALLEST)))

# n cards in a back row `room` wide: at their own size while they fit, then narrower but still as tall as the row allows.
static func row_card(size: Vector2, n: int, room: float) -> Vector2:
	if n * (size.x + 10.0) - 10.0 <= room:
		return size
	var w = floorf((room - 4.0 * (n - 1)) / maxf(1.0, n))
	return Vector2(w, minf(size.y, floorf(w * TALLEST)))
