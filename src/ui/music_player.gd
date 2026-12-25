extends Node
# Plays the music tracks that main.gd asks for, with a crossfade between them.
# main.update_music() works out what should play (main.music_request) and calls request(key, track).
# A key names a moment ("menu", "map:<adventure>", "battle:<n>", "victory:<n>"): asking again with the same key
# does nothing, so screens can ask on every redraw. When the new track is the one already playing (two menu
# screens) it simply keeps playing.
# Stingers (tracks with "loop": false) play once; a request that may wait (wait = true, the screens after a battle)
# starts when the stinger ends, while a new battle cuts it short.
# Audio only runs in the running game (not headless, inside the scene tree); the state below is kept either way,
# so tests can check what would play.
# Looping (2026-12-06, Thomas heard music "cut off"): the player loops tracks itself. A little before a track's
# loop_end (MusicLibrary.loop_end: where its sound ends, so trailing silence never plays) it crossfades into the same
# track at its loop point (loop_offset, else the end of its leading silence), so ends that do not join up never jump
# or go quiet. Each player keeps its own fade tween, killed before the player is reused: an old fade-out used to
# stop a track that had just started on that player when screens changed quickly.
signal stinger_ended(key)  # a stinger finished and nothing was waiting: main asks again what should play

const FADE = 1.5          # seconds of crossfade between tracks
const LOOP_FADE = 1.2     # seconds of crossfade where a track loops
const BASE_DB = -6.0      # music sits under the sound effects

var library = null        # MusicLibrary
var volume = 40           # 0-100, settings "music_volume" (0 when muted)
var enabled = false
var current_key = ""
var current_track = ""
var one_shot_busy = false # a stinger is playing and waiting requests are held back
var pending = {}          # {key, track}: the request waiting for the stinger to end
var played = []           # track ids started, newest last (tests read it)
var loops_made = 0        # how many times a track looped (tests and tools/music_check.gd read it)
var done_key = ""         # the key of the last stinger that ended with nothing waiting
var _players = []
var _tweens = [null, null]
var _active = 0
var _loop_at = -1.0       # playback position where the active track loops (-1: it does not)
var _loop_to = 0.0        # where the loop starts again
var ducks = 0             # how many times the music ducked under a big moment (tests read it)
var _duck_tween = null

# The music dips under a big battle moment and swells back (game feel round 7: a boss's SECOND PHASE slam sat on
# top of full-volume music). Its own bus, so the crossfade tweens on the players are left alone.
const DUCK_BUS = "MusicDuck"
# The tracks play on a bus of their own in front of it, where the fight mixes them (src/ui/drama/battle_music.gd); its
# drums and heartbeat (fight_layers.gd) go straight to the first one, so they stay clear when the track sinks away.
const TRACK_BUS = "MusicTrack"
const FightLayers = preload("res://src/ui/drama/fight_layers.gd")
var layers = null

func _ready():
	enabled = DisplayServer.get_name() != "headless"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(2):
		var p = AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		p.finished.connect(_on_player_finished.bind(i))
		_players.append(p)
	layers = FightLayers.new()
	add_child(layers)
	layers.setup(self)
	if enabled:
		for b in [[DUCK_BUS, "Master"], [TRACK_BUS, DUCK_BUS]]:   # (a bus can only send to one before it)
			if AudioServer.get_bus_index(b[0]) < 0:
				AudioServer.add_bus()
				AudioServer.set_bus_name(AudioServer.bus_count - 1, b[0])
				AudioServer.set_bus_send(AudioServer.bus_count - 1, b[1])
		for p in _players:
			p.bus = TRACK_BUS

# Dips the music by `depth` dB in `down` seconds, holds it `hold` seconds and brings it back over `up`.
func duck(depth = -14.0, down = 0.08, hold = 0.5, up = 1.6):
	ducks += 1
	var bus = AudioServer.get_bus_index(DUCK_BUS)
	if not _can_play() or bus < 0:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	var set_db = func(v): AudioServer.set_bus_volume_db(bus, v)
	_duck_tween = create_tween().set_ignore_time_scale(true)   # hit-stop and hurry must not stretch it
	_duck_tween.tween_method(set_db, AudioServer.get_bus_volume_db(bus), depth, down)
	_duck_tween.tween_interval(hold)
	_duck_tween.tween_method(set_db, depth, 0.0, up).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

# A road the Dark holds (src/progression/encroaching_dark.gd): the same tune, lower, slower and as if from far away.
# A low-pass filter and a long echo on the music's own bus, so no second set of files.
const SHADE_PITCH = 0.89
const SHADE_CUTOFF = 1500.0
const CLEAR_CUTOFF = 18000.0
var shaded = false
var _shade_tween = null
var _shade_fx = []

func set_shade(on: bool):
	if on == shaded:
		return
	shaded = on
	var bus = AudioServer.get_bus_index(DUCK_BUS)
	if not enabled or bus < 0 or not is_inside_tree():
		return
	if _shade_fx.is_empty():
		var low = AudioEffectLowPassFilter.new()
		low.cutoff_hz = CLEAR_CUTOFF
		var echo = AudioEffectReverb.new()
		echo.room_size = 0.85
		echo.damping = 0.6
		echo.wet = 0.0
		_shade_fx = [low, echo]
		for fx in _shade_fx:
			AudioServer.add_bus_effect(bus, fx)
	_switch_shade(bus, true)
	if _shade_tween != null and _shade_tween.is_valid():
		_shade_tween.kill()
	_shade_tween = create_tween().set_parallel(true)
	_shade_tween.tween_property(_shade_fx[0], "cutoff_hz", SHADE_CUTOFF if on else CLEAR_CUTOFF, 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT if on else Tween.EASE_IN)
	_shade_tween.tween_property(_shade_fx[1], "wet", 0.28 if on else 0.0, 1.4)
	for p in _players:
		_shade_tween.tween_property(p, "pitch_scale", SHADE_PITCH if on else 1.0, 1.4)
	if not on:
		_shade_tween.chain().tween_callback(func(): _switch_shade(bus, false))

