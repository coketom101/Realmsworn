extends Node
# The drums and the heartbeat over the battle music (2026-12-25). battle_music.gd says how the fight stands (follow);
# this plays short blows made in code (assets/sfx/fight, tools/sfx/fight_layers.py) exactly on the beat of the track.
#   stage 1  a deep drum opens every bar            stage 3  a win in reach: the whole kit, rolls and a crash on the way in
#   stage 2  a steady march with off beats          peril    a heartbeat, quicker the nearer the end
# A new stage waits for the bar to turn, with a short roll to announce it; a stage lost, and the heart, act at once.
# Where the beats are: assets/music/beats.json (tools/music/beats.py). A track without a steady beat, or one from a pack,
# gets no drums, and its heart keeps its own time.
# On the beat to the sample: every file starts with LEAD seconds of silence. A blow is started LOOK early, with just so
# much of that silence skipped that it lands on its beat; the track's position and the start are read under one lock,
# so both belong to the same slice of sound. A slow frame moves nothing as long as it is shorter than LOOK.
signal heart_beats(wait)   # a heartbeat sounds `wait` seconds from now (the red screen edges beat with it)

const DIR = "res://assets/sfx/fight/"
const BEATS = "res://assets/music/beats.json"
const NAMES = ["low_a", "low_b", "mid_a", "mid_b", "rim", "shake", "swell", "crash", "heart"]
const LEAD = 0.25        # silence at the start of each file (tools/sfx/fight_layers.py)
const LOOK = 0.2
const LATE = 0.06        # a blow later than this is left out
const SWELL = 2.0        # seconds the swell grows before it stops
const FAST = 138.0       # beats a minute from which the fullest pattern leaves some blows out
const STAGES = [0.2, 0.5, 0.85]        # heat from which each stage plays
const LEVEL = [0.0, -9.0, -8.0, -6.0]  # dB of each stage, against the music's own volume
const HEART_DB = -4.0
const HEART_SLOW = 58.0  # heartbeats a minute when the danger starts, and at the very end
const HEART_FAST = 112.0
const HEART_MAX = 126.0

static var _rows = null

var stage = 0            # what plays
var next_stage = 0       # what plays from the next bar on
var peril = 0.0
var struck = {}          # name -> how many blows were played (tests and tools read it)
var _player = null       # MusicPlayer
var _out = null
var _streams = {}
var _later = []          # [track seconds, name, dB]: blows of this bar still to come
var _bar = 0
var _on = null           # the player the bar count belongs to, its track and where it was
var _track = ""
var _pos = 0.0
var _heart_k = 0         # the last heartbeat's place in its grid
var _heart_step = 0.0
var _heart_at = -1.0     # without a beat to follow: its next moment (seconds, the game's clock)
var _side = 0            # the drums take turns: left hand, right hand
var _tail = 0.0

func setup(player):
	_player = player
	set_process(false)

# {track: row}
static func rows() -> Dictionary:
	if _rows == null:
		var d = JSON.parse_string(FileAccess.get_file_as_string(BEATS)) if FileAccess.file_exists(BEATS) else {}
		_rows = d if typeof(d) == TYPE_DICTIONARY else {}
	return _rows

# A track's beat, or {} when it has none to follow.
static func row_of(track: String) -> Dictionary:
	var r = rows().get(track, {})
	return r if r.has("bpm") else {}

static func stage_for(heat: float) -> int:
	return STAGES.filter(func(from): return heat >= from).size()

# ---------- what is played (pure) ----------

