extends Node
# Sound effects. Most come from free CC0 sound packs (assets/sfx, chosen and levelled by tools/sfx/build_sfx.py;
# assets/sfx/sfx.json maps each game sound to its files and holds the credits); a sound with several files plays
# them in turn. Any sound without files uses a clip made in code from simple waves and noise, built once and cached. The real music is in src/ui/music_player.gd; the ambient pad
# here (a slow four-chord loop of soft detuned tones, rendered a little each frame) only plays when no music
# tracks are loaded (pad_enabled).
# Volumes are 0-100 from the profile settings "sfx_volume" and "music_volume".

const RATE = 22050
const NAMES = ["click", "draw", "play", "summon", "spell", "attack", "hit", "nexus", "death", "level_up", "victory", "defeat"]
# Keyword moments (keyword_moments.gd): always made in code, so they add nothing to the download.
const KW_NAMES = ["kw_glass", "kw_rune", "kw_clang", "kw_boom", "kw_drain", "kw_whoosh", "kw_roar", "kw_heal",
	"kw_soul", "kw_frost", "kw_stun", "kw_pop"]
# Realmsworn 2.0 interface sounds in astralab's airy style: always made in code (nothing to download, no files to
# license). hover = a soft tick under the pointer, flip = a card turning as it is drawn, round = the round title's
# swell, vs_whoosh / vs_impact = the VS intro's halves and diamond, dial = the turn dial pressed, rise = choice
# cards rising in.
const UI_NAMES = ["hover", "flip", "round", "vs_whoosh", "vs_impact", "dial", "rise"]
# Realmsworn 2.0 battle moments and menu sounds (battle_sounds.gd picks the moments), made in code in our own airy
# style: pass, token (the attack token used), clash (both sides struck), buff, debuff, keyword (one gained),
# resolve (a spell resolves), explode (a Nexus destroyed), sweat (a unit left on 1 health), flex (a big boost);
# tab, back and confirm for menus.
const MOMENT_NAMES = ["pass", "token", "clash", "buff", "debuff", "keyword", "resolve", "explode", "sweat", "flex", "overkill",
	"tab", "back", "confirm", "toggle", "open", "pick", "screen", "card_add", "card_remove"]
# Sound effects everywhere (2026-12-07), made in code: deny (not allowed or not enough gold), fanfare (a quest,
# chapter or support champion won), fanfare_soft, star (a constellation star unlocked), heal_arrive (a healer's
# glow), defeat_drum (a run's champion falls), curse (a curse or bad omen), xp_tick (experience filling).
const EXTRA_NAMES = ["deny", "fanfare", "fanfare_soft", "star", "heal_arrive", "defeat_drum", "curse", "xp_tick",
	"land_0", "land_1", "land_2", "land_3", "heft_0", "heft_1", "heft_2", "heft_3", "boss_crack", "boss_break", "combo_hit", "combo_end"]
const PREBUILT = ["heft_0", "heft_1", "heft_2", "heft_3", "combo_hit", "combo_end"]   # EXTRA_NAMES made at start like NAMES (see _process)
# land_0..land_3 (card weight, card_weight.gd): a played unit hitting the table, from a light tap for a cheap card
# to a deep boom with a rumble and falling grit for a 7+ mana card. heft_0..heft_3: picking a hand card up to drag
# it, from a papery flick for a cheap card to a low stony scrape for a 7+ mana one (made in code only).
# Sounds that exist as files only; without files they borrow a generated clip.
const FALLBACK = {"spell_burst": "spell", "spell_fast": "spell", "spell_slow": "spell", "block": "hit", "reward": "level_up",
	"heal": "level_up", "buy": "click", "map_move": "click",
	"coins": "pick", "chest": "confirm", "shop_bell": "pick", "door": "open", "page": "flip", "book": "open", "gong": "vs_impact",
	"equip": "toggle", "dice": "flip", "gem": "pick", "chains": "debuff", "tear": "card_remove", "cloth": "open"}
const SFX_DIR = "res://assets/sfx"
# Keyword, region, set and champion sounds are recipes (sound_map.gd, played by sound_synth.gd): names "kw:<id>",
# "theme:<region>", "champ:<card>", "champ_up:<card>".
const SoundMap = preload("res://src/ui/sound_map.gd")
const MusicPack = preload("res://src/content/music_pack.gd")   # the PC pack holds the keyword/region/champion sounds
const GroundSounds = preload("res://src/ui/drama/ground_sounds.gd")   # footsteps on the map, relics that latch
const LandSounds = preload("res://src/ui/land_sounds.gd")   # "land:<region>:<weight>": a card hitting the table
const Synth = preload("res://src/ui/sound_synth.gd")
const MADE_CACHE_MAX = 160  # made sounds kept at once (a long session meets many champions and keywords)
# A minor - F - C - G, as frequencies of the three notes in each chord (an octave below middle C and up).
const CHORDS = [[110.0, 130.81, 164.81], [87.31, 110.0, 130.81], [130.81, 164.81, 196.0], [98.0, 123.47, 146.83]]
const CHORD_SECONDS = 4.0

