extends RefCounted
# A small synthesiser for sounds described by data (assets/sfx/sound_map.json, built by tools/sfx/sound_map.py):
# every keyword's own sound, each region's or set's accent on card plays, and each champion's signature sting.
# Nothing here is a file, so none of it adds to the download. Pure (no nodes): tests render recipes headless.
#
# A recipe is a Dictionary:
#   "v": voice (VOICES), "root": MIDI note of the first note, "notes": semitone steps from the root (one per note),
#   "gap": seconds between notes, "len": seconds each note rings, "gain": peak level (default 0.45),
#   "layers": [recipe, ...] mixed together instead (each may set "at": seconds it starts).
# Noise comes from a generator seeded by the recipe, so a recipe always sounds the same.

const RATE = 22050
const MAX_SECONDS = 2.4
# Each voice is an instrument made from sine waves and filtered noise.
const VOICES = ["bell", "glass", "chime", "pluck", "metal", "blade", "drum", "thunder", "wood", "brass", "reed", "synth",
	"zap", "whoosh", "growl", "bubble", "crackle", "ice", "choir", "dark", "drain", "coin", "drip",
	# little animal voices for the pets (src/progression/pets.gd), 2026-12-08
	"chirp", "squeak", "mew", "yip", "purr", "croak", "coo", "trill", "honk", "beep"]

static func hz(midi) -> float:
	return 440.0 * pow(2.0, (float(midi) - 69.0) / 12.0)

# Length of a recipe in seconds.
static func duration(r: Dictionary) -> float:
	if r.has("layers"):
		var most = 0.0
		for l in r["layers"]:
			most = max(most, float(l.get("at", 0.0)) + duration(l))
		return min(most, MAX_SECONDS)
	var n = max(1, r.get("notes", [0]).size())
	return min(float(r.get("gap", 0.1)) * (n - 1) + float(r.get("len", 0.5)), MAX_SECONDS)

# The samples of a recipe, peak-levelled to its gain (mono, RATE per second).
static func render(r: Dictionary) -> PackedFloat32Array:
	var out = PackedFloat32Array()
	out.resize(int(duration(r) * RATE) + 1)
	_mix(r, out, 0)
	var peak = 0.0
	for v in out:
		peak = max(peak, abs(v))
	if peak > 0.0001:
		var k = float(r.get("gain", 0.45)) / peak
		for i in range(out.size()):
			out[i] *= k
	return out

static func _mix(r: Dictionary, out: PackedFloat32Array, offset: int):
	if r.has("layers"):
		for l in r["layers"]:
			var part = PackedFloat32Array()
			part.resize(int(duration(l) * RATE) + 1)
			_mix(l, part, 0)
			var peak = 0.0
			for v in part:
				peak = max(peak, abs(v))
			var k = float(l.get("gain", 0.45)) / peak if peak > 0.0001 else 0.0
			var start = offset + int(float(l.get("at", 0.0)) * RATE)
			for i in range(part.size()):
				if start + i < out.size():
					out[start + i] += part[i] * k
		return
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(JSON.stringify(r))
	var notes = r.get("notes", [0])
	var root = float(r.get("root", 69))
	var gap = float(r.get("gap", 0.1))
	var seconds = float(r.get("len", 0.5))
	var voice = str(r.get("v", "bell"))
	for k in range(notes.size()):
		var note = _note(voice, hz(root + float(notes[k])), seconds, rng)
		# later notes of a run a touch softer, so the run reads as one gesture
		var level = 1.0 - 0.12 * min(k, 3)
		var start = offset + int(k * gap * RATE)
		for i in range(note.size()):
			if start + i < out.size():
				out[start + i] += note[i] * level

