extends RefCounted
# The music follows the fight (Thomas, 2026-12-22). No new tracks: the battle track that plays is mixed live.
#   calm   held back a little, so there is room to grow
#   build  each card of a chain (three or more in a round, src/engine/heroics.gd) opens it up and lifts it
#   low    your Nexus is nearly gone: the bass falls away and it sounds thin and far off
#   win    your attack can finish the enemy, or its Nexus is nearly gone: full, bright and loud
# read() and mood() are pure (tests/suites/game_drama.gd). mix() moves four effects on the music's own bus
# (MusicPlayer.DUCK_BUS; its volume belongs to MusicPlayer.duck, so the two never fight). It reads only what both
# players can see.
const Drama = preload("res://src/ui/drama/drama.gd")
const GLIDE = 1.1        # seconds from one mood to the next
const CHAIN_FROM = 2     # cards played this round from which the music starts to build
const CHAIN_FULL = 6
const FOE_LOW = 0.2      # this part of the enemy Nexus or less left: the end is near

# mood -> gain (dB), treble (dB on the high shelf), bass_cut (Hz: everything under it goes), dull (Hz: over it goes)
const MIX = {
	"off": {"gain": 0.0, "treble": 0.0, "bass_cut": 10.0, "dull": 20000.0},
	"calm": {"gain": -2.0, "treble": -3.5, "bass_cut": 10.0, "dull": 9000.0},
	"build": {"gain": 1.5, "treble": 2.0, "bass_cut": 10.0, "dull": 20000.0},
	"low": {"gain": -3.0, "treble": 0.0, "bass_cut": 330.0, "dull": 5200.0},
	"win": {"gain": 2.5, "treble": 3.5, "bass_cut": 10.0, "dull": 20000.0},
}

# ---------- what the fight sounds like (pure) ----------

# Whether these attackers get through: the enemy blocks the strongest ones with every unit it has.
static func can_win(powers: Array, blockers: int, foe_nexus: int) -> bool:
	var p = powers.duplicate()
	p.sort()
	var sum = 0
	for i in range(p.size() - blockers):
		sum += int(p[i])
	return sum >= foe_nexus and foe_nexus > 0

# {"mood", "k"}: k is how far a build has come (0..1), 1 for the others. s: {over, nexus, max, foe, foe_max, chain, lethal}
static func mood(s: Dictionary) -> Dictionary:
	if s.get("over", false):
		return {"mood": "off", "k": 1.0}
	if s.get("lethal", false) or float(s["foe"]) <= float(s["foe_max"]) * FOE_LOW:
		return {"mood": "win", "k": 1.0}
	if float(s["nexus"]) <= max(4.0, float(s["max"]) * 0.22):
		return {"mood": "low", "k": 1.0}
	var n = int(s.get("chain", 0))
	if n >= CHAIN_FROM:
		return {"mood": "build", "k": clampf(float(n - CHAIN_FROM + 1) / (CHAIN_FULL - CHAIN_FROM + 1), 0.0, 1.0)}
	return {"mood": "calm", "k": 1.0}

# The numbers for a mood: a build runs from calm to its own.
static func numbers(m: Dictionary) -> Dictionary:
	var to = MIX[m["mood"]]
	if m["mood"] != "build":
		return to.duplicate()
	var out = {}
	for key in to:
		out[key] = lerpf(MIX["calm"][key], to[key], sqrt(m["k"]))
	return out

# What a battle looks like to it. game: Combat; me: your side.
static func read(game, me: int) -> Dictionary:
	var p = game.players[me]
	var f = game.players[1 - me]
	var powers = []
	if p.get("attack_token", false) and game.phase == "main":
		for u in p["board"]:
			powers.append(max(0, int(game.power_of(u))))
	return {"over": game.phase == "over", "nexus": int(p["nexus"]), "max": int(p.get("max_nexus", p["nexus"])),
		"foe": int(f["nexus"]), "foe_max": int(f.get("max_nexus", f["nexus"])),
		"chain": int(p["counters"].get("cards_played_round", 0)), "lethal": can_win(powers, f["board"].size(), int(f["nexus"]))}

# ---------- the mixing desk ----------
var now = {"mood": "off", "k": 1.0}   # what it glides to (tests and tools read it)
var _at = MIX["off"].duplicate()
var _fx = {}
var _tween = null

# player: MusicPlayer. A mood it already has changes nothing, so every redraw may ask.
func mix(player, m: Dictionary, glide := GLIDE):
	if not Drama.on():
		m = {"mood": "off", "k": 1.0}
	if m["mood"] == now["mood"] and is_equal_approx(float(m["k"]), float(now["k"])):
		return
	now = m
	var bus = AudioServer.get_bus_index(player.DUCK_BUS)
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
	var from = _at.duplicate()
	var to = numbers(m)
	_tween = player.create_tween().set_ignore_time_scale(true)
	_tween.tween_method(func(k):
		for key in to:   # frequencies glide by ear: evenly in octaves
			_at[key] = exp(lerpf(log(from[key]), log(to[key]), k)) if key in ["bass_cut", "dull"] else lerpf(from[key], to[key], k)
		_set_all(_at), 0.0, 1.0, glide).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if m["mood"] == "off":
		_tween.tween_callback(func(): _switch(bus, false))   # menus play the track as it is, at no cost

func _set_all(v: Dictionary):
	_fx["gain"].volume_db = v["gain"]
	_fx["treble"].gain = db_to_linear(v["treble"])
	_fx["bass_cut"].cutoff_hz = v["bass_cut"]
	_fx["dull"].cutoff_hz = v["dull"]

func _switch(bus, on: bool):
	for i in range(AudioServer.get_bus_effect_count(bus)):
		if _fx.values().has(AudioServer.get_bus_effect(bus, i)):
			AudioServer.set_bus_effect_enabled(bus, i, on)