var sfx_volume = 70
var music_volume = 40
var pad_enabled = false     # main.gd turns the generated pad on only when there are no music tracks
var enabled = false         # set in _ready: only in the running game (not headless, not outside the scene tree)
var played = []             # names of effects asked for, newest last (tests read it)
var heard = 0               # how many effects were asked for so far (press_feel.gd: did a press make a sound?)
var _cache = {}
var _files = null           # name -> [file names] from sfx.json (loaded on first use)
var _ai_files = null        # name -> [file names] from ai/ai_sfx.json: the ElevenLabs sounds (2026-12-07)
var classic = false         # settings "sound_style" classic: skip the AI sounds (the CC0 files and made-in-code
                            # sounds are always the fallback for a name without AI files)
var _streams = {}           # file name -> AudioStream
var _streams_mounts = 0     # MusicPack.mounts when _streams was last checked (files missing before may be here now)
var _turn = {}              # name -> how many times it played (picks the next file)
var _players = []
var _next_player = 0
var _music = null

func _ready():
	enabled = DisplayServer.get_name() != "headless"
	if enabled:
		_limit()
	for i in range(12):
		var p = AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)

# Several loud sounds at one moment (a thud, a region's accent, a hit) add up to more than a speaker can play and
# crackled: a limiter on the way out holds them just under full.
static func _limit():
	for i in range(AudioServer.get_bus_effect_count(0)):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			return
	var fx = AudioEffectHardLimiter.new()
	fx.ceiling_db = -0.5
	fx.resource_name = "SumLimit"
	AudioServer.add_bus_effect(0, fx)

func set_volumes(sfx, music):
	sfx_volume = clamp(int(sfx), 0, 100)
	music_volume = clamp(int(music), 0, 100)
	if _music != null:
		_music.volume_db = _db(music_volume) - 6.0
		if music_volume == 0 or not pad_enabled:
			_music.stop()
	if music_volume > 0 and pad_enabled:
		start_music()

static func _db(v):
	return -80.0 if v <= 0 else linear_to_db(float(v) / 100.0)

# db: louder or softer than the sound is (a chain's hits grow, combo_finish.gd; a region's accent plays under the thud).
func play(name, pitch := 1.0, db := 0.0):
	heard += 1
	played.append(name)
	if played.size() > 50:
		played.pop_front()
	if not enabled or sfx_volume <= 0 or _players.is_empty():
		return
	var s = stream_for(name)
	if s == null:
		# a made sound still being built on a worker thread plays the moment it is ready
		if _pending.has(name):
			_pending[name]["play"] = Time.get_ticks_msec()
			_pending[name]["pitch"] = pitch
			_pending[name]["db"] = db
		return
	_play_stream(s, pitch, db)

func _play_stream(s, pitch := 1.0, db := 0.0):
	var p = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	p.stream = s
	p.volume_db = _db(sfx_volume) + db
	p.pitch_scale = pitch
	p.play()

# The game's sound effect names (generated ones plus the file-only ones). Made-in-code extras (UI, moment, keyword and
# EXTRA_NAMES, and the "kw:"/"theme:"/"champ:" recipes) are not listed: they need no files.
static func all_names() -> Array:
	return NAMES + FALLBACK.keys()

# The sound for a spell of a speed: burst (and focus) sounds quick, slow sounds big.
static func spell_sound(speed) -> String:
	match str(speed):
		"burst", "focus":
			return "spell_burst"
		"fast":
			return "spell_fast"
		"slow":
			return "spell_slow"
	return "spell"

# sfx.json: {"sounds": {name: [files]}, "credits": [...]}; {} when it is missing.
static func manifest() -> Dictionary:
	var path = SFX_DIR + "/sfx.json"
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if typeof(data) == TYPE_DICTIONARY else {}

func files_for(name) -> Array:
	if _files == null:
		_files = manifest().get("sounds", {})
	if not classic:
		var ai = ai_files_for(name)
		if not ai.is_empty():
			return ai
	return _files.get(name, [])

# The ElevenLabs sounds (assets/sfx/ai/ai_sfx.json, written by tools/audio/import_elevenlabs.py): file names
# relative to the sfx folder, for any sound name (core names, "kw:", "theme:", "champ:").
func ai_files_for(name) -> Array:
	if _ai_files == null:
		_ai_files = {}
		var path = SFX_DIR + "/ai/ai_sfx.json"
		if FileAccess.file_exists(path):
			var data = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(data) == TYPE_DICTIONARY and typeof(data.get("sounds")) == TYPE_DICTIONARY:
				_ai_files = data["sounds"]
	return _ai_files.get(name, [])

# The stream to play for a sound: its files in turn, else the generated clip (or a borrowed one); null if unknown.
func stream_for(name) -> Variant:
	var files = files_for(name)
	if not files.is_empty():
		var n = int(_turn.get(name, 0))
		_turn[name] = n + 1
		var f = files[n % files.size()]
		if _streams_mounts != MusicPack.mounts:
			_streams_mounts = MusicPack.mounts
			for k in _streams.keys():
				if _streams[k] == null:
					_streams.erase(k)
		if not _streams.has(f):
			var path = "%s/%s" % [SFX_DIR, f]
			_streams[f] = load(path) if ResourceLoader.exists(path) else null
		if _streams[f] != null:
			return _streams[f]
	if SoundMap.is_made(name) or drawn(name):
		return made(name)
	var gen = name if NAMES.has(name) or KW_NAMES.has(name) or UI_NAMES.has(name) or MOMENT_NAMES.has(name) or EXTRA_NAMES.has(name) else FALLBACK.get(name, "")
	if gen == "":
		return null
	if not _cache.has(gen):
		_cache[gen] = make(gen)
	return _cache[gen]