# One note of a voice at frequency f.
static func _note(voice: String, f: float, seconds: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var n = int(seconds * RATE)
	var o = PackedFloat32Array()
	o.resize(n)
	var lp = 0.0
	match voice:
		"bell":
			for i in n:
				var t = float(i) / RATE
				o[i] = (sin(TAU * f * t) * 0.32 + sin(TAU * f * 2.76 * t) * 0.09 + sin(TAU * f * 5.4 * t) * 0.03) * exp(-t * 4.0) * min(1.0, t * 300.0)
		"glass":
			for i in n:
				var t = float(i) / RATE
				o[i] = (sin(TAU * f * t) * 0.3 + sin(TAU * f * 2.0 * t) * 0.1 + sin(TAU * f * 3.01 * t) * 0.06) * exp(-t * 7.0) * (0.85 + 0.15 * sin(TAU * 21.0 * t)) * min(1.0, t * 900.0)
		"chime":
			for i in n:
				var t = float(i) / RATE
				o[i] = (sin(TAU * f * t) * 0.35 + sin(TAU * f * 2.0 * t) * 0.08) * exp(-t * 3.0) * min(1.0, t * 200.0)
		"pluck":
			for i in n:
				var t = float(i) / RATE
				var s = 0.0
				for h in range(1, 7):
					s += sin(TAU * f * h * t) / h * exp(-t * (3.0 + h * 2.5))
				o[i] = s * 0.35 * min(1.0, t * 1500.0)
		"metal":
			for i in n:
				var t = float(i) / RATE
				o[i] = (sin(TAU * f * t) * 0.3 + sin(TAU * f * 2.71 * t) * 0.18 + sin(TAU * f * 4.53 * t) * 0.1 + sin(TAU * f * 6.2 * t) * 0.05) * exp(-t * 9.0) + rng.randf_range(-1, 1) * exp(-t * 120.0) * 0.25
		"blade":
			for i in n:
				var t = float(i) / RATE
				var swish = rng.randf_range(-1, 1) * sin(PI * min(1.0, t / 0.09)) * 0.25 * float(t < 0.09)
				o[i] = swish + (sin(TAU * f * t) * 0.16 + sin(TAU * f * 1.49 * t) * 0.08) * exp(-max(0.0, t - 0.05) * 7.0) * float(t >= 0.05)
		"drum":
			for i in n:
				var t = float(i) / RATE
				var pf = f * (1.0 + exp(-t * 30.0))
				o[i] = sin(TAU * pf * t) * exp(-t * 12.0) * 0.8 + rng.randf_range(-1, 1) * exp(-t * 60.0) * 0.3
		"thunder":
			var a = 1.0 - exp(-TAU * max(60.0, f) / RATE)
			for i in n:
				var t = float(i) / RATE
				lp += a * (rng.randf_range(-1, 1) - lp)
				o[i] = lp * 3.0 * exp(-t * 3.0) * min(1.0, t * 40.0) * (0.7 + 0.3 * sin(TAU * 6.0 * t)) + sin(TAU * f * 0.5 * t) * exp(-t * 4.0) * 0.4
		"wood":
			for i in n:
				var t = float(i) / RATE
				o[i] = (sin(TAU * f * t) * 0.4 + sin(TAU * f * 2.4 * t) * 0.15) * exp(-t * 30.0) + rng.randf_range(-1, 1) * exp(-t * 300.0) * 0.15
		"brass":
			for i in n:
				var t = float(i) / RATE
				var vib = 1.0 + 0.004 * sin(TAU * 5.5 * t)
				var s = 0.0
				for h in range(1, 6):
					s += sin(TAU * f * h * vib * t) * (0.5 / h + 0.08)
				o[i] = s * 0.3 * min(1.0, t / 0.04) * exp(-t * 2.5)
		"reed":
			var a = 1.0 - exp(-TAU * f * 2.0 / RATE)
			for i in n:
				var t = float(i) / RATE
				lp += a * (rng.randf_range(-1, 1) - lp)
				o[i] = (sin(TAU * f * t) * 0.35 + sin(TAU * f * 2.0 * t) * 0.07 + lp * 0.1) * min(1.0, t / 0.06) * exp(-t * 3.0) * (1.0 + 0.03 * sin(TAU * 5.0 * t))
		"synth":
			for i in n:
				var t = float(i) / RATE
				var pf = f * (1.0 + 0.02 * exp(-t * 25.0))
				var s = sin(TAU * pf * t) + sin(TAU * pf * 3.0 * t) / 3.0 + sin(TAU * pf * 5.0 * t) / 5.0 + sin(TAU * pf * 7.0 * t) / 7.0
				o[i] = s * 0.25 * exp(-t * 6.0) * min(1.0, t * 800.0)
		"zap":
			var ph = 0.0
			for i in n:
				var t = float(i) / RATE
				ph += TAU * f * (1.0 + 2.0 * exp(-t * 25.0)) / RATE
				o[i] = (sin(ph) + 0.3 * sin(ph * 3.0)) * 0.35 * exp(-t * 10.0)
		"whoosh":
			var cut = 1.0 - exp(-TAU * f * 3.0 / RATE)
			for i in n:
				var t = float(i) / RATE
				lp += cut * (rng.randf_range(-1, 1) - lp)
				o[i] = lp * sin(PI * min(1.0, t / max(0.05, seconds))) * 1.6
		"growl":
			var g = f
			while g > 160.0:
				g *= 0.5
			for i in n:
				var t = float(i) / RATE
				o[i] = (sin(TAU * g * t) + 0.5 * sin(TAU * g * 1.5 * t) + 0.3 * sin(TAU * g * 2.0 * t)) * (0.55 + 0.45 * sin(TAU * 23.0 * t)) * min(1.0, t * 20.0) * exp(-t * 4.0) * 0.4 + rng.randf_range(-1, 1) * exp(-t * 6.0) * 0.08
		"bubble":
			for i in n:
				var t = float(i) / RATE
				var u = fmod(t, 0.09)
				o[i] = sin(TAU * f * (1.0 + u * 8.0) * u) * exp(-u * 40.0) * exp(-t * 4.0) * 0.4
		"crackle":
			for i in n:
				var t = float(i) / RATE
				var pop = rng.randf_range(-1, 1) * (0.7 if rng.randf() < 0.004 else 0.05)
				o[i] = pop * exp(-t * 3.0) + sin(TAU * f * t) * exp(-t * 6.0) * 0.18 * min(1.0, t * 300.0)
		"ice":
			for i in n:
				var t = float(i) / RATE
				var click = rng.randf_range(-1, 1) * (0.5 if rng.randf() < 0.01 else 0.04)
				o[i] = click * exp(-t * 6.0) + (sin(TAU * f * 2.0 * t) * 0.12 + sin(TAU * f * 3.0 * t) * 0.05) * exp(-t * 8.0)
		"choir":
			for i in n:
				var t = float(i) / RATE
				var s = sin(TAU * f * t) + sin(TAU * f * 1.004 * t) + sin(TAU * f * 0.996 * t) + 0.3 * sin(TAU * f * 2.0 * t)
				o[i] = s * 0.12 * min(1.0, t / 0.12) * exp(-t * 2.0)
		"dark":
			for i in n:
				var t = float(i) / RATE
				var pf = f * (1.0 - 0.03 * t)
				o[i] = (sin(TAU * pf * t) * 0.35 + sin(TAU * pf * 1.498 * t) * 0.2 + sin(TAU * pf * 0.5 * t) * 0.2) * min(1.0, t / 0.05) * exp(-t * 3.0) + rng.randf_range(-1, 1) * exp(-t * 5.0) * 0.05
		"drain":
			var ph = 0.0
			for i in n:
				var t = float(i) / RATE
				ph += TAU * f * (0.5 + 0.5 * min(1.0, t / max(0.05, seconds))) / RATE
				o[i] = sin(ph) * sin(PI * min(1.0, t / max(0.05, seconds))) * 0.35 + rng.randf_range(-1, 1) * sin(PI * min(1.0, t / max(0.05, seconds))) * 0.06
		"coin":
			for i in n:
				var t = float(i) / RATE
				var t2 = max(0.0, t - 0.06)
				o[i] = (sin(TAU * f * 4.0 * t) * 0.2 + sin(TAU * f * 6.0 * t) * 0.08) * exp(-t * 18.0) + (sin(TAU * f * 5.0 * t2) * 0.2) * exp(-t2 * 14.0) * float(t >= 0.06)
		"drip":
			for i in n:
				var t = float(i) / RATE
				o[i] = sin(TAU * f * (1.0 + min(t, 0.04) * 25.0) * t) * exp(-t * 25.0) * 0.45
		"chirp":   # a bird's quick rising call
			var ph = 0.0
			for i in n:
				var t = float(i) / RATE
				var u = min(1.0, t / max(0.02, seconds * 0.5))
				ph += TAU * f * (0.8 + 0.5 * u) / RATE
				o[i] = (sin(ph) + 0.25 * sin(ph * 2.0)) * 0.35 * exp(-t * 9.0) * min(1.0, t * 600.0)
		"squeak":   # a small rodent's whistle: up and back down
			var ph = 0.0
			for i in n:
				var t = float(i) / RATE
				var u = min(1.0, t / max(0.02, seconds))
				ph += TAU * f * (1.0 + 0.28 * sin(PI * u)) / RATE
				o[i] = (sin(ph) + 0.12 * sin(ph * 3.0)) * 0.35 * sin(PI * u) * min(1.0, t * 900.0)
		"mew":   # a kitten: rises, then falls, a little nasal
			var ph = 0.0
			for i in n:
				var t = float(i) / RATE
				var u = min(1.0, t / max(0.05, seconds))
				ph += TAU * f * (0.9 + 0.3 * sin(PI * min(1.0, u * 1.4)) - 0.12 * u) / RATE
				o[i] = (sin(ph) * 0.5 + sin(ph * 2.0) * 0.3 + sin(ph * 3.0) * 0.18 + sin(ph * 4.0) * 0.08) * 0.4 * sin(PI * u)
		"yip":   # a pup's yap: a sharp drop in pitch and a breath of noise
			var ph = 0.0
			for i in n:
				var t = float(i) / RATE
				ph += TAU * f * (1.0 + 0.6 * exp(-t * 30.0)) / RATE
				o[i] = (sin(ph) * 0.5 + sin(ph * 2.0) * 0.3 + sin(ph * 3.0) * 0.15) * 0.4 * exp(-t * 11.0) * min(1.0, t * 500.0) + rng.randf_range(-1, 1) * exp(-t * 50.0) * 0.12
		"purr":   # a soft rumble that rolls about twenty times a second
			var a = 1.0 - exp(-TAU * 180.0 / RATE)
			for i in n:
				var t = float(i) / RATE
				var u = min(1.0, t / max(0.05, seconds))
				lp += a * (rng.randf_range(-1, 1) - lp)
				o[i] = (lp * 2.0 + sin(TAU * 48.0 * t) * 0.3) * (0.5 + 0.5 * sin(TAU * 22.0 * t)) * sin(PI * u) * 0.5
		"croak":   # a frog: a buzzy run of little pulses
			for i in n:
				var t = float(i) / RATE
				var gate = 1.0 if fmod(t * 28.0, 1.0) < 0.45 else 0.15
				var s = sin(TAU * f * t) + 0.6 * sin(TAU * f * 2.0 * t) + 0.4 * sin(TAU * f * 3.0 * t)
				o[i] = s * gate * 0.3 * exp(-t * 4.0) * min(1.0, t * 200.0)
		"coo":   # a soft round hoot with a slow wobble (owls, lambs, clouds)
			for i in n:
				var t = float(i) / RATE
				var u = min(1.0, t / max(0.05, seconds))
				var vib = 1.0 + 0.012 * sin(TAU * 6.0 * t)
				o[i] = (sin(TAU * f * vib * t) * 0.45 + sin(TAU * f * 2.0 * vib * t) * 0.06) * sin(PI * u)
		"trill":   # an insect's or songbird's flutter between two notes
			var ph = 0.0
			for i in n:
				var t = float(i) / RATE
				var hi = 1.12 if fmod(t * 26.0, 1.0) < 0.5 else 1.0
				ph += TAU * f * hi / RATE
				o[i] = (sin(ph) + 0.2 * sin(ph * 2.0)) * 0.32 * exp(-t * 5.0) * min(1.0, t * 400.0)
		"honk":   # a duckling's or piglet's nasal honk
			for i in n:
				var t = float(i) / RATE
				var pf = f * (1.0 - 0.05 * min(1.0, t / max(0.05, seconds)))
				var s = 0.0
				for h in [1, 2, 3, 5, 7]:
					s += sin(TAU * pf * h * t) / (1.0 + h * 0.5)
				o[i] = s * 0.25 * min(1.0, t / 0.02) * exp(-t * 7.0)
		"beep":   # a little robot's square-ish bleep
			for i in n:
				var t = float(i) / RATE
				var s = sin(TAU * f * t) + sin(TAU * f * 3.0 * t) / 3.0 + sin(TAU * f * 5.0 * t) / 5.0
				o[i] = s * 0.3 * min(1.0, t * 800.0) * clamp((seconds - t) * 40.0, 0.0, 1.0)
		_:
			for i in n:
				var t = float(i) / RATE
				o[i] = sin(TAU * f * t) * exp(-t * 5.0) * 0.3
	return o

# A recipe made into 16-bit sample bytes (safe on a worker thread: no nodes, no resources).
static func render_bytes(r: Dictionary) -> PackedByteArray:
	var data = render(r)
	var bytes = PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in range(data.size()):
		bytes.encode_s16(i * 2, int(clamp(data[i], -1.0, 1.0) * 32000.0))
	return bytes

# A recipe made into a playable clip.
static func make(r: Dictionary) -> AudioStreamWAV:
	return wav_of(render_bytes(r))

static func wav_of(bytes: PackedByteArray) -> AudioStreamWAV:
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	return wav
