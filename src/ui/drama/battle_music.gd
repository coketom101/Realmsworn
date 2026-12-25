extends RefCounted
# The music follows the fight (Thomas, 2026-12-22, and again 2026-12-25: "builds as you near a win and drops to a
# heartbeat when you're nearly beaten"). No new tracks: the battle track that plays is mixed live, and drums or a
# heartbeat play over it in time with it (fight_layers.gd).
#   heat 0..1   how near you are to winning: the track opens up and the drums join in, stage by stage
#   peril 0..1  how near you are to losing: the track sinks away behind a wall and a heartbeat is left
# mood is the two in one word, for tests and tools:
#   calm   an even fight: held back a little, so there is room to grow
#   build  it is going your way (the enemy Nexus is falling, your table can reach it, a chain of cards, a mission)
#   win    an attack of yours wins, or the end is one good blow away: full, bright, every drum
#   low    your Nexus is nearly gone, or the enemy's next attack ends it: hardly more than a heartbeat
#   edge   both at once: heart and drums together
# read() and mood() are pure (tests/suites/game_drama.gd, fight_music.gd). mix() moves four effects on the tracks' own
# bus (MusicPlayer.TRACK_BUS; ducking and the Dark's shade sit on the bus behind it, so they never fight). It reads only
# what the player can see: what is `known` comes from the lethal watch, which plays fair (lethal_watch.gd).
const Drama = preload("res://src/ui/drama/drama.gd")
const GLIDE = 1.1        # seconds from one mood to the next
const HOLD = 4.0         # seconds the music keeps its heat when the chance is gone: it doesn't flap with every move
const CHAIN_FROM = 2     # cards played this round from which the music starts to build
const CHAIN_FULL = 6
const FOE_HIGH = 0.75    # the enemy Nexus starts to count below this part of its health...
const FOE_LOW = 0.2      # ... and with this much or less left the end is near
const WIN = 0.85         # heat from which it counts as a win in reach
const LOW_AT = 5         # your Nexus at or below this, or a quarter of its health: as the red edges (BattleJuice.danger)
const SURE = 0.75        # peril when the enemy's next attack defeats you however you block
const DIP = -9.0         # dB more, for the first moments of falling into peril: the floor drops away...
const DIP_HOLD = 2.4     # ... for this long, and comes back halfway

# gain (dB), treble (dB on the high shelf), bass_cut (Hz: everything under it goes), dull (Hz: over it goes)
const MIX = {
	"off": {"gain": 0.0, "treble": 0.0, "bass_cut": 10.0, "dull": 20000.0},
	"calm": {"gain": -2.0, "treble": -3.5, "bass_cut": 10.0, "dull": 9000.0},
	"win": {"gain": 1.5, "treble": 3.0, "bass_cut": 10.0, "dull": 20000.0},
	"low": {"gain": -12.0, "treble": 0.0, "bass_cut": 130.0, "dull": 850.0},
}
const OFF = {"mood": "off", "heat": 0.0, "peril": 0.0}

# ---------- what the fight sounds like (pure) ----------

# Whether these attackers get through: the enemy blocks the strongest ones with every unit it has.
static func can_win(powers: Array, blockers: int, foe_nexus: int) -> bool:
	var p = powers.duplicate()
	p.sort()
	var sum = 0
	for i in range(p.size() - blockers):
		sum += int(p[i])
	return sum >= foe_nexus and foe_nexus > 0

# How near a win is. s: {foe, foe_max, chain, lethal, might (your table's Power), goal, count (a mission's)}
static func heat(s: Dictionary) -> float:
	if s.get("lethal", false) or s.get("stand", false):
		return 1.0
	var foe = float(s["foe"])
	var near = clampf((FOE_HIGH - foe / max(1.0, float(s["foe_max"]))) / (FOE_HIGH - FOE_LOW), 0.0, 1.0)
	var goal = int(s.get("goal", 0))
	if goal > 0:
		var done = int(s.get("count", 0))
		near = max(near, 1.0 if goal > 1 and done >= goal - 1 else float(done) / goal * 0.9)
	if near >= 1.0:
		return 0.92
	var reach = clampf(float(s.get("might", 0)) / max(1.0, foe) - 0.4, 0.0, 0.6) / 0.6   # what your table could deal
	var chain = clampf(float(int(s.get("chain", 0)) - CHAIN_FROM + 1) / (CHAIN_FULL - CHAIN_FROM + 1), 0.0, 1.0)
	return min(WIN - 0.02, near * 0.8 + reach * 0.22 + chain * 0.35)

# How near a defeat is. s: {nexus, max, sure}
static func peril(s: Dictionary) -> float:
	var limit = max(LOW_AT, ceili(float(s["max"]) * 0.25))
	var n = float(s["nexus"])
	var k = clampf(1.0 - (n - 1.0) / float(limit), 0.35, 1.0) if n <= limit else 0.0
	return max(k, SURE if s.get("sure", false) or s.get("stand", false) else 0.0)

# {"mood", "heat", "peril"}
static func mood(s: Dictionary) -> Dictionary:
	if s.get("over", false):
		return OFF
	var h = heat(s)
	var p = peril(s)
	var word = "calm"
	if p > 0.0:
		word = "edge" if h >= WIN else "low"
	elif h >= WIN:
		word = "win"
	elif h >= 0.2:
		word = "build"
	return {"mood": word, "heat": h, "peril": p}