func _switch_shade(bus, on: bool):
	for i in range(AudioServer.get_bus_effect_count(bus)):
		if _shade_fx.has(AudioServer.get_bus_effect(bus, i)):
			AudioServer.set_bus_effect_enabled(bus, i, on)

static func _db(v):
	return -80.0 if v <= 0 else linear_to_db(float(v) / 100.0)

func _target_db(track_id):
	var adj = 0.0
	if library != null:
		adj = float(library.track(track_id).get("volume_db", 0.0))
	return _db(volume) + BASE_DB + adj

func set_volume(v):
	var was = volume
	volume = clamp(int(v), 0, 100)
	if not _can_play():
		if was > 0 and volume == 0:
			for p in _players:
				p.stop()
		return
	if was == 0 and current_track != "":
		_play(current_track, 0.5)
	elif current_track != "":
		_players[_active].volume_db = _target_db(current_track)

func _can_play():
	return enabled and volume > 0 and not _players.is_empty() and is_inside_tree()

# Returns true when the request changed what plays (or will play once the stinger ends).
func request(key, track_id, wait = false):
	if key == current_key or (not pending.is_empty() and pending["key"] == key):
		return false
	if one_shot_busy and wait:
		pending = {"key": key, "track": track_id}
		return true
	_start(key, track_id)
	return true

func _start(key, track_id):
	current_key = key
	pending = {}
	done_key = ""
	var one_shot = track_id != "" and library != null and not library.loops(track_id)
	if track_id == current_track and track_id != "" and not one_shot and not one_shot_busy:
		return
	current_track = track_id
	one_shot_busy = one_shot
	if track_id != "":
		played.append(track_id)
		if played.size() > 50:
			played.pop_front()
	if _can_play():
		_play(track_id, FADE if not one_shot else 0.6)

# Crossfade: the old player fades out and stops, the other one fades the new track in (from `from` seconds, else
# from the track's start).
func _play(track_id, fade, from = -1.0):
	var old_i = _active
	var old = _players[old_i]
	_active = 1 - _active
	var p = _players[_active]
	_kill_tween(_active)
	var s = library.stream(track_id) if library != null and track_id != "" else null
	if old.playing:
		_fade(old_i, -80.0, fade, true)
	else:
		_kill_tween(old_i)
	_loop_at = -1.0
	if s == null:
		p.stop()
		return
	var looping = library.loops(track_id)
	if looping and s is AudioStreamOggVorbis:
		s.loop = false   # the player loops it (below), with a crossfade
	p.stop()
	p.stream = s
	p.volume_db = -40.0
	p.play(from if from >= 0.0 else library.start_of(track_id))
	_fade(_active, _target_db(track_id), fade, false)
	if looping:
		_loop_to = library.loop_to(track_id)
		_loop_at = on_the_bar(track_id, _loop_to, max(_loop_to + 2.0, library.loop_end(track_id, s.get_length()) - LOOP_FADE))

# Where a track turns round, moved back to a whole number of bars after its loop point (its beat: fight_layers.gd), so
# the beat runs on through the crossfade.
static func on_the_bar(track_id, to: float, at: float) -> float:
	var row = FightLayers.row_of(str(track_id))
	if row.is_empty():
		return at
	var bar = 60.0 / float(row["bpm"]) * int(row["bar"])
	return to + floorf((at - to) / bar) * bar if at - to > bar * 4.0 else at

func _kill_tween(i):
	if _tweens[i] != null and _tweens[i].is_valid():
		_tweens[i].kill()
	_tweens[i] = null

func _fade(i, to_db, time, stop_after):
	_kill_tween(i)
	var p = _players[i]
	var t = create_tween()
	_tweens[i] = t
	if stop_after:
		t.tween_property(p, "volume_db", to_db, time)
		t.tween_callback(p.stop)
	else:
		t.tween_property(p, "volume_db", to_db, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _process(_delta):
	if _loop_at < 0.0 or one_shot_busy or current_track == "" or not _can_play():
		return
	var p = _players[_active]
	if p.playing and p.get_playback_position() >= _loop_at:
		loop_now()

# The active track turns round: crossfade into its loop point.
func loop_now():
	loops_made += 1
	if _can_play():
		var over = clampf(_players[_active].get_playback_position() - _loop_at, 0.0, 0.5) if _loop_at >= 0.0 else 0.0
		_play(current_track, LOOP_FADE, _loop_to + over)   # (what this frame came late by, or the beat would slip)

func _on_player_finished(i):
	if i != _active:
		return
	if one_shot_busy:
		stinger_done()
	elif current_track != "" and library != null and library.loops(current_track):
		loops_made += 1   # the end came before the crossfade (a frame hitch): start again at once
		_play(current_track, 0.3, _loop_to)

# The stinger has ended: start whatever was waiting for it (tests call this directly). With nothing waiting, tell
# main, which picks what plays next (the map or menu music) instead of leaving the screen silent.
func stinger_done():
	if not one_shot_busy:
		return
	one_shot_busy = false
	if not pending.is_empty():
		var next = pending
		_start(next["key"], next["track"])
	else:
		done_key = current_key
		stinger_ended.emit(current_key)
