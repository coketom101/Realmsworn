extends "res://tests/suite.gd"
# Volley and ability animations on the PoC board (2026-12-10): a Volley's blades wait until its spell card has been
# read, a Nexus being hit is lifted over the painted bursts so its count and "-3" tag stay readable, its "-3" rises on
# the effects layer above them (inside the screen), the bursts sit on the planet and later blows are smaller, and
# a cast spell card is held over its own painted light.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const HudWidgets = preload("res://src/ui/hud_widgets.gd")
const Moments = preload("res://src/ui/keyword_moments.gd")

func _find_all(steps, anim) -> Array:
	return steps.filter(func(s): return s["anim"] == anim)

func _volley(g, blades):
	g.volley(0, "", blades)
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	check(g.apply({"type": "block", "player": 1, "blocks": {}}), "no blocks")
	check(g.apply({"type": "pass", "player": 0}), "the blades strike")
	return [before, g.fx.slice(start)]

func test_blades_wait_for_the_spell_card():
	var g = make_game()
	var got = _volley(g, 3)
	var after = BattleFx.snapshot(g)
	# without a spell card shown, the blades leave at once (as before)
	var plain = BattleFx.plan(got[0], after, got[1], "full")
	var plain_lunges = _find_all(plain, "lunge")
	check(plain_lunges.size() == 3 and is_equal_approx(plain_lunges[0]["at"], 0.0), "no card: the first blade leaves at once")
	# with the Volley's card shown first, every blade leaves once it has been read
	var events = [{"t": "cast", "card": "base:storm_of_edges", "p": 0, "target": -1}] + got[1]
	var steps = BattleFx.plan(got[0], after, events, "full")
	var after_cast = BattleFx.READ_AFTER_CAST if BattleFx.readable else 0.3
	var lunges = _find_all(steps, "lunge")
	check(lunges.size() == 3 and lunges.all(func(s): return s["at"] >= after_cast - 0.001), "every blade waits for the card: " + str(lunges.map(func(s): return s["at"])))
	for i in range(lunges.size()):
		check(is_equal_approx(lunges[i]["at"] - plain_lunges[i]["at"], after_cast), "blade %d keeps its spacing" % i)
	var hits = _find_all(steps, "nexus_hit")
	check(hits.size() == 3, "three Nexus hits")
	for i in range(min(hits.size(), lunges.size())):
		check(is_equal_approx(hits[i]["at"], lunges[i]["at"] + BattleFx.LUNGE_IN), "hit %d lands as its blade arrives" % i)
	var deaths = _find_all(steps, "death")
	check(deaths.all(func(d): return d["at"] > lunges[-1]["at"]), "the blades fade after they have struck")
	completed = true

func test_keyword_moments_follow_the_blades():
	# a blade with Quick Attack: its moment starts with its strike, after the card (keyword_moments.gd "start")
	var g = make_game()
	g.volley(0, "", 1)
	var blade = g.players[0]["board"][0]
	blade["keywords"] = blade.get("keywords", []) + ["quick_attack"]
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	check(g.apply({"type": "block", "player": 1, "blocks": {}}), "no blocks")
	check(g.apply({"type": "pass", "player": 0}), "it strikes")
	var out = []
	Moments.extra(before, BattleFx.snapshot(g), g.fx.slice(start), true, out, {"gap": 0.3, "lunge": BattleFx.LUNGE_IN, "start": 0.6})
	var quick = out.filter(func(s): return s.get("what", "") == "quick")
	check(quick.size() == 1 and is_equal_approx(quick[0]["at"], 0.6), "Quick Attack shows as the blade leaves: " + str(quick))
	completed = true

func test_nexus_number_stays_on_the_screen():
	var room = Vector2(1280, 720)
	var f = Vector2(86, 43)
	# the enemy Nexus sits at the left edge of the PoC board: its number is pulled inside the screen
	var p = BattleFx.nexus_number_spot(Vector2(20, 300), f, 0, room)
	check(p.x >= 6.0 and p.x + f.x <= room.x - 6.0, "inside the left edge: " + str(p))
	var top = BattleFx.nexus_number_spot(Vector2(600, 10), f, 0, room)
	check(top.y - f.y * 1.3 >= 0.0, "room to rise at the top: " + str(top))
	var mid = BattleFx.nexus_number_spot(Vector2(600, 300), f, 0, room)
	check(is_equal_approx(mid.x, 600 - f.x / 2) and is_equal_approx(mid.y, 300 - f.y / 2), "centred on the planet")
	var second = BattleFx.nexus_number_spot(Vector2(600, 300), f, 1, room)
	check(second != mid, "blow after blow, the next number steps aside")
	completed = true

func test_nexus_lifted_over_the_bursts():
	var page = Control.new()
	var holder = Control.new()
	holder.z_index = 2
	page.add_child(holder)
	var orb = HudWidgets.nexus(12, 20, true)
	holder.add_child(orb)
	var layer = Control.new()
	layer.z_index = 15
	page.add_child(layer)
	var lift = BattleFx.nexus_lift_z(layer, orb)
	# painted pieces sit at z 5-6 on the layer, the stat plates at STAT_Z: the Nexus goes with the stat plates
	check(2 + lift == 15 + Juice.STAT_Z, "the Nexus is drawn with the stat plates: %d" % lift)
	check(2 + lift > 15 + 6, "over every painted burst")
	check(BattleFx._abs_z(orb) == 2, "it is not lifted until a hit lands")
	# the bursts and the number aim at the planet, not the middle of the widget (over the count)
	orb.size = Vector2(150, 92)
	orb.position = Vector2(40, 100)
	check(BattleFx._planet_of(orb).is_equal_approx(Vector2(84, 146)), "the planet's middle: " + str(BattleFx._planet_of(orb)))
	check(is_equal_approx(BattleFx.nexus_scale(orb), 1.0), "drawn at its own size")
	check(BattleFx.NEXUS_FOLLOW_UP < 1.0 and BattleFx.NEXUS_PAINT["huge"] > BattleFx.NEXUS_PAINT["normal"], "later blows smaller, bigger blows bigger")
	page.free()
	completed = true

func test_cast_card_over_its_light():
	# region signatures, region spells and big-spell paintings are sprites at z 5-6 on the layer; the card is above
	check(BattleFx.CAST_Z > 6 and BattleFx.CAST_Z < Juice.STAT_Z, "the spell card reads over its own light, under stat plates")
	completed = true
