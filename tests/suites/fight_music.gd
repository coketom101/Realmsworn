extends "res://tests/suite.gd"
# Music that follows the fight (2026-12-25): heat towards a win, peril towards a defeat, and the drums and heartbeat
# that play over the track on its beat (src/ui/drama/battle_music.gd, fight_layers.gd). How it sounds is measured with
# tools/fight_music_demo.gd; these are the rules.
const FightMusic = preload("res://src/ui/drama/battle_music.gd")
const Layers = preload("res://src/ui/drama/fight_layers.gd")
const MusicPlayer = preload("res://src/ui/music_player.gd")
const MusicLibrary = preload("res://src/content/music_library.gd")
const Drama = preload("res://src/ui/drama/drama.gd")
const EVEN = {"nexus": 20, "max": 20, "foe": 40, "foe_max": 40, "might": 3, "chain": 0}

func _with(more: Dictionary) -> Dictionary:
	return EVEN.merged(more, true)

func test_it_builds_as_a_win_comes_near():
	var before = -1.0
	var stages = {}
	for foe in [40, 30, 24, 20, 16, 12, 9]:
		var h = FightMusic.heat(_with({"foe": foe}))
		check(h >= before, "never cooler as the enemy Nexus falls: %d" % foe)
		before = h
		stages[Layers.stage_for(h)] = true
	check(stages.has(0) and stages.has(1) and stages.has(2) and not stages.has(3), "drums join stage by stage, the full kit waits: %s" % [stages.keys()])
	check(Layers.stage_for(FightMusic.heat(_with({"foe": 8}))) == 3, "a fifth left: every drum")
	check(FightMusic.heat(_with({"lethal": true})) == 1.0, "an attack that wins")
	check(FightMusic.heat(_with({"might": 40})) > FightMusic.heat(EVEN), "a table that can reach the Nexus counts")
	check(FightMusic.heat(_with({"foe": 9, "might": 90, "chain": 20})) < FightMusic.WIN, "but only a real chance gets the whole kit")
	check(FightMusic.heat(_with({"goal": 4, "count": 2})) > 0.3 and FightMusic.heat(_with({"goal": 4, "count": 3})) >= FightMusic.WIN, "a mission is a win too")
	check(FightMusic.heat(_with({"goal": 1, "count": 0})) == FightMusic.heat(EVEN), "a mission of one step is not nearly done at the start")
	var gains = [EVEN, _with({"foe": 20}), _with({"lethal": true})].map(func(s): return FightMusic.numbers(FightMusic.mood(s))["gain"])
	check(gains[0] < gains[1] and gains[1] < gains[2], "and the track opens up: %s" % [gains])
	completed = true

func test_nearly_beaten_leaves_a_heartbeat():
	check(FightMusic.peril(EVEN) == 0.0 and FightMusic.peril(_with({"nexus": 6})) == 0.0, "safe")
	var k = [5, 3, 1].map(func(n): return FightMusic.peril(_with({"nexus": n})))
	check(k[0] > 0.0 and k[0] < k[1] and k[1] < k[2] and k[2] == 1.0, "nearer and nearer: %s" % [k])
	for n in range(1, 21):   # the red edges and the heart start together
		check((FightMusic.peril(_with({"nexus": n})) > 0.0) == (main_juice().danger(n, 20) > 0.0), "with the red edges at %d" % n)
	var low = FightMusic.mood(_with({"nexus": 2}))
	var sunk = FightMusic.numbers(low)
	check(low["mood"] == "low" and sunk["gain"] < -8.0 and sunk["dull"] < 2500.0, "the track sinks away: %s" % sunk)
	check(FightMusic.mood(_with({"sure": true}))["mood"] == "low", "an attack you can't stop is heard too, at full health")
	var edge = FightMusic.mood(_with({"nexus": 2, "lethal": true}))
	check(edge["mood"] == "edge" and FightMusic.numbers(edge)["gain"] > sunk["gain"] + 4.0, "with a win in reach as well more of it stays")
	check(FightMusic.mood(_with({"stand": true}))["mood"] == "edge", "a last stand is both")
	completed = true

func main_juice():
	return load("res://src/ui/battle_juice.gd")

