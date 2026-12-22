extends "res://tests/suite.gd"
# Card play that feels grand (Thomas, 2026-12-22): src/ui/card_entrance.gd (how a card arrives) and
# src/ui/champion_mark.gd (every champion's own buff effect).
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const Mark = preload("res://src/ui/champion_mark.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Weight = preload("res://src/ui/card_weight.gd")
const Effects = preload("res://src/engine/effects.gd")

func _summon(uid, card, weight, more = {}) -> Dictionary:
	var s = {"anim": "summon", "at": 0.0, "uid": uid, "side": 0, "card": card, "fly": true, "weight": weight, "champ": false}
	s.merge(more, true)
	return s

func _of(steps, anim) -> Array:
	return steps.filter(func(s): return s["anim"] == anim)

func test_what_a_card_does_waits_until_it_has_landed():
	var play = [{"t": "play", "p": 0, "card": "base:brute", "type": "unit"}]
	var steps = Entrance.steps(play, [_summon(5, "base:brute", 1), {"anim": "zap", "at": 0.0, "uid": 9, "src": 5}, {"anim": "mana", "at": 0.0}], true)
	var hit = Weight.impact_time(1)
	check(float(_of(steps, "zap")[0]["at"]) >= hit, "its bolt leaves once it stands on the table")
	check(float(_of(steps, "mana")[0]["at"]) == 0.0, "the mana is paid at once")
	check(_of(steps, "showcase").is_empty(), "a small card needs no showcase")
	var plain = Entrance.steps(play, [_summon(5, "base:brute", 1), {"anim": "zap", "at": 0.0, "uid": 9, "src": 5}], false)
	check(float(_of(plain, "zap")[0]["at"]) == 0.0, "with reduced effects nothing waits")
	completed = true

func test_dear_cards_and_champions_are_shown_first():
	for row in [[3, false], [2, true]]:
		var steps = Entrance.steps([{"t": "play", "p": 0, "card": "base:troll", "type": "unit"}], [_summon(5, "base:troll", row[0], {"champ": row[1]})], true)
		var show = _of(steps, "showcase")
		check(show.size() == 1 and show[0]["uid"] == 5, "weight %d, champion %s: shown big" % row)
		var land = _of(steps, "summon")[0]
		check(land["slam"] and is_equal_approx(float(land["at"]), Entrance.show_time(row[0])), "then it slams down from there")
		check(Entrance.show_time(row[0]) < 0.8, "and it never holds the game up for long")
		check(BattleFx.duration(steps) >= float(land["at"]) + Weight.land_time(row[0], true) - 0.001, "the game waits for the landing")
	var foe = Entrance.steps([{"t": "play", "p": 1, "card": "base:troll", "type": "unit"}], [_summon(5, "base:troll", 3, {"side": 1})], true)
	check(_of(foe, "showcase").is_empty(), "the enemy's cards have their own reveal")
	var changed = Entrance.steps([{"t": "play", "p": 0, "card": "base:veyra", "type": "unit"}], [_summon(5, "base:veyra_2", 2, {"champ": true})], true)
	check(_of(changed, "showcase").size() == 1, "a champion that levels up as it lands is shown too")
	completed = true

func test_every_region_has_an_element_that_is_painted():
	var d = runner.bundled_db()
	var regions = {}
	for id in d.champions:
		regions[str(d.champions[id].get("region", ""))] = true
	for r in regions.keys() + [""]:
		var th = Entrance.theme(r)
		for part in ["ring", "mark", "rise", "shot", "sheet"]:
			check(Painted.painted(th[part]), "%s: its %s (%s) is painted" % [r, part, th[part]])
	completed = true

func test_a_sweep_needs_three_targets():
	var zaps = []
	for i in range(3):
		zaps.append({"anim": "zap", "at": 0.1 * i, "uid": 10 + i, "src": 1, "side": 0, "kind": "hurt", "flight": 0.2})
	check(Entrance.sweeps(zaps.slice(0, 2)).is_empty(), "two bolts are two bolts")
	var sw = Entrance.sweeps(zaps)
	check(sw.size() == 1 and sw[0]["uids"] == [10, 11, 12] and is_equal_approx(sw[0]["at"], 0.2), "three roll over the row as the first one hits")
	completed = true

func test_every_champion_has_its_own_mark():
	var d = runner.bundled_db()
	for id in d.champions:
		var root = d.champion_root(d.champions[id]["card"])
		check(not Mark.look(root).is_empty(), "%s has a look (python tools/champion_fx.py)" % root)
		check(Mark.layers(root, 160.0, 120.0).size() >= 3, "%s's look is drawn in layers" % root)
	check(Mark.layers("custom:nobody", 160.0, 120.0).is_empty(), "a champion without a painting keeps the plain light")
	completed = true

func test_whose_mark_a_buff_wears():
	var more = {"root_of": func(id): return {"base:veyra_2": "base:veyra"}.get(id, id), "leads": ["base:nerra", "base:tamsin"]}
	check(Mark.root_for({"card": "base:veyra_2", "side": 0}, {}, more) == "base:veyra", "the champion that gave it, at any level")
	check(Mark.root_for({"card": "base:recruit", "side": 0}, {}, more) == "base:nerra", "else the champion you play")
	check(Mark.root_for({"side": 1}, {}, more) == "base:tamsin", "the enemy's buffs wear the enemy's champion")
	check(Mark.root_for({"side": 0}, {}, {}) == "", "nobody's without a battle page")
	completed = true

func test_a_buff_for_many_starts_as_one_great_emblem():
	for n in [2, 3]:
		var g = make_game()
		for i in range(n):
			runner.put(g, 0, "base:recruit")
		var before = BattleFx.snapshot(g)
		var start = g.fx.size()
		Effects.run_list(g, [{"op": "buff", "target": "all_allies", "power": 1, "health": 1}], {"player": 0, "source": -1}, 1)
		g._resolve_events()
		var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
		var great = _of(steps, "great_mark")
		var lifts = _of(steps, "lift")
		check(lifts.size() == n, "%d allies light up" % n)
		check(great.size() == (1 if n >= Mark.MANY else 0), "%d allies: %d great emblems" % [n, great.size()])
		for l in lifts:
			check(great.is_empty() or float(l["at"]) >= float(great[0]["at"]) + Mark.GREAT_TIME - 0.001, "its lights leave after it has stood there")
	completed = true

func test_the_speech_bubble_steps_aside():
	var Bubble = load("res://src/ui/speech_bubble.gd")
	var box = Vector2(200, 60)
	check(Bubble.clear_y(100.0, 300.0, box, [], 800.0) == 300.0, "nothing in the way: beside its speaker")
	var unit = Rect2(150, 280, 120, 90)
	var y = Bubble.clear_y(100.0, 300.0, box, [unit], 800.0)
	check(not unit.intersects(Rect2(Vector2(100.0, y), box)) and absf(y - 300.0) <= 90.0, "a unit in the way: just above or below it (%s)" % y)
	check(Bubble.clear_y(100.0, 300.0, box, [Rect2(0, 0, 800, 800)], 800.0) == 300.0, "no room anywhere: it stays")
	completed = true