# The blows of one bar: [[beat (0 = the bar's first), name, dB], ...]. n counts bars: every fourth one leads on.
static func bar_hits(level: int, row: Dictionary, n: int, with_heart := false) -> Array:
	var out = []
	var bar = int(row["bar"])
	var off = 0.5 if int(row["split"]) == 2 else 2.0 / 3.0
	var fast = float(row["bpm"]) >= FAST
	var turn = posmod(n, 4) == 3
	var half = 2 if bar == 4 else bar   # the bar's second strong beat; a bar of three has none
	match level:
		1:
			out.append([0.0, "low", 0.0])
			if half < bar:
				out.append([float(half), "mid", -8.0])
			if turn:
				out.append_array([[bar - 1.0, "mid", -8.0], [bar - 1.0 + off, "mid", -6.0]])
		2:
			for b in range(bar):
				if b == 0 or b == half:
					out.append([float(b), "low", 0.0 if b == 0 else -3.0])
				else:
					out.append([float(b), "mid", -5.0])
				if not fast or b % 2 == 1:
					out.append([b + off, "mid", -9.0])
				out.append([b + off, "shake", -9.0])
		3:
			for b in range(bar):
				if b == 0 or b == half or not fast:
					out.append([float(b), "low", 0.0 if b == 0 else (-2.0 if b == half else -5.0)])
				if not (turn and b == bar - 1):
					out.append([b + off, "mid", -3.0])
					if not fast:
						out.append([b + off / 2.0, "rim", -10.0 if off == 0.5 else -8.0])
						if off == 0.5:
							out.append([b + 0.75, "rim", -8.0])
				out.append([float(b), "shake", -7.0])
			if turn:
				out.append_array(roll(bar - 1.0, row))
	if turn and level >= 2:
		out.append([bar - SWELL * float(row["bpm"]) / 60.0, "swell", -9.0 if level == 2 else -5.0])
	if with_heart:   # the heart has the depths to itself: only the bar's first deep drum stays, softer
		out = out.filter(func(h): return h[1] != "low" or h[0] == 0.0)
		for h in out:
			if h[1] == "low":
				h[2] -= 4.0
	return out

# A short roll over one beat, louder and louder.
static func roll(from: float, row: Dictionary) -> Array:
	var parts = int(row["split"]) * (1 if float(row["bpm"]) >= FAST or int(row["split"]) == 3 else 2)
	return range(parts).map(func(i): return [from + float(i) / parts, "mid", -7.0 + 6.0 * i / max(1, parts - 1)])

# Beats of the track between two heartbeats: the count that comes nearest to the pace the danger asks for.
static func heart_step(k: float, row: Dictionary) -> float:
	var want = lerpf(HEART_SLOW, HEART_FAST, k)
	var best = 1.0
	for step in [0.5, 1.0, 2.0, 3.0, 4.0]:
		var pace = float(row["bpm"]) / step
		if (step == 0.5 and int(row["split"]) == 3) or (step == 3.0) != (int(row["bar"]) == 3 and step > 1.0) or pace > HEART_MAX:
			continue
		if float(row["bpm"]) / best > HEART_MAX or absf(log(pace / want)) < absf(log(float(row["bpm"]) / best / want)):
			best = step
	return best

# ---------- playing it ----------

func follow(m: Dictionary):
	var to = stage_for(float(m["heat"]))
	var had = peril
	peril = float(m["peril"])
	var row = row_of(_player.current_track) if _player != null else {}
	if m["mood"] == "off":
		stage = 0
		_later = []
	elif to < stage:
		stage = to
		_later = _later.filter(func(h): return h[1] in (["low"] if to > 0 else []))
	elif to > next_stage and to > stage and is_processing() and not row.is_empty():   # the roll that announces it
		var beat = 60.0 / float(row["bpm"])
		var last = _start_of(row, _bar + 1) - beat
		if last > _pos + LOOK * 0.5:
			for h in roll(0.0, row):
				_later.append([last + h[0] * beat, h[1], h[2]])
	next_stage = to
	if peril > 0.0 and had <= 0.0:
		_heart_at = -1.0
		_heart_step = 0.0
	if can_play() and (to > 0 or peril > 0.0 or m["mood"] == "off" and is_processing()):
		_tail = 0.0
		_open()
		set_process(true)

func can_play() -> bool:
	return _player != null and _player.enabled and _player.volume > 0 and is_inside_tree()