func test_every_battle_track_has_its_beat():
	var lib = MusicLibrary.new(db)
	var steady = 0
	for id in db.music:
		var slots = db.music[id].get("slots", [])
		var fights = ["battle", "boss", "final_boss"].any(func(s): return slots.has(s)) or lib.region_uses(id).has("battle") or lib.region_uses(id).has("boss")
		if not fights or not lib.live(id) or not str(id).begins_with("base:") or not lib.loops(id):
			continue
		check(Layers.rows().has(id), "%s: run tools/music/beats.py" % id)
		steady += 0 if Layers.row_of(id).is_empty() else 1
	check(steady >= 75, "nearly all have a steady one: %d" % steady)
	check(Layers.row_of("base:music_menu_main").is_empty() and Layers.row_of("").is_empty(), "other tracks have none")
	for n in Layers.NAMES:
		check(ResourceLoader.exists(Layers.DIR + n + ".wav"), "the sound %s" % n)
	completed = true

func test_bars_are_full_of_blows_inside_the_bar():
	for row in [{"bpm": 120.0, "at": 0.0, "bar": 4, "one": 0, "split": 2}, {"bpm": 150.0, "at": 0.0, "bar": 3, "one": 0, "split": 2}, {"bpm": 112.0, "at": 0.0, "bar": 4, "one": 1, "split": 3}]:
		var counts = [0, 0, 0, 0]
		for level in range(4):
			for n in range(8):
				var hits = Layers.bar_hits(level, row, n)
				counts[level] += hits.size()
				var seen = {}
				for h in hits:
					check(h[0] < row["bar"] and (h[0] >= 0.0 or h[1] == "swell"), "%s in the bar: %s" % [row["bpm"], h])
					check(h[1] in ["low", "mid", "rim", "shake", "swell"], "a known blow: %s" % h[1])
					var key = "%s@%.2f" % [h[1], h[0]]
					check(not seen.has(key), "once each: %s" % key)
					seen[key] = true
				if level > 0:
					check(hits.any(func(h): return h[1] == "low" and h[0] == 0.0), "a deep drum opens the bar")
					check(Layers.bar_hits(level, row, n, true).filter(func(h): return h[1] == "low").size() == 1, "with the heart going it is the only one")
		check(counts[0] == 0 and counts[1] < counts[2] and counts[2] < counts[3], "fuller stage by stage: %s" % [counts])
	completed = true

func test_the_heart_beats_with_the_music_and_quickens():
	for id in Layers.rows():
		var row = Layers.row_of(id)
		if row.is_empty():
			continue
		var before = 0.0
		for k in [0.35, 0.6, 1.0]:
			var pace = float(row["bpm"]) / Layers.heart_step(k, row)
			check(pace >= 36.0 and pace <= Layers.HEART_MAX and pace >= before, "%s at %.2f: %.0f a minute" % [id, k, pace])
			before = pace
	completed = true

func test_a_loop_keeps_the_beat():
	var id = "base:music_ai_iron_dominion_boss"
	var row = Layers.row_of(id)
	var bar = 60.0 / float(row["bpm"]) * int(row["bar"])
	var at = MusicPlayer.on_the_bar(id, 0.4, 88.0)
	var bars = (at - 0.4) / bar
	check(at <= 88.0 and at > 88.0 - bar and absf(bars - roundf(bars)) < 0.001, "it turns round after whole bars: %.2f" % at)
	check(MusicPlayer.on_the_bar("base:music_menu_main", 0.4, 88.0) == 88.0, "a track without a beat where it did")
	completed = true

func test_the_game_asks_for_it():
	var was = Drama.level
	Drama.level = "full"
	var ui = make_ui(9)
	ui.update_music()
	check(ui.fight_music.now["mood"] in ["calm", "build"], "a battle begins evenly: %s" % ui.fight_music.now)
	var me = ui.game.players[ui.ME]
	me["nexus"] = 1
	ui.update_music()
	check(ui.fight_music.now["peril"] == 1.0, "one health left")
	ui.profile["settings"]["fight_music"] = false
	ui.update_music()
	check(ui.fight_music.now["mood"] == "off", "Settings: the track as it is")
	ui.profile["settings"]["fight_music"] = true
	ui.game.players[ui.FOE]["nexus"] = 1
	ui.update_music()
	check(ui.fight_music.now["mood"] == "edge", "both nearly down")
	ui.game.declare_winner(0, "test")
	ui.update_music()
	check(ui.fight_music.now["mood"] == "off", "won: the stinger plays alone")
	ui.show_menu()
	ui.update_music()
	check(ui.fight_music.now["mood"] == "off", "menus too")
	ui.free()
	Drama.level = was
	completed = true
