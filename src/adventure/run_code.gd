extends RefCounted
# Shareable run codes (2026-12-10, Thomas): a short code such as "4M2K-QX7A-..." that starts the exact same run for
# someone else, on PC or phone. A run is decided by its adventure (or game mode), champion, seed, partner, curses,
# prestige tier and rule season; the code carries those. Everything else in a run is rolled from the seed (map
# foes, offers, shops, events, every battle's shuffle), so the same choices give the same run. The player's own
# level, stars, relics, pet and treasure come with them, and the code also notes the settings that change numbers
# (power preset, offer style, AI, Girlfriend mode) and the content it was made with, so the preview can say when
# those differ.
#
# Layout (bytes, big-endian), then Crockford base32 in groups of four:
#   0      version (3 bits) | kind (1 bit: 0 adventure, 1 mode) | prestige tier (3 bits) | partner (1 bit)
#   1-3    adventure or mode id  (first 3 bytes of the id's MD5)
#   4-6    champion id           (same)
#   7-10   run seed (31 bits)
#   11     season (4 bits: 0 none, else index + 1 in assets/seasons/seasons.json) | curse count (4 bits)
#   12     preset (4 bits: 0 classic, 1 custom, 2 + index of PowerDials.presets) | offer style (2 bits) | Girlfriend mode (1 bit) | story events (1 bit)
#   13     one byte of the MD5 of the other battle settings (setup_of "rest")
#   14     one byte of the MD5 of the loaded content (CardDB.content_key)
#   15     run switches since version 2 (FLAGS below: one bit each; a version 1 code has no such byte and reads as all off)
#   16     more run switches, only in a version 3 code (MORE below), written when one of them is on
#   then   partner id (3 bytes) when the partner bit is set, then each curse id (3 bytes)
#   last   check byte: first byte of the MD5 of everything before it
# Ids are found again by hashing every loaded id of that kind, so a code is short and needs no lookup table.
const Seasons = preload("res://src/adventure/seasons.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

const VERSION = 3   # the newest layout read; a run without MORE switches is still written as version 2
# Byte 15: run features that are rolled from the run seed and can be turned off in Settings. A new one takes the next
# free bit and its key goes in for_run, lines and main's start.
const FLAGS = {"hunter": 1, "portents": 2, "giants": 4, "rival": 8, "living_ground": 16, "missions": 32, "day_night": 64, "wild_monsters": 128}   # the byte is full
const MORE = {"short": 1, "boss_choice": 2, "pair": 4}   # byte 16: the quick length (src/adventure/short_road.gd), two final bosses (boss_choice.gd), two whole champions (pair_run.gd; a code with a partner and without it is an older, lighter duo)
const ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const OFFERS = ["wild", "mixed", "focused"]
# Game modes whose run is decided by the run seed alone. Daily, weekly and monthly maps already match for everyone
# on that day; the ladder, worlds and the Nightmare of the week follow the calendar and the player's own record.
const MODE_KINDS = ["random", "boss_rush", "endless", "draft", "double", "trial", "heist"]

# ---------- what a run is ----------
# Whether a run (AdventureRun.state) can be shared: normal adventures (Journey legs too) and seed-only game modes.
static func shareable(db, state) -> bool:
	if typeof(state) != TYPE_DICTIONARY or state.has("guided") or not db.champions.has(str(state.get("champion_id", ""))):
		return false
	var mode_id = str(state.get("mode_id", ""))
	if mode_id != "":
		return mode_ok(db, mode_id)
	return not state.has("generated") and db.adventures.has(str(state.get("adventure", "")))

static func mode_ok(db, mode_id) -> bool:
	var m = db.modes.get(mode_id, {})
	return not m.is_empty() and MODE_KINDS.has(str(m.get("kind", ""))) and str(m.get("seed", "")) == ""

# The settings that change a run's numbers: {"preset", "offers", "girlfriend", "rest"} (rest is hashed).
static func setup_of(db, settings) -> Dictionary:
	var s = settings if typeof(settings) == TYPE_DICTIONARY else {}
	var choice = PowerDials.choice(db, s)
	return {"preset": str(choice.get("preset", "")), "offers": str(SettingsModel.value(s, "power_offers")),
		"girlfriend": bool(SettingsModel.value(s, "girlfriend_mode")),
		"rest": JSON.stringify({"choice": choice, "ai": str(s.get("ai_difficulty", "")), "strength": str(SettingsModel.value(s, "enemy_strength")),
			"fantasy": str(s.get("power_fantasy", ""))})}

# The code of a run that just started ("" when it can't be shared).
static func for_run(db, state, setup) -> String:
	if not shareable(db, state):
		return ""
	var mode_id = str(state.get("mode_id", ""))
	var partner = str(state.get("second_champion", ""))
	if partner == "" and typeof(state.get("mode_opts")) == TYPE_DICTIONARY:
		partner = str(state["mode_opts"].get("second", ""))
	return make(db, {"kind": "mode" if mode_id != "" else "adventure", "id": mode_id if mode_id != "" else str(state["adventure"]),
		"champion": str(state["champion_id"]), "seed": int(state.get("seed", 0)), "second": partner,
		"curses": Ascent.code_curses(db, state), "prestige": int(state.get("prestige", 0)),
		"season": season_index(state.get("season", {})), "setup": setup, "content": str(db.content_key),
		"stories": bool(state.get("stories", false)), "portents": bool(state.get("portents", false)),
		"hunter": bool(state.get("hunt", false)), "rival": bool(state.get("race", false)), "giants": bool(state.get("giants", false)),
		"living_ground": bool(state.get("living_ground", false)), "missions": bool(state.get("missions", false)),
		"day_night": bool(state.get("day_night", false)), "wild_monsters": bool(state.get("wild_monsters", false)),
		"short": state.has("short"), "boss_choice": state.has("boss_choice"), "pair": bool(state.get("pair", false))})

# 0 for no season, else its place in the season list + 1.
static func season_index(season) -> int:
	if typeof(season) != TYPE_DICTIONARY or season.is_empty():
		return 0
	var list = Seasons.data().get("seasons", [])
	for i in range(list.size()):
		if str(list[i].get("id", "")) == str(season.get("id", "")):
			return i + 1
	return 0

# ---------- writing ----------
static func make(db, f: Dictionary) -> String:
	var curses = f.get("curses", [])
	var second = str(f.get("second", ""))
	var setup = f.get("setup", {})
	var b = PackedByteArray()
	var more = 0
	for key in MORE:
		if f.get(key, false):
			more |= int(MORE[key])
	b.append(((3 if more > 0 else 2) << 5) | ((1 if f.get("kind", "") == "mode" else 0) << 4) | ((clamp(int(f.get("prestige", 0)), 0, 7)) << 1) | (1 if second != "" else 0))
	b.append_array(id_bytes(str(f.get("id", ""))))
	b.append_array(id_bytes(str(f.get("champion", ""))))
	var seed_value = int(f.get("seed", 0)) & 0x7fffffff
	for shift in [24, 16, 8, 0]:
		b.append((seed_value >> shift) & 0xff)
	b.append((clamp(int(f.get("season", 0)), 0, 15) << 4) | min(curses.size(), 15))
	b.append(setup_byte(db, setup) | (1 if f.get("stories", false) else 0))   # story events (src/adventure/stories.gd) deal from the seed too
	b.append(str(setup.get("rest", "")).md5_buffer()[0])
	b.append(str(f.get("content", "")).md5_buffer()[0])
	var flags = 0
	for key in FLAGS:
		if f.get(key, false):
			flags |= int(FLAGS[key])
	b.append(flags)
	if more > 0:
		b.append(more)
	if second != "":
		b.append_array(id_bytes(second))
	for c in curses.slice(0, 15):
		b.append_array(id_bytes(str(c)))
	b.append(b.hex_encode().md5_buffer()[0])
	return pretty(encode32(b))

static func id_bytes(id: String) -> PackedByteArray:
	return id.md5_buffer().slice(0, 3)

# Byte 12: preset code, offer style, Girlfriend mode.
static func setup_byte(db, setup) -> int:
	return (preset_code(db, str(setup.get("preset", ""))) << 4) | (max(0, OFFERS.find(str(setup.get("offers", "mixed")))) << 2) | ((1 if setup.get("girlfriend", false) else 0) << 1)

static func preset_code(db, preset) -> int:
	if preset == PowerDials.CLASSIC:
		return 0
	var list = PowerDials.presets(db)
	for i in range(list.size()):
		if str(list[i]["id"]) == preset:
			return min(2 + i, 15)
	return 1   # custom

# ---------- reading ----------
# Undoes pretty(): upper case, no spaces or dashes, the letters people confuse read as the digits they look like.
static func normalize(text) -> String:
	var t = str(text).strip_edges().to_upper()
	var out = ""
	for ch in t:
		match ch:
			"O":
				out += "0"
			"I", "L":
				out += "1"
			" ", "-", "_", "\t", "\n", "\r":
				pass
			_:
				out += ch
	return out

static func pretty(code: String) -> String:
	var parts = []
	for i in range(0, code.length(), 4):
		parts.append(code.substr(i, 4))
	return "-".join(PackedStringArray(parts))

static func encode32(bytes: PackedByteArray) -> String:
	var out = ""
	var acc = 0
	var bits = 0
	for x in bytes:
		acc = ((acc << 8) | x) & 0xffff
		bits += 8
		while bits >= 5:
			bits -= 5
			out += ALPHABET[(acc >> bits) & 31]
	if bits > 0:
		out += ALPHABET[(acc << (5 - bits)) & 31]
	return out

# The bytes of a code, or null when it has a letter that is not in the alphabet.
static func decode32(text: String) -> Variant:
	var out = PackedByteArray()
	var acc = 0
	var bits = 0
	for ch in text:
		var v = ALPHABET.find(ch)
		if v < 0:
			return null
		acc = ((acc << 5) | v) & 0xffff
		bits += 5
		if bits >= 8:
			bits -= 8
			out.append((acc >> bits) & 0xff)
	return out

# Reads a code into raw fields (hashes, not ids): {"error": ""} on a bad code.
static func parse(text) -> Dictionary:
	var t = normalize(text)
	if t.is_empty():
		return {"error": "Type or paste a run code."}
	var b = decode32(t)
	if b == null:
		return {"error": "That is not a run code: it has letters run codes never use."}
	if b.size() < 16:
		return {"error": "That code is too short. Check that you copied all of it."}
	var version = b[0] >> 5
	if version < 1 or version > VERSION:
		return {"error": "That code comes from a newer version of the game." if version > VERSION else "That is not a run code."}
	var has_partner = (b[0] & 1) == 1
	var curse_count = b[11] & 15
	var head = 14 + version   # where the ids after the fixed bytes start
	var size = head + 1 + (3 if has_partner else 0) + 3 * curse_count
	if b.size() < size:
		return {"error": "That code is too short. Check that you copied all of it."}
	var body = b.slice(0, size - 1)
	if b[size - 1] != body.hex_encode().md5_buffer()[0] or t.length() > int(ceil(size * 8 / 5.0)):
		return {"error": "That code has a typing mistake. Check it letter by letter."}
	var at = head
	var partner = PackedByteArray()
	if has_partner:
		partner = b.slice(at, at + 3)
		at += 3
	var curses = []
	for i in range(curse_count):
		curses.append(b.slice(at, at + 3))
		at += 3
	var out = {"error": "", "kind": "mode" if ((b[0] >> 4) & 1) == 1 else "adventure", "prestige": (b[0] >> 1) & 7,
		"id": b.slice(1, 4), "champion": b.slice(4, 7), "partner": partner, "curses": curses,
		"seed": (b[7] << 24) | (b[8] << 16) | (b[9] << 8) | b[10], "season": b[11] >> 4,
		"setup_byte": b[12] & 0xfe, "stories": (b[12] & 1) == 1, "rest": b[13], "content": b[14], "code": pretty(t.substr(0, int(ceil(size * 8 / 5.0))))}
	for key in FLAGS:
		out[key] = version > 1 and (b[15] & int(FLAGS[key])) != 0
	for key in MORE:
		out[key] = version > 2 and (b[16] & int(MORE[key])) != 0
	return out

# A parsed code turned into loaded ids: {"error": "", "kind", "id", "champion", "second", "curses", "prestige", "seed",
# "season" (the season Dictionary a run carries, or {}), "setup_byte", "rest", "content", "code"}.
static func read(db, text) -> Dictionary:
	var p = parse(text)
	if p["error"] != "":
		return p
	var missing = "This code needs content you don't have: a champion, adventure or mode from a content pack that is off or not installed."
	var id = _find(db.modes.keys() if p["kind"] == "mode" else db.adventures.keys(), p["id"])
	var champ = _find(db.champions.keys(), p["champion"])
	if id == "" or champ == "":
		return {"error": missing}
	if p["kind"] == "mode" and not mode_ok(db, id):
		return {"error": "Runs of that game mode can't be shared."}
	var out = p.duplicate()
	out["id"] = id
	out["champion"] = champ
	out["second"] = ""
	if not p["partner"].is_empty():
		out["second"] = _find(db.champions.keys(), p["partner"])
		if out["second"] == "":
			return {"error": missing}
	out["curses"] = []
	for c in p["curses"]:
		var cid = _find(db.curses.keys(), c)
		if cid == "":
			return {"error": missing}
		out["curses"].append(cid)
	out["season"] = Seasons.at(db, p["season"] - 1) if p["season"] > 0 else {}
	out.erase("partner")
	return out

static func _find(ids, want: PackedByteArray) -> String:
	var hit = ""
	for id in ids:
		if id_bytes(str(id)) == want:
			if hit != "":
				return ""   # two loaded ids share the hash: refuse rather than guess
			hit = str(id)
	return hit

# ---------- showing ----------
# What a code starts, as lines for the preview, and notes where the player's game differs from the sharer's.
static func lines(db, info, mine_setup) -> Array:
	var out = []
	if info.get("kind", "") == "mode":
		out.append("Game mode: " + str(db.modes[info["id"]].get("name", info["id"])))
	else:
		var a = db.adventures[info["id"]]
		var stars = int(a.get("difficulty", 0))
		out.append("Adventure: %s%s" % [a.get("name", info["id"]), ("  (%d star%s)" % [stars, "" if stars == 1 else "s"]) if stars > 0 else ""])
	if info.get("short", false):
		out.append("Length: quick")
	out.append("Champion: " + str(db.champions[info["champion"]].get("name", info["champion"])))
	if info.get("second", "") != "":
		out.append(("With: " if info.get("pair", false) else "Partner: ") + str(db.champions[info["second"]].get("name", info["second"])))
	var parts = Ascent.split(db, info.get("curses", []))
	if int(parts[0]) > 0 and info.get("kind", "") != "mode":
		out.append("Ascent %d" % int(parts[0]))
	if not parts[1].is_empty():
		out.append("Curses: " + ", ".join(PackedStringArray(parts[1].map(func(c): return str(db.curses[c].get("name", c))))))
	if int(info.get("prestige", 0)) > 0:
		out.append("Prestige tier %d" % int(info["prestige"]))
	if not info.get("season", {}).is_empty():
		out.append("Season: " + str(info["season"].get("name", "")))
	if info.get("stories", false):
		out.append("Story events: on")
	if info.get("portents", false):
		out.append("Portents: on")
	if info.get("living_ground", false):
		out.append("Living battlefields: on")
	if info.get("day_night", false):
		out.append("Day and night: on")
	if info.get("wild_monsters", false):
		out.append("Wild monsters: on")
	if info.get("hunter", false):
		out.append("The Hunter: on")
	if info.get("giants", false):
		out.append("Giant bosses: on")
	if info.get("rival", false):
		out.append("Road rivals: on")
	if info.get("missions", false):
		out.append("Battles with a mission: on")
	if info.get("boss_choice", false):
		out.append("Two final bosses: on")
	out.append("Played on: " + setup_name(db, int(info.get("setup_byte", 0))))
	return out

static func setup_name(db, byte) -> String:
	var code = byte >> 4
	var preset = "the classic power settings" if code == 0 else ("custom power settings" if code == 1 else "")
	if code >= 2:
		var list = PowerDials.presets(db)
		preset = str(list[code - 2].get("name", "")) if code - 2 < list.size() else "a power preset you don't have"
	var offers = ["more random", "balanced", "more focused"][clamp((byte >> 2) & 3, 0, 2)]
	return "%s, %s power offers%s" % [preset, offers, ", Girlfriend mode" if ((byte >> 1) & 1) == 1 else ""]

# Notes for things that make the run play out differently here ([] when nothing does).
static func warnings(db, info, mine_setup) -> Array:
	var out = []
	if int(info.get("setup_byte", 0)) != setup_byte(db, mine_setup) or int(info.get("rest", 0)) != str(mine_setup.get("rest", "")).md5_buffer()[0]:
		out.append("Your power, offer or AI settings differ from theirs, so offers and battle numbers may differ.")
	if int(info.get("content", 0)) != str(db.content_key).md5_buffer()[0]:
		out.append("It was made with another game version or other content packs, so parts of the run may differ.")
	return out