static func _mixed(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out = {}
	for key in a:   # frequencies glide by ear: evenly in octaves
		out[key] = exp(lerpf(log(a[key]), log(b[key]), k)) if key in ["bass_cut", "dull"] else lerpf(a[key], b[key], k)
	return out

# The numbers for a mood: heat opens the track up, peril sinks it (half as far when a win is in reach too).
static func numbers(m: Dictionary) -> Dictionary:
	if m["mood"] == "off":
		return MIX["off"].duplicate()
	var up = _mixed(MIX["calm"], MIX["win"], smoothstep(0.0, WIN, m["heat"]))
	if m["peril"] <= 0.0:
		return up
	return _mixed(up, MIX["low"], lerpf(0.6, 1.0, m["peril"]) * (0.45 if m["mood"] == "edge" else 1.0))

# What a battle looks like to it. game: Combat; me: your side. known: {"win", "sure"} from the lethal watch when it is
# on (battle_screen.gd); without it a rough sum says whether an attack gets through.
static func read(game, me: int, known := {}) -> Dictionary:
	var p = game.players[me]
	var f = game.players[1 - me]
	var powers = []
	var might = 0
	for u in p["board"]:
		var n = max(0, int(game.power_of(u)))
		might += n
		if p.get("attack_token", false) and game.phase == "main":
			powers.append(n)
	var s = {"over": game.phase == "over", "nexus": int(p["nexus"]), "max": int(p.get("max_nexus", p["nexus"])),
		"foe": int(f["nexus"]), "foe_max": int(f.get("max_nexus", f["nexus"])), "might": might,
		"chain": int(p["counters"].get("cards_played_round", 0)), "stand": game.stand_side == me,
		"lethal": bool(known["win"]) if known.has("win") else can_win(powers, f["board"].size(), int(f["nexus"])),
		"sure": bool(known.get("sure", false))}
	if me == 0 and not game.mission.is_empty() and game.mission["state"] == "open":
		s["goal"] = int(game.mission["goal"])
		s["count"] = int(game.mission["count"])
	return s

# ---------- the mixing desk ----------
var now = OFF            # what it glides to (tests and tools read it)
var _want = OFF          # a cooler mood waiting for HOLD to pass
var _at = MIX["off"].duplicate()
var _fx = {}
var _tween = null
var _wait = null

static func _same(a: Dictionary, b: Dictionary) -> bool:
	return a["mood"] == b["mood"] and is_equal_approx(a["heat"], b["heat"]) and is_equal_approx(a["peril"], b["peril"])

# player: MusicPlayer. A mood it already has changes nothing, so every redraw may ask.
func mix(player, m: Dictionary, glide := GLIDE):
	if not Drama.on():
		m = OFF
	var live = player.enabled and player.is_inside_tree()
	if _same(m, now):
		_stop_waiting()
		return
	if live and m["mood"] != "off" and now["heat"] >= WIN and m["heat"] < WIN and m["peril"] <= now["peril"]:
		if _wait == null or not _wait.is_valid():   # a win in reach slips away: hold on a little first
			_wait = player.create_tween().set_ignore_time_scale(true)
			_wait.tween_interval(HOLD)
			_wait.tween_callback(func(): _go(player, _want, GLIDE * 1.6))
		_want = m
		return
	_stop_waiting()
	_go(player, m, glide)

func _stop_waiting():
	if _wait != null and _wait.is_valid():
		_wait.kill()
	_wait = null

func _go(player, m: Dictionary, glide: float):
	var falls = m["peril"] > 0.0 and now["peril"] <= 0.0 and m["mood"] == "low"
	now = m
	if player.layers != null:
		player.layers.follow(m)
	var bus = AudioServer.get_bus_index(player.TRACK_BUS)
	if not player.enabled or bus < 0 or not player.is_inside_tree():
		return
	if _fx.is_empty():
		_fx = {"gain": AudioEffectAmplify.new(), "treble": AudioEffectHighShelfFilter.new(), "bass_cut": AudioEffectHighPassFilter.new(), "dull": AudioEffectLowPassFilter.new()}
		_fx["treble"].cutoff_hz = 3200.0
		for key in _fx:
			AudioServer.add_bus_effect(bus, _fx[key])
		_set_all(_at)
	_switch(bus, true)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var to = numbers(m)
	_tween = player.create_tween().set_ignore_time_scale(true)
	if falls:   # the floor drops away, then some of the music comes back
		var deep = to.duplicate()
		deep["gain"] += DIP
		_glide(deep, 0.7)
		_tween.tween_interval(DIP_HOLD)
		_glide(to, 3.0, deep)
	else:
		_glide(to, glide)
	if m["mood"] == "off":
		_tween.tween_callback(func(): _switch(bus, false))   # menus play the track as it is, at no cost

func _glide(to: Dictionary, time: float, from = null):
	var a = from if from != null else _at.duplicate()
	_tween.tween_method(func(k):
		_at = _mixed(a, to, k)
		_set_all(_at), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_all(v: Dictionary):
	_fx["gain"].volume_db = v["gain"]
	_fx["treble"].gain = db_to_linear(v["treble"])
	_fx["bass_cut"].cutoff_hz = v["bass_cut"]
	_fx["dull"].cutoff_hz = v["dull"]

func _switch(bus, on: bool):
	for i in range(AudioServer.get_bus_effect_count(bus)):
		if _fx.values().has(AudioServer.get_bus_effect(bus, i)):
			AudioServer.set_bus_effect_enabled(bus, i, on)