# A keyword, region or champion sound: its recipe made into a clip once and kept (or one of the clips above).
# In the running game the clip is built on a worker thread (a sting takes a tenth of a second to make), so the
# first call returns null and the sound plays as soon as it is ready; tests and tools build it at once.
const PLAY_LATE_MS = 450   # a sound ready later than this after it was asked for is kept for next time, not played
var _pending = {}   # name -> {"task": WorkerThreadPool task, "out": {"bytes"}, "play": msec asked to play (0: just warm)}
# Sounds drawn sample by sample in a file of their own, not from a recipe.
static func drawn(name) -> bool:
	return GroundSounds.has(name) or LandSounds.has(name)

static func drawn_bytes(name) -> PackedByteArray:
	return LandSounds.bytes(name) if LandSounds.has(name) else GroundSounds.bytes(name)

func made(name) -> Variant:
	if _cache.has(name):
		return _cache[name]
	var road = drawn(name)
	var r = SoundMap.recipe(name) if not road else {}
	if r.is_empty() and not road:
		return null
	if r.has("clip"):
		return stream_for(r["clip"])
	if _cache.size() > MADE_CACHE_MAX:
		for k in _cache.keys():
			if SoundMap.is_made(k) or LandSounds.has(k):
				_cache.erase(k)
	if not enabled:
		_cache[name] = Synth.make(r) if not road else Synth.wav_of(drawn_bytes(name))
		return _cache[name]
	if not _pending.has(name):
		var out = {}
		var task = WorkerThreadPool.add_task(func(): out["bytes"] = Synth.render_bytes(r) if not road else drawn_bytes(name), false, "sound " + str(name))
		_pending[name] = {"task": task, "out": out, "play": 0}
	return null

# Made sounds whose worker has finished become clips (and play, if they were asked for just now).
func _collect_made():
	for name in _pending.keys():
		var job = _pending[name]
		if not WorkerThreadPool.is_task_completed(job["task"]):
			continue
		WorkerThreadPool.wait_for_task_completion(job["task"])
		_pending.erase(name)
		if not job["out"].has("bytes"):
			continue
		_cache[name] = Synth.wav_of(job["out"]["bytes"])
		if int(job["play"]) > 0 and Time.get_ticks_msec() - int(job["play"]) <= PLAY_LATE_MS and sfx_volume > 0:
			_play_stream(_cache[name], float(job.get("pitch", 1.0)), float(job.get("db", 0.0)))

func _exit_tree():
	for name in _pending:
		WorkerThreadPool.wait_for_task_completion(_pending[name]["task"])
	_pending.clear()

# Queues the made sounds a battle will likely need (its champions' stings and level-up stings); _process makes one a
# frame, so their first play never waits and the battle never stalls.
var _warm = []
func warm(names):
	for n in names:
		if not classic and not ai_files_for(n).is_empty():
			continue   # an ElevenLabs file plays instead: nothing to make
		if (SoundMap.is_made(n) or drawn(n)) and not _cache.has(n) and not _warm.has(n):
			_warm.append(n)
		if str(n).begins_with("champ:"):
			var up = "champ_up:" + str(n).substr(6)
			if not _cache.has(up) and not _warm.has(up):
				_warm.append(up)

const MUSIC_RATE = 16000
const MUSIC_CHUNK = 1000     # samples rendered per frame while the loop is being made (about 6 ms)
var _music_data = PackedFloat32Array()
var _music_done = 0

func start_music():
	if not enabled or music_volume <= 0 or not pad_enabled:
		return
	if _music == null:
		_music = AudioStreamPlayer.new()
		add_child(_music)
		_music_data.resize(int(CHORD_SECONDS * CHORDS.size() * MUSIC_RATE))
	_music.volume_db = _db(music_volume) - 6.0
	if _music.stream != null and not _music.playing:
		_music.play()

func _process(_delta):
	if not enabled:
		return
	# Effects are built one per frame at start, so the first time each plays there is no stall (the pick-up sounds
	# too: they play the moment a card is dragged, where a stall would be felt).
	for name in NAMES:
		if not _cache.has(name) and files_for(name).is_empty():
			_cache[name] = make(name)
			return
	for name in PREBUILT:
		if not _cache.has(name) and files_for(name).is_empty():
			_cache[name] = make(name)
			return
	if not _pending.is_empty():
		_collect_made()
	if not _warm.is_empty() and _pending.size() < 3:
		made(_warm.pop_front())
		return
	if _music == null or _music.stream != null or music_volume <= 0:
		return
	var n = _music_data.size()
	var stop = min(n, _music_done + MUSIC_CHUNK)
	for i in range(_music_done, stop):
		_music_data[i] = music_sample(float(i) / MUSIC_RATE)
	_music_done = stop
	if _music_done >= n:
		var bytes = PackedByteArray()
		bytes.resize(n * 2)
		for i in range(n):
			bytes.encode_s16(i * 2, int(clamp(_music_data[i], -1.0, 1.0) * 32000.0))
		var wav = AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = MUSIC_RATE
		wav.data = bytes
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
		_music.stream = wav
		_music_data = PackedFloat32Array()
		_music.play()

