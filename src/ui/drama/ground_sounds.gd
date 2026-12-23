extends RefCounted
# Sounds of the road and of the menus' weight, made in code (journey.gd, menu_weight.gd):
#   step_<ground>  one footstep there       air_<ground>  a breath of that land as you set out
#   latch          a relic locking home     ring          a star struck (played higher for every star you own)
#   leaf           a heavy page turning
# Sound (src/ui/sound.gd) builds each once on a worker thread and keeps it. Quiet on purpose: they play often.
const RATE = 22050
const GROUNDS = ["snow", "grass", "stone", "sand", "wet", "metal", "magic", "wood"]
const OTHERS = ["latch", "ring", "leaf"]

static func has(name) -> bool:
	return OTHERS.has(name) or (str(name).get_slice("_", 0) in ["step", "air"] and GROUNDS.has(str(name).get_slice("_", 1)))

static func bytes(name) -> PackedByteArray:
	var data = samples(name)
	var out = PackedByteArray()
	out.resize(data.size() * 2)
	for i in range(data.size()):
		out.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	return out

static func samples(name: String) -> PackedFloat32Array:
	var n = Hiss.new(hash(name))
	match name:
		"step_snow":     # a crunch: grains breaking one after another
			return _clip(0.17, func(t): return n.band(0.5, 0.16) * (0.35 + 0.65 * n.grain(0.05)) * _hit(t, 0.012, 15.0) * 1.5)
		"step_grass":    # blades brushed aside
			return _clip(0.16, func(t): return n.band(0.75, 0.35) * _hit(t, 0.03, 17.0) * 0.5 + sin(TAU * 105.0 * t) * exp(-t * 45.0) * 0.2)
		"step_stone":    # a boot heel on flagstones
			return _clip(0.14, func(t): return sin(TAU * (170.0 - 260.0 * t) * t) * exp(-t * 42.0) * 0.5 + n.band(0.6, 0.2) * exp(-t * 90.0) * 0.6 + n.band(0.4, 0.1) * exp(-t * 28.0) * 0.12)
		"step_sand":     # a soft hiss that gives way
			return _clip(0.22, func(t): return n.band(0.55, 0.12) * _hit(t, 0.05, 13.0) * 0.75)
		"step_wet":      # a splash with a drop after it
			return _clip(0.24, func(t): return n.band(0.42, 0.08) * _hit(t, 0.014, 17.0) * 0.8 + sin(TAU * (420.0 + 2600.0 * max(0.0, t - 0.07)) * t) * _hit(max(0.0, t - 0.07), 0.01, 30.0) * float(t > 0.07) * 0.16)
		"step_metal":    # an iron walkway
			return _clip(0.26, func(t): return (sin(TAU * 640.0 * t) * 0.14 + sin(TAU * 1510.0 * t) * 0.08 + sin(TAU * 2470.0 * t) * 0.04) * exp(-t * 20.0) + n.band(0.6, 0.2) * exp(-t * 95.0) * 0.4 + sin(TAU * 130.0 * t) * exp(-t * 34.0) * 0.28)
		"step_magic":    # the ground answers with a small bell
			return _clip(0.4, func(t): return (sin(TAU * 1174.7 * t) * 0.09 + sin(TAU * 1760.0 * t) * 0.05) * _hit(t, 0.006, 9.0) + sin(TAU * 150.0 * t) * exp(-t * 40.0) * 0.24)
		"step_wood":     # hollow boards
			return _clip(0.17, func(t): return (sin(TAU * 235.0 * t) * 0.34 + sin(TAU * 410.0 * t) * 0.16) * exp(-t * 32.0) + n.band(0.5, 0.15) * exp(-t * 100.0) * 0.35)
		"air_snow":      # wind with a thin whistle in it
			return _clip(1.7, func(t): return (n.band(0.09, 0.02) * 1.5 + n.band(0.3, 0.24) * 0.5 * (0.6 + 0.4 * sin(TAU * 1.3 * t))) * _swell(t, 1.7) * 0.6)
		"air_grass":     # leaves stirring, twice
			return _clip(1.7, func(t): return n.band(0.6, 0.25) * _swell(t, 1.7) * (0.35 + 0.65 * pow(sin(TAU * 1.1 * t), 2.0)) * 0.24)
		"air_stone":     # a low breath out of old halls
			return _clip(1.7, func(t): return (n.band(0.05, 0.01) * 2.2 + sin(TAU * 82.0 * t + 1.5 * sin(TAU * 0.7 * t)) * 0.07) * _swell(t, 1.7) * 0.7)
		"air_sand":      # a long hiss that passes from one side to the other
			return _clip(1.7, func(t): return n.band(0.25 + 0.2 * sin(PI * t / 1.7), 0.08) * _swell(t, 1.7) * 0.42)
		"air_wet":       # a wave drawing in and running out
			return _clip(1.9, func(t): return n.band(0.1 + 0.28 * _swell(t, 1.9), 0.02) * _swell(t, 1.9) * 0.6)
		"air_metal":     # the works far off: a hum and one distant clank
			return _clip(1.7, func(t): return (sin(TAU * 110.0 * t) + 0.5 * sin(TAU * 165.4 * t)) * _swell(t, 1.7) * 0.08 + (sin(TAU * 523.0 * t) + 0.6 * sin(TAU * 1307.0 * t)) * _hit(max(0.0, t - 0.6), 0.004, 6.0) * float(t > 0.6) * 0.045 + n.band(0.08, 0.02) * _swell(t, 1.7) * 0.5)
		"air_magic":     # a shimmer that opens and closes
			return _clip(1.8, func(t): return (sin(TAU * 587.3 * t) * 0.05 + sin(TAU * 880.0 * t + sin(TAU * 5.0 * t) * 0.6) * 0.04 + sin(TAU * 1318.5 * t) * 0.025 * (0.5 + 0.5 * sin(TAU * 7.0 * t))) * _swell(t, 1.8))
		"air_wood":      # boards creaking and a barrel organ's last note
			return _clip(1.6, func(t): return (absf(fmod(t * 330.0, 1.0) - 0.5) - 0.25) * _swell(t, 1.6) * 0.12 * (0.7 + 0.3 * sin(TAU * 6.0 * t)) + n.band(0.2, 0.12) * n.grain(0.012) * _swell(t, 1.6) * 0.8)
		"latch":         # two clicks and the weight behind them
			return _clip(0.4, func(t):
				var u = max(0.0, t - 0.075)
				var a = (sin(TAU * 720.0 * t) * 0.16 + sin(TAU * 1930.0 * t) * 0.08) * exp(-t * 60.0) + n.band(0.7, 0.3) * exp(-t * 150.0) * 0.5
				var b = (sin(TAU * 122.0 * u) * 0.55 + sin(TAU * 940.0 * u) * 0.12 + sin(TAU * 2210.0 * u) * 0.06) * exp(-u * 19.0) + n.band(0.7, 0.3) * exp(-u * 110.0) * 0.6
				return a + b * float(t >= 0.075))
		"ring":          # a struck star: one clear bell that beats against itself as it fades
			return _clip(2.0, func(t): return (sin(TAU * 659.26 * t) * 0.17 + sin(TAU * 661.4 * t) * 0.12 + sin(TAU * 1820.0 * t) * 0.05 * exp(-t * 3.0) + sin(TAU * 3560.0 * t) * 0.03 * exp(-t * 7.0)) * min(1.0, t * 500.0) * exp(-t * 2.1))
		"leaf":          # a thick page lifted, turned and laid down
			return _clip(0.42, func(t): return n.band(0.62, 0.22) * (sin(PI * clampf(t / 0.3, 0.0, 1.0)) * 0.24 * (0.5 + 0.5 * n.grain(0.02)) + exp(-pow((t - 0.31) * 45.0, 2.0)) * 0.5) + sin(TAU * 120.0 * t) * exp(-pow((t - 0.32) * 30.0, 2.0)) * 0.22)
	return PackedFloat32Array()

