extends "res://tests/suite.gd"
# Every region lands with a sound of its own (src/ui/land_sounds.gd), as the card hits the table.
const Land = preload("res://src/ui/land_sounds.gd")
const Weight = preload("res://src/ui/card_weight.gd")
const Sound = preload("res://src/ui/sound.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")

func _loud(data) -> float:   # the loudest 50 ms
	var span = int(0.05 * Land.RATE)
	var best = 0.0
	for i in range(0, data.size() - span, span / 2):
		var sum = 0.0
		for k in range(i, i + span):
			sum += data[k] * data[k]
		best = maxf(best, sum / span)
	return sqrt(best)

func test_every_region_has_its_own():
	var regions = {}
	for id in db.cards:
		var r = str(db.cards[id].get("region", ""))
		if r != "":
			regions[r] = true
	for name in Land.Painted.library().get("regions", {}):
		regions[name] = true
	check(regions.size() >= 30, "%d regions" % regions.size())
	var seen = {}
	for r in regions:
		check(Land.REGIONS.has(r.to_lower()), "%s has a row in land_sounds.gd REGIONS" % r)
		var made = str(Land.make_of(r))
		check(not seen.has(made), "%s does not land like %s" % [r, seen.get(made, "")])
		seen[made] = r
	check(Land.make_of("") == Land.PLAIN, "a card of no region lands plainly")
	check(Land.make_of("A Land Nobody Knows").size() == 3, "an unknown one still gets a sound")
	completed = true

func test_the_sounds_are_clean():
	for r in ["Frostmere", "Cinderholt", "Gearhaven", "Saltspire", "The Worldspine", "The Hollow Carnival", ""]:
		var before = 0.0
		var long = 0
		for w in range(4):
			var data = Land.samples(Land.name_of(r, w))
			var peak = 0.0
			for v in data:
				peak = maxf(peak, absf(v))
			var loud = _loud(data)
			check(peak > 0.05 and peak < 0.7, "%s %d: heard, never clipped (%.2f)" % [r, w, peak])
			check(absf(data[-1]) < 0.01, "%s %d: ends without a click" % [r, w])
			check(loud > before and data.size() > long, "%s %d: a dearer card lands louder and longer (%.3f after %.3f)" % [r, w, loud, before])
			before = loud
			long = data.size()
	completed = true

func test_every_material_is_drawn():
	var plain = Land.render("cloth", 1.0, 1, "x")
	for r in Land.REGIONS:
		for part in [Land.REGIONS[r][0], Land.REGIONS[r][2]]:
			if part != "":
				check(Land.render(part, 1.0, 1, "x") != plain, "%s is a sound of its own" % part)
	for sheet in BattleFx.Entrance.FAMILY:
		check(Land.BY_SHEET.has(sheet), "%s has a material" % sheet)
	completed = true

func test_the_game_plays_them():
	var s = Sound.new()
	check(s.stream_for(Land.name_of("Frostmere", 2)) is AudioStreamWAV, "Sound makes one from its name")
	check(s.stream_for(Land.name_of("Frostmere", 2)) == s.stream_for("land:frostmere:2"), "and keeps it")
	s.warm([Land.name_of("Cinderholt", 1)])
	check(s._warm.has("land:cinderholt:1"), "they can be made ahead")
	s.free()
	completed = true

func _steps(extra := []):
	return [{"anim": "summon", "at": 0.5, "fly": true, "card": "a", "side": 0, "weight": 2, "uid": 1, "slam": false}] + extra

func _region(_id):
	return "Frostmere"

func _weight(_id):
	return 1

func test_they_play_as_the_card_lands():
	var steps = _steps()
	check(Land.mark(steps, _region, _weight, {"card": "a", "side": 0, "name": "theme:Frostmere"}), "the accent finds its landing")
	var hit = 0.5 + Weight.impact_time(2)
	var out = Land.times(steps, func(_n): return 0.2)
	check(out.size() == 2 and out[0][1] == "theme:Frostmere" and is_equal_approx(out[0][0], hit - 0.2), "the accent is loudest on the landing (%s)" % [out])
	check(out[1][1] == "land:frostmere:2" and is_equal_approx(out[1][0], hit), "and the region's landing is heard right then")
	check(Land.times(steps, func(_n): return 9.0)[0][0] == 0.0, "an accent slower than the fall starts at once")
	check(not Land.mark(_steps(), _region, _weight, {"card": "a", "side": 1, "name": "theme:Frostmere"}), "never on the other side's card")
	check(not Land.mark([{"anim": "hit", "at": 0.0}], _region, _weight, {"card": "a", "side": 0, "name": "x"}), "no landing: main plays it at once")
	completed = true

func test_a_landmark_lands_with_a_thud_too():
	var steps = BattleFx.landings([], {4: {"card": "l", "side": 0, "weight": 1}})
	Land.mark(steps, _region, _weight)
	var names = Land.times(steps).map(func(e): return e[1])
	check(names.has("land_1") and names.has("land:frostmere:1"), "thud and region (%s)" % [names])
	completed = true

func test_a_spell_lands_where_it_hits():
	var cast = {"anim": "cast", "at": 0.0, "card": "s", "side": 0, "full": true}
	var bolt = {"anim": "bolt", "at": 0.4, "uid": 3, "side": 0, "kind": "hurt"}
	var steps = [cast, bolt, {"anim": "zap", "at": 0.1, "src": 8, "side": 0, "uid": 2}, {"anim": "bolt", "at": 0.2, "uid": 3, "side": 1}]
	Land.mark(steps, _region, _weight)
	check(Land.first_shot(steps, cast) == bolt, "its own bolt, not a unit's nor the other side's")
	check(Land.times(steps) == [[0.4 + 0.2, "land:frostmere:1"]], "heard as the bolt arrives (%s)" % [Land.times(steps)])
	var alone = [{"anim": "cast", "at": 0.0, "card": "s", "side": 0}]
	Land.mark(alone, _region, _weight)
	check(Land.times(alone).is_empty(), "a spell that throws nothing keeps only its own sound")
	var two = [cast.duplicate(), {"anim": "cast", "at": 1.0, "card": "t", "side": 0}, {"anim": "bolt", "at": 1.4, "uid": 3, "side": 0}]
	check(Land.first_shot(two, two[0]).is_empty() and not Land.first_shot(two, two[1]).is_empty(), "each spell its own bolt")
	completed = true

func test_never_a_wall_of_sound():
	var many = []
	for i in range(6):
		many.append({"anim": "summon", "at": 0.0 if i < 3 else 0.3 * i, "fly": true, "card": "a", "side": 0, "weight": 1, "uid": i})
	Land.mark(many, _region, _weight)
	var out = Land.times(many)
	check(out.size() == Land.MOST, "at most %d landings a move (%d)" % [Land.MOST, out.size()])
	check(out[0][0] < out[1][0] - Land.SAME, "the same one at the same moment is heard once")
	completed = true

# The layer that plays them hands over a pitch and a loudness too: the game's own sfx must take all three.
func test_the_game_takes_a_quieter_accent():
	var ui = make_ui(5)
	ui.sound.played.clear()
	ui.sfx.callv(["land:frostmere:1", 1.0, Land.UNDER])
	check(ui.sound.played.count("land:frostmere:1") == 1, "played with a loudness of its own")
	check(Land.UNDER > -10.0 and Land.UNDER < 0.0, "the accent is under the thud, but heard")
	completed = true