# One sample of the pad at time t (seconds): each chord fades in and out over its four seconds and
# overlaps the next a little, so the loop never clicks.
static func music_sample(t):
	var total = CHORD_SECONDS * CHORDS.size()
	t = fmod(t, total)
	var out = 0.0
	for k in range(CHORDS.size()):
		var start = k * CHORD_SECONDS
		var local = fmod(t - start + total, total)
		if local > CHORD_SECONDS + 1.0:
			continue
		var env = clamp(local / 1.2, 0.0, 1.0) * clamp((CHORD_SECONDS + 1.0 - local) / 1.5, 0.0, 1.0)
		if env <= 0.0:
			continue
		# Phase runs from the chord's own start, so it stays smooth where the loop wraps around.
		for f in CHORDS[k]:
			out += env * (sin(TAU * f * local) + 0.35 * sin(TAU * f * 2.003 * local) + 0.5 * sin(TAU * f * 0.997 * local))
	return out * 0.06

# ---------- effect recipes ----------
# Each effect is a short mono 16-bit clip. Noise comes from a fixed-seed generator, so clips sound the same every time.
static func make(name) -> AudioStreamWAV:
	var data = samples(name)
	var bytes = PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in range(data.size()):
		bytes.encode_s16(i * 2, int(clamp(data[i], -1.0, 1.0) * 32000.0))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav

