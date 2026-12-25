extends SceneTree
# Hear the music follow a fight (src/ui/drama/battle_music.gd, fight_layers.gd) without playing one: the real music
# player goes through an even fight, a fight going your way, a win in reach, an even one again, nearly beaten, and both
# at once, and what comes out is recorded in real time.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/fight_music_demo.gd -- <track id> <out.wav> [parts] [hitch]
# parts: also <out>.track.wav (the track before the mix) and <out>.layers.wav (drums and heart alone), all three started
# on the same slice of sound, to measure whether the blows sit on the beat. hitch: drops frames now and then.
const MusicPlayer = preload("res://src/ui/music_player.gd")
const MusicLibrary = preload("res://src/content/music_library.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const FightMusic = preload("res://src/ui/drama/battle_music.gd")
const EVEN = {"nexus": 20, "max": 20, "foe": 40, "foe_max": 40, "chain": 0, "might": 4}
const SCENES = [["even fight", 6.0, {}], ["going your way", 8.0, {"foe": 24, "might": 12}], ["nearly there", 8.0, {"foe": 14, "might": 14}],
	["you can win", 9.0, {"lethal": true}], ["even fight", 7.0, {}], ["nearly beaten", 9.0, {"nexus": 4}], ["a breath from defeat", 6.0, {"nexus": 1}],
	["both at once", 8.0, {"nexus": 3, "lethal": true}]]

func _initialize():
	_run.call_deferred()

func _record(bus: String, at := -1) -> AudioEffectRecord:
	var r = AudioEffectRecord.new()
	r.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), r, at)
	return r

func _run():
	var args = OS.get_cmdline_user_args()
	var db = CardDB.new()
	db.load_pack("res://content/base")
	var mp = MusicPlayer.new()
	mp.library = MusicLibrary.new(db)
	mp.volume = 100
	root.add_child(mp)
	var desk = FightMusic.new()
	desk.mix(mp, desk.mood(EVEN))   # (its effects first: a new effect on a bus empties the recorders on it)
	var parts = args.has("parts")
	var recs = [[_record("Master"), args[1]]]
	if parts:
		AudioServer.add_bus()
		var solo = AudioServer.bus_count - 1
		AudioServer.set_bus_name(solo, "Layers")
		AudioServer.set_bus_send(solo, mp.DUCK_BUS)
		recs.append([_record("Layers"), args[1] + ".layers.wav"])
		recs.append([_record(mp.TRACK_BUS, 0), args[1] + ".track.wav"])
	mp.request("demo", args[0])
	await create_timer(0.3).timeout
	AudioServer.lock()
	for r in recs:
		r[0].set_recording_active(true)
	AudioServer.unlock()
	var t0 = Time.get_ticks_msec()
	for scene in SCENES:
		var m = desk.mood(EVEN.merged(scene[2], true))
		print("%5.1f s  %-22s %s stage %d" % [(Time.get_ticks_msec() - t0) / 1000.0, scene[0], m, mp.layers.stage_for(m["heat"])])
		desk.mix(mp, m)
		if parts and mp.layers._out != null:
			mp.layers._out.bus = "Layers"
		var until = Time.get_ticks_msec() + int(scene[1] * 1000.0)
		while Time.get_ticks_msec() < until:
			await process_frame
			if args.has("hitch") and randi() % 20 == 0:
				OS.delay_msec(randi() % 120)
	for r in recs:
		r[0].set_recording_active(false)
		r[0].get_recording().save_to_wav(r[1])
	print("struck ", mp.layers.struck, " loops ", mp.loops_made)
	quit()