static func _clip(seconds: float, f: Callable) -> PackedFloat32Array:
	var n = int(seconds * RATE)
	var out = PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		out[i] = f.call(float(i) / RATE)
	return out

# Up in `rise` seconds, then dying away.
static func _hit(t: float, rise: float, fall: float) -> float:
	return minf(1.0, t / rise) * exp(-maxf(0.0, t - rise) * fall)

static func _swell(t: float, whole: float) -> float:
	return pow(sin(PI * clampf(t / whole, 0.0, 1.0)), 2.0)

# White noise through two one-pole filters: what is below `high` and above `low` (0..1, parts of the filters' reach).
class Hiss extends RefCounted:
	var rng = RandomNumberGenerator.new()
	var _bands = {}
	var _grain = 0.0
	func _init(from: int):
		rng.seed = from
	func band(high: float, low: float) -> float:
		var s = _bands.get_or_add(low, [0.0, 0.0])   # (a clip's bands differ in their lower edge)
		var x = rng.randf_range(-1.0, 1.0)
		s[0] += (x - s[0]) * high
		s[1] += (s[0] - s[1]) * low
		return s[0] - s[1]
	# Little bursts: jumps to 1 now and then (chance a sample) and falls away.
	func grain(chance: float) -> float:
		_grain = 1.0 if rng.randf() < chance * 0.2 else _grain * 0.985
		return _grain