static func samples(name) -> PackedFloat32Array:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(name)
	var out = PackedFloat32Array()
	match name:
		"click":
			out = _tone(0.04, func(t): return sin(TAU * 1900.0 * t) * exp(-t * 120.0) * 0.5)
		"draw":
			out = _tone(0.09, func(t): return rng.randf_range(-1, 1) * exp(-t * 45.0) * 0.35 * (1.0 - exp(-t * 400.0)))
		"play":
			out = _tone(0.16, func(t): return (rng.randf_range(-1, 1) * 0.25 + sin(TAU * (300.0 + 900.0 * t) * t) * 0.4) * exp(-t * 18.0))
		"summon":
			out = _bell([659.25, 987.77], 0.09, 0.45)
		"spell":
			out = _bell([783.99, 1046.5, 1318.5], 0.06, 0.5, 6.0)
		"attack":
			out = _tone(0.28, func(t): return (rng.randf_range(-1, 1) * 0.35 * exp(-t * 9.0) + sin(TAU * (160.0 - 220.0 * t) * t) * 0.5 * exp(-t * 14.0)))
		"hit":
			out = _tone(0.22, func(t): return sin(TAU * (95.0 - 120.0 * t) * t) * exp(-t * 16.0) * 0.8 + rng.randf_range(-1, 1) * exp(-t * 70.0) * 0.4)
		"nexus":
			out = _tone(0.5, func(t): return sin(TAU * (70.0 - 50.0 * t) * t) * exp(-t * 7.0) * 0.9 + rng.randf_range(-1, 1) * exp(-t * 20.0) * 0.3)
		"death":
			out = _tone(0.35, func(t): return sin(TAU * (440.0 - 500.0 * t) * t) * exp(-t * 8.0) * 0.4)
		"level_up":
			out = _bell([523.25, 659.25, 783.99, 1046.5], 0.08, 0.7)
		"victory":
			out = _bell([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.12, 1.3, 3.0)
		"defeat":
			out = _bell([392.0, 311.13, 261.63, 196.0], 0.18, 1.3, 2.5)
		# Realmsworn 2.0 interface sounds (UI_NAMES)
		"hover":      # a soft, high glassy tick (quiet: it plays often)
			out = _tone(0.06, func(t): return (sin(TAU * 2350.0 * t) * 0.10 + sin(TAU * 3520.0 * t) * 0.04) * exp(-t * 70.0) * min(1.0, t * 2000.0))
		"flip":       # a card turning: a short papery flick with a little air after it
			out = _tone(0.12, func(t): return rng.randf_range(-1, 1) * (exp(-t * 90.0) * 0.32 + exp(-pow((t - 0.05) * 60.0, 2.0)) * 0.12))
		"round":      # the round title: an airy swell that settles on a soft fifth
			out = _tone(1.1, func(t):
				var swell = min(1.0, t / 0.35) * exp(-max(0.0, t - 0.35) * 3.2)
				return (sin(TAU * 392.0 * t) * 0.16 + sin(TAU * 587.33 * t) * 0.12 + sin(TAU * 784.0 * t) * 0.05) * swell + rng.randf_range(-1, 1) * swell * 0.04)
		"vs_whoosh":  # the VS halves sliding in: a wide sweep of air
			out = _tone(0.7, func(t):
				var env = sin(PI * min(1.0, t / 0.7)) * (0.6 + 0.4 * sin(TAU * 2.0 * t))
				return rng.randf_range(-1, 1) * env * 0.28 + sin(TAU * (180.0 + 260.0 * t) * t) * env * 0.08)
		"vs_impact":  # the VS diamond landing: a deep hit with a bright ring over it
			out = _tone(1.2, func(t): return sin(TAU * (68.0 - 22.0 * t) * t) * exp(-t * 5.0) * 0.75 + rng.randf_range(-1, 1) * exp(-t * 40.0) * 0.3 + (sin(TAU * 1318.5 * t) * 0.07 + sin(TAU * 1975.5 * t) * 0.04) * exp(-t * 2.6))
		"dial":       # the turn dial pressed: a rounded click and a short resonant chime
			out = _tone(0.45, func(t): return sin(TAU * 880.0 * t) * exp(-t * 9.0) * 0.18 + sin(TAU * 1320.0 * t) * exp(-t * 12.0) * 0.08 + rng.randf_range(-1, 1) * exp(-t * 180.0) * 0.25)
		"rise":       # choice cards rising in: a soft upward shimmer
			out = _tone(0.5, func(t): return sin(TAU * (600.0 + 500.0 * t) * t) * sin(PI * min(1.0, t / 0.5)) * 0.14 + sin(TAU * 1760.0 * t) * exp(-t * 8.0) * 0.04 * min(1.0, t * 40.0))
		# Realmsworn 2.0 battle moments and menu sounds (MOMENT_NAMES)
		"pass":       # passing: two soft notes stepping down, rounded off
			out = _bell([698.46, 523.25], 0.07, 0.45, 7.0)
			out = _gain(out, 0.7)
		"token":      # the attack token used: a bright blade-like ring with a short swish under it
			out = _tone(0.5, func(t): return (sin(TAU * 1480.0 * t) * 0.14 + sin(TAU * 2210.0 * t) * 0.07) * exp(-t * 7.0) * min(1.0, t * 600.0) + rng.randf_range(-1, 1) * sin(PI * min(1.0, t / 0.12)) * 0.12 * float(t < 0.12))
		"clash":      # two fighters striking at once: two metal knocks a hair apart over a dull thud
			out = _tone(0.35, func(t):
				var k1 = (sin(TAU * 610.0 * t) * 0.22 + sin(TAU * 1490.0 * t) * 0.1) * exp(-t * 18.0)
				var t2 = max(0.0, t - 0.035)
				var k2 = (sin(TAU * 540.0 * t2) * 0.2 + sin(TAU * 1330.0 * t2) * 0.09) * exp(-t2 * 18.0) * float(t >= 0.035)
				return k1 + k2 + sin(TAU * (110.0 - 60.0 * t) * t) * exp(-t * 14.0) * 0.4 + rng.randf_range(-1, 1) * exp(-t * 90.0) * 0.25)
		"buff":       # stats going up: a quick rising pair of sparkles
			out = _bell([880.0, 1318.5], 0.06, 0.45, 7.5)
			out = _gain(out, 0.75)
		"debuff":     # stats going down: a short tone sliding down and dulling
			out = _tone(0.35, func(t): return sin(TAU * (520.0 - 380.0 * t) * t) * exp(-t * 9.0) * 0.28 * min(1.0, t * 300.0))
		"keyword":    # a keyword gained: a glassy shimmer that rises
			out = _tone(0.45, func(t): return (sin(TAU * (1200.0 + 600.0 * t) * t) * 0.09 + sin(TAU * (1800.0 + 900.0 * t) * t) * 0.05) * sin(PI * min(1.0, t / 0.45)) * (0.7 + 0.3 * sin(TAU * 24.0 * t)))
		"resolve":    # a spell resolving: a breath of air opening into a high bell
			out = _tone(0.7, func(t): return rng.randf_range(-1, 1) * exp(-t * 10.0) * 0.1 * min(1.0, t * 50.0) + (sin(TAU * 1567.98 * t) * 0.1 + sin(TAU * 2349.3 * t) * 0.04) * exp(-max(0.0, t - 0.05) * 5.0) * float(t >= 0.05))
		"explode":    # a Nexus destroyed: a deep falling boom with a long rumbling tail
			out = _tone(1.6, func(t): return sin(TAU * (55.0 - 25.0 * t) * t) * exp(-t * 2.6) * 0.85 + rng.randf_range(-1, 1) * exp(-t * 3.2) * 0.35 * (0.6 + 0.4 * sin(TAU * 7.0 * t)) + sin(TAU * 196.0 * t) * exp(-t * 4.0) * 0.08)
		"sweat":      # a unit left on 1 health: a tiny nervous wobble
			out = _tone(0.3, func(t): return sin(TAU * (900.0 + 90.0 * sin(TAU * 18.0 * t)) * t) * exp(-t * 9.0) * 0.14 * min(1.0, t * 200.0))
		"flex":       # a big boost: a punchy upward sweep that lands on a bell
			out = _tone(0.6, func(t): return sin(TAU * (200.0 + 900.0 * min(t, 0.18)) * t) * exp(-t * 6.0) * 0.3 * min(1.0, t * 200.0) + sin(TAU * 1046.5 * t) * exp(-max(0.0, t - 0.16) * 5.0) * 0.12 * float(t >= 0.16))
		"overkill":   # a unit hit far past its Health: a thump, then a whistle flying up and away
			out = _tone(0.7, func(t):
				var thump = sin(TAU * (140.0 - 80.0 * t) * t) * exp(-t * 16.0) * 0.45 + rng.randf_range(-1, 1) * exp(-t * 60.0) * 0.2
				var u = max(0.0, t - 0.08)
				var whistle = sin(TAU * (700.0 + 1500.0 * u) * u) * sin(PI * min(1.0, u / 0.62)) * 0.13 * float(t >= 0.08)
				return thump + whistle)
		"tab":        # switching tabs: a soft wooden tick
			out = _tone(0.05, func(t): return (sin(TAU * 1250.0 * t) * 0.3 + rng.randf_range(-1, 1) * 0.1) * exp(-t * 110.0))
		"back":       # going back: a short breath of air falling away
			out = _tone(0.22, func(t): return rng.randf_range(-1, 1) * sin(PI * min(1.0, t / 0.22)) * 0.14 + sin(TAU * (700.0 - 900.0 * t) * t) * exp(-t * 18.0) * 0.12)
		"confirm":    # starting or saving: a warm, open two-note chord
			out = _bell([523.25, 783.99], 0.04, 0.6, 5.0)
		"toggle":     # a switch flipped: a small two-step click
			out = _tone(0.09, func(t): return (sin(TAU * 1500.0 * t) * exp(-t * 140.0) + sin(TAU * 2100.0 * max(0.0, t - 0.035)) * exp(-max(0.0, t - 0.035) * 140.0) * float(t >= 0.035)) * 0.22)
		"open":       # a list opening: a soft upward flick of air
			out = _tone(0.16, func(t): return rng.randf_range(-1, 1) * sin(PI * min(1.0, t / 0.16)) * 0.1 + sin(TAU * (900.0 + 1200.0 * t) * t) * exp(-t * 20.0) * 0.08)
		"pick":       # picking from a list: a light glassy tap
			out = _tone(0.18, func(t): return (sin(TAU * 1760.0 * t) * 0.14 + sin(TAU * 2640.0 * t) * 0.05) * exp(-t * 22.0) * min(1.0, t * 800.0))
		"screen":     # a new screen: a low soft swell, barely there
			out = _tone(0.5, func(t): return (sin(TAU * 220.0 * t) * 0.07 + sin(TAU * 330.0 * t) * 0.05) * sin(PI * min(1.0, t / 0.5)) + rng.randf_range(-1, 1) * sin(PI * min(1.0, t / 0.5)) * 0.025)
		"card_add":   # a card into a deck: a quick slide that lands on a bright tick
			out = _tone(0.2, func(t): return rng.randf_range(-1, 1) * exp(-t * 30.0) * 0.16 + sin(TAU * 1318.5 * t) * exp(-max(0.0, t - 0.06) * 18.0) * 0.12 * float(t >= 0.06))
		"card_remove":# a card out of a deck: the same slide, falling away
			out = _tone(0.2, func(t): return rng.randf_range(-1, 1) * exp(-t * 26.0) * 0.14 + sin(TAU * (700.0 - 600.0 * t) * t) * exp(-t * 14.0) * 0.1)
		# sound effects everywhere (EXTRA_NAMES)
		"deny":       # not allowed: two short low buzzes
			out = _tone(0.3, func(t):
				var on = float(t < 0.11 or (t > 0.15 and t < 0.26))
				return (sin(TAU * 196.0 * t) * 0.25 + sin(TAU * 207.0 * t) * 0.18 + sin(TAU * 392.0 * t) * 0.06) * on * min(1.0, fmod(t, 0.15) * 300.0))
		"fanfare":    # a win to celebrate: a bright rising arpeggio that lands on a ringing chord
			out = _bell([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.07, 1.4, 2.8)
		"fanfare_soft":
			out = _gain(_bell([659.25, 783.99, 1046.5], 0.08, 0.9, 4.0), 0.7)
		"star":       # a constellation star lighting up: a glassy cluster that sparkles upward
			out = _tone(1.1, func(t):
				var s = 0.0
				for k in range(4):
					var u = t - k * 0.06
					if u > 0.0:
						var f = [1318.5, 1760.0, 2093.0, 2637.0][k]
						s += (sin(TAU * f * u) * 0.12 + sin(TAU * f * 2.0 * u) * 0.03) * exp(-u * 4.0) * min(1.0, u * 900.0)
				return s + rng.randf_range(-1, 1) * exp(-t * 12.0) * 0.02)
		"heal_arrive":# a healer's glow: a warm, slow swell of a major chord
			out = _tone(1.2, func(t): return (sin(TAU * 392.0 * t) * 0.14 + sin(TAU * 493.88 * t) * 0.1 + sin(TAU * 587.33 * t) * 0.08 + sin(TAU * 784.0 * t) * 0.04) * sin(PI * min(1.0, t / 1.2)) * (1.0 + 0.05 * sin(TAU * 5.0 * t)))
		"defeat_drum":# the champion falls: two heavy, slow drum strokes
			out = _tone(1.3, func(t):
				var u = t if t < 0.5 else t - 0.5
				return sin(TAU * (70.0 - 25.0 * u) * u) * exp(-u * 6.0) * 0.8 + rng.randf_range(-1, 1) * exp(-u * 40.0) * 0.2)
		"curse":      # a curse or bad omen: a low, wavering tritone that sinks
			out = _tone(0.9, func(t): return (sin(TAU * (220.0 - 40.0 * t) * t) * 0.22 + sin(TAU * (311.13 - 55.0 * t) * t) * 0.16) * sin(PI * min(1.0, t / 0.9)) * (0.8 + 0.2 * sin(TAU * 9.0 * t)))
		"xp_tick":    # experience filling: a tiny bright tick
			out = _tone(0.05, func(t): return sin(TAU * 2637.0 * t) * exp(-t * 90.0) * 0.18)
		# card weight: the heavier the card, the lower, longer and grittier its landing
		"land_0":     # a light card: a soft tap on the table
			out = _tone(0.14, func(t): return sin(TAU * (190.0 - 160.0 * t) * t) * exp(-t * 38.0) * 0.45 + rng.randf_range(-1, 1) * exp(-t * 110.0) * 0.2)
		"land_1":     # a solid thump
			out = _tone(0.24, func(t): return sin(TAU * (128.0 - 110.0 * t) * t) * exp(-t * 20.0) * 0.65 + rng.randf_range(-1, 1) * exp(-t * 70.0) * 0.28)
		"land_2":     # a heavy thud with a crunch of stone under it
			out = _tone(0.5, func(t): return sin(TAU * (88.0 - 60.0 * t) * t) * exp(-t * 9.0) * 0.8 + rng.randf_range(-1, 1) * (exp(-t * 45.0) * 0.35 + exp(-t * 9.0) * 0.06))
		"land_3":     # a colossal slam: a deep boom, a rolling rumble and grit falling after it
			out = _tone(1.1, func(t):
				var boom = sin(TAU * (60.0 - 26.0 * t) * t) * exp(-t * 4.2) * 0.62
				var rumble = sin(TAU * 38.0 * t + sin(TAU * 7.0 * t) * 2.0) * exp(-t * 2.6) * 0.22
				var crack = rng.randf_range(-1, 1) * exp(-t * 55.0) * 0.3
				var grit = rng.randf_range(-1, 1) * exp(-pow((t - 0.35) * 5.0, 2.0)) * 0.07
				return boom + rumble + crack + grit)
		# a final boss coming down (drama/boss_fall.gd)
		"boss_crack":   # rock splitting: a sharp snap, a groan under it
			out = _tone(0.55, func(t):
				var snap = rng.randf_range(-1, 1) * (exp(-t * 60.0) * 0.6 + exp(-pow((t - 0.07) * 45.0, 2.0)) * 0.35)
				return snap + sin(TAU * (74.0 - 40.0 * t) * t + sin(TAU * 13.0 * t)) * exp(-t * 7.0) * 0.5)
		"boss_break":   # all of it at once: a blast, a long roll down into the ground, stones falling after it
			out = _tone(2.4, func(t):
				var blast = sin(TAU * (52.0 - 11.0 * t) * t) * exp(-t * 2.1) * 0.6 + rng.randf_range(-1, 1) * exp(-t * 18.0) * 0.42
				var roll = sin(TAU * 31.0 * t + sin(TAU * 5.0 * t) * 2.5) * exp(-t * 1.5) * 0.26
				var stones = rng.randf_range(-1, 1) * (0.55 if rng.randf() < 0.012 else 0.05) * exp(-pow((t - 0.8) * 1.5, 2.0))
				return (blast + roll + stones) * 0.75)   # together they would go over full scale and crackle
		# a long chain of damage (combo_finish.gd): one struck note, played higher for every hit, and the slam that ends it
		"combo_hit":
			out = _tone(0.34, func(t):
				var ring = (sin(TAU * 392.0 * t) * 0.3 + sin(TAU * 784.0 * t) * 0.14 + sin(TAU * 1081.0 * t) * 0.07) * exp(-t * 10.0)
				return (ring + sin(TAU * (120.0 - 110.0 * t) * t) * exp(-t * 17.0) * 0.42 + rng.randf_range(-1, 1) * exp(-t * 85.0) * 0.22) * minf(1.0, t * 700.0))
		"combo_end":   # the same note, an octave of it at once, over a boom that rolls away
			out = _tone(1.5, func(t):
				var boom = sin(TAU * (58.0 - 14.0 * t) * t) * exp(-t * 3.0) * 0.55 + rng.randf_range(-1, 1) * exp(-t * 22.0) * 0.3
				var ring = (sin(TAU * 196.0 * t) * 0.16 + sin(TAU * 392.0 * t) * 0.12 + sin(TAU * 587.3 * t) * 0.09 + sin(TAU * 784.0 * t) * 0.07) * exp(-t * 3.4)
				return (boom + ring) * 0.85 * minf(1.0, t * 700.0))
		# card weight in the hand: picking a card up, quieter than its landing, lower and slower the dearer it is
		"heft_0":     # a cheap card: a quick papery flick
			out = _tone(0.09, func(t): return rng.randf_range(-1, 1) * exp(-t * 60.0) * sin(PI * min(1.0, t / 0.09)) * 0.16)
		"heft_1":     # a firm card lifted: a short swish with a soft wooden tick
			out = _tone(0.16, func(t): return rng.randf_range(-1, 1) * sin(PI * min(1.0, t / 0.16)) * 0.13 + sin(TAU * 310.0 * t) * exp(-t * 45.0) * 0.12)
		"heft_2":     # a heavy card heaved up: a low grunt of stone and a slow swish
			out = _tone(0.3, func(t): return sin(TAU * (95.0 + 40.0 * t) * t) * sin(PI * min(1.0, t / 0.3)) * 0.22 + rng.randf_range(-1, 1) * sin(PI * min(1.0, t / 0.3)) * 0.09)
		"heft_3":     # a colossal card wrenched off the table: a deep stony scrape that rises, grit trickling off it
			out = _tone(0.5, func(t):
				var env = sin(PI * min(1.0, t / 0.5))
				var scrape = sin(TAU * (62.0 + 50.0 * t) * t + sin(TAU * 11.0 * t) * 1.5) * env * 0.26
				var grit = rng.randf_range(-1, 1) * env * (0.07 + 0.05 * sin(TAU * 17.0 * t))
				return scrape + grit)
		# keyword moments
		"kw_glass":   # Barrier breaking: a bright crack, then tinkling shards
			out = _tone(0.45, func(t): return rng.randf_range(-1, 1) * exp(-t * 30.0) * 0.45 + sin(TAU * 2600.0 * t) * exp(-t * 9.0) * 0.12 * (1.0 + sin(TAU * 31.0 * t)) + sin(TAU * 3900.0 * t) * exp(-t * 14.0) * 0.08)
		"kw_rune":    # SpellShield: a shimmering chord that swells and fades
			out = _bell([987.77, 1244.5, 1479.98], 0.03, 0.6, 5.0)
		"kw_clang":   # Tough, Formidable: struck metal (inharmonic partials)
			out = _tone(0.4, func(t): return (sin(TAU * 420.0 * t) * 0.3 + sin(TAU * 1130.0 * t) * 0.2 + sin(TAU * 1870.0 * t) * 0.12) * exp(-t * 11.0) + rng.randf_range(-1, 1) * exp(-t * 90.0) * 0.3)
		"kw_boom":    # Overwhelm, Impact: a deep thump that punches through
			out = _tone(0.45, func(t): return sin(TAU * (60.0 - 30.0 * t) * t) * exp(-t * 8.0) * 0.95 + rng.randf_range(-1, 1) * exp(-t * 35.0) * 0.35)
		"kw_drain":   # Lifesteal: a rising, breathy sweep
			out = _tone(0.5, func(t): return sin(TAU * (220.0 + 700.0 * t) * t) * sin(PI * t / 0.5) * 0.3 + rng.randf_range(-1, 1) * sin(PI * t / 0.5) * 0.08)
		"kw_whoosh":  # Quick Attack, Double Attack: a fast swish of air
			out = _tone(0.25, func(t): return rng.randf_range(-1, 1) * sin(PI * t / 0.25) * (0.35 + 0.25 * sin(TAU * 18.0 * t)))
		"kw_roar":    # Fury: a low growl
			out = _tone(0.55, func(t): return (sin(TAU * 85.0 * t) + 0.5 * sin(TAU * 127.0 * t)) * (0.5 + 0.5 * sin(TAU * 23.0 * t)) * min(1.0, t * 20.0) * exp(-t * 4.0) * 0.45 + rng.randf_range(-1, 1) * exp(-t * 6.0) * 0.12)
		"kw_heal":    # Regeneration: a soft rising chime
			out = _bell([523.25, 783.99, 1046.5], 0.07, 0.6, 5.0)
		"kw_soul":    # Last Breath, Deathless, Ephemeral: an airy falling bell
			out = _bell([1174.66, 880.0, 659.25], 0.1, 0.8, 3.5)
		"kw_frost":   # Frostbite: crackling ice
			out = _tone(0.4, func(t): return rng.randf_range(-1, 1) * (0.5 if rng.randf() < 0.08 else 0.06) * exp(-t * 6.0) + sin(TAU * 3100.0 * t) * exp(-t * 12.0) * 0.08)
		"kw_stun":    # Stun: little twinkling stars
			out = _bell([1568.0, 2093.0, 1568.0, 2093.0], 0.06, 0.5, 7.0)
		"kw_pop":     # any keyword ability going off: a short bright pop
			out = _tone(0.16, func(t): return sin(TAU * (520.0 + 900.0 * t) * t) * exp(-t * 22.0) * 0.5 + rng.randf_range(-1, 1) * exp(-t * 120.0) * 0.15)
	return out

static func _gain(data: PackedFloat32Array, k) -> PackedFloat32Array:
	for i in range(data.size()):
		data[i] *= k
	return data

static func _tone(seconds, f) -> PackedFloat32Array:
	var n = int(seconds * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		out[i] = f.call(float(i) / RATE)
	return out

# Notes struck one after another, each a bell-like tone (a few inharmonic partials with a quick decay).
static func _bell(notes, gap, seconds, decay = 4.0) -> PackedFloat32Array:
	var n = int(seconds * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	for k in range(notes.size()):
		var start = int(k * gap * RATE)
		var f = notes[k]
		for i in range(start, n):
			var t = float(i - start) / RATE
			var env = exp(-t * decay) * min(1.0, t * 300.0)
			out[i] += env * (sin(TAU * f * t) * 0.32 + sin(TAU * f * 2.76 * t) * 0.08 + sin(TAU * f * 5.4 * t) * 0.03)
	return out