func _open():
	if _streams.is_empty():
		for n in NAMES:
			if ResourceLoader.exists(DIR + n + ".wav"):
				_streams[n] = load(DIR + n + ".wav")
	if _out == null:
		_out = AudioStreamPlayer.new()
		_out.stream = AudioStreamPolyphonic.new()
		_out.stream.polyphony = 24
		_out.bus = _player.DUCK_BUS
		add_child(_out)
	if not _out.playing:
		_out.play()

static func _start_of(row: Dictionary, n: int) -> float:
	return float(row["at"]) + (float(row["one"]) + n * int(row["bar"])) * 60.0 / float(row["bpm"])

func _process(delta):
	if stage == 0 and next_stage == 0 and peril <= 0.0:   # nothing to play: let the last blow ring out, then rest
		_tail += delta
		if _tail > 2.5 or not can_play():
			if _out != null:
				_out.stop()
			_on = null
			set_process(false)
		return
	if not can_play():
		return
	_out.volume_db = _player._target_db("")
	var p = _player._players[_player._active]
	var row = row_of(_player.current_track) if p.playing else {}
	if row.is_empty():
		_on = null
		_later = []
		_free_heart()
		return
	var pos = p.get_playback_position()
	var beat = 60.0 / float(row["bpm"])
	var bar = beat * int(row["bar"])
	if _on != p or _track != _player.current_track or pos < _pos - 0.3 or pos > _pos + 1.0:   # another track, or it turned round
		_on = p
		_track = _player.current_track
		_later = []
		_bar = floori((pos + LOOK - _start_of(row, 0)) / bar)
		_heart_step = 0.0
	_pos = pos
	var ahead = pos + LOOK * p.pitch_scale
	if ahead >= _start_of(row, _bar + 1):
		_bar += 1
		if next_stage == 3 and stage < 3:
			_later.append([_start_of(row, _bar), "crash", -4.0])
		stage = next_stage
		for h in bar_hits(stage, row, _bar, peril > 0.0) if stage > 0 else []:
			_later.append([_start_of(row, _bar) + h[0] * beat, h[1], h[2] + LEVEL[stage]])
	if peril > 0.0:
		_heart_on_beat(row, beat, pos, ahead)
	var due = _later.filter(func(h): return h[0] <= ahead)
	if due.is_empty():
		return
	_later = _later.filter(func(h): return h[0] > ahead)
	AudioServer.lock()
	var at = p.get_playback_position()
	for h in due:
		_strike(h[1], (h[0] - at) / p.pitch_scale, h[2])
	AudioServer.unlock()

func _heart_on_beat(row, beat, pos, ahead):
	var step = heart_step(peril, row)
	if step != _heart_step:   # a new pace: from its next place after the last beat
		var last = _start_of(row, 0) + _heart_k * _heart_step * beat if _heart_step > 0.0 else pos
		_heart_step = step
		_heart_k = floori((max(last, pos - LATE) - _start_of(row, 0)) / (step * beat) + 0.01)
	var next = _start_of(row, 0) + (_heart_k + 1) * step * beat
	if next <= ahead:
		_heart_k += 1
		_later.append([next, "heart", HEART_DB + 3.0 * (peril - 1.0)])
		heart_beats.emit(max(0.0, next - pos))

func _free_heart():
	if peril <= 0.0:
		return
	var t = Time.get_ticks_usec() / 1000000.0
	if _heart_at < t - 1.0:
		_heart_at = t + 0.3
	if _heart_at <= t + LOOK:
		_strike("heart", _heart_at - t, HEART_DB + 3.0 * (peril - 1.0))
		heart_beats.emit(max(0.0, _heart_at - t))
		_heart_at += 60.0 / lerpf(HEART_SLOW, HEART_FAST, peril)

# One blow, `wait` seconds from now.
func _strike(name: String, wait: float, db: float):
	if wait < -LATE and name != "swell":
		return
	struck[name] = int(struck.get(name, 0)) + 1
	if name in ["low", "mid"]:
		_side = 1 - _side
		name += "_a" if _side == 0 else "_b"
	var voice = _out.get_stream_playback() if _out != null else null
	if voice != null and _streams.has(name):
		voice.play_stream(_streams[name], max(0.0, LEAD - wait), db)
