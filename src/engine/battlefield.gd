extends RefCounted
# Living battlefields (2026-12-22, Thomas): in some battles the table's ground is alive. It is split into three lanes
# (left, middle, right) with room for two attackers each, and a lane can burn, freeze or flood. Whoever fights there,
# attacker and blocker alike, fights on that ground; units that stay in the back row are never touched by it:
#   fire   both sides strike half again as hard there, and whoever is still standing after the fight burns for 1
#   ice    both sides strike at half strength there, and the ice breaks under the fight: the lane floods next round
#   flood  what is left of the attacker's strike after its blocker flows on to the Nexus
# The ground changes at every Round Start in the battlefield's own pattern (assets/battlefields/battlefields.json
# "rows", one letter a lane: "." bare, "f" fire, "i" ice, "w" flood), and the next round's ground is known in advance.
# Not the same as a Terrain (Raskol's landmarks), a Spot or Rug (a mark on one back-row place that gives the unit
# arriving there a keyword) or a Portent (one rule for the whole battle).
# Combat only knows what its config brings, "battlefield": {"id", "name", "text", "rows", "loop"} (kept with a saved
# battle); without it combat.field stays {} and nothing here runs. Which stops have one: src/adventure/living_ground.gd.
# combat.field = {"id", "name", "text", "rows", "loop", "lanes": [kind, kind, kind], "cracked": [round, round, round]}.
# An attacker says where it goes with "lane": 0..2 in its attack entry; one that doesn't takes the first lane with room.
const PATH = "res://assets/battlefields/battlefields.json"
const LANES = 3
const ROOM = 2   # attackers a lane holds (3 x 2 = a full board)
const KINDS = {".": "", "f": "fire", "i": "ice", "w": "flood"}
const NAMES = {"": "Bare ground", "fire": "Burning", "ice": "Frozen", "flood": "Flooded"}
const TEXTS = {"": "Nothing special happens here.",
	"fire": "Both sides strike half again as hard here. Whoever is left standing after the fight burns for 1.",
	"ice": "Both sides strike at half strength here. A fight breaks the ice: next round this lane is Flooded.",
	"flood": "Damage left over after the attacker's strike on its blocker flows on to the Nexus."}
const SHORT = {"": "", "fire": "Strikes +50%, then burn 1", "ice": "Strikes halved, ice breaks", "flood": "Extra damage hits the Nexus"}
const PLACES = ["left", "middle", "right"]
const BURN = 1

static var _data = []

static func all() -> Array:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d.get("battlefields", []) if typeof(d) == TYPE_DICTIONARY else []
	return _data

static func find(id: String) -> Dictionary:
	for b in all():
		if b["id"] == id:
			return b
	return {}

# What a battlefield's lanes do over its rounds: ["fire", "ice" ...], for the map's badge.
static func kinds(id: String) -> Array:
	return kinds_of(find(id).get("rows", []))

static func kinds_of(rows: Array) -> Array:
	var out = []
	for row in rows:
		for letter in str(row):
			var kind = KINDS.get(letter, "")
			if kind != "" and not out.has(kind):
				out.append(kind)
	return out

# What a battle's config carries for battlefield `id` ({} for one that is not there).
static func config(id: String) -> Dictionary:
	var b = find(id)
	return {} if b.is_empty() else {"id": id, "name": b["name"], "text": b["text"], "rows": b["rows"].duplicate(), "loop": int(b.get("loop", 0))}

# ---------- in a battle (called by Combat) ----------
static func setup(c, cfg):
	if typeof(cfg) != TYPE_DICTIONARY or typeof(cfg.get("rows")) != TYPE_ARRAY or cfg["rows"].is_empty():
		return
	c.field = cfg.duplicate(true)
	c.field["cracked"] = [0, 0, 0]
	c.field["lanes"] = ground_at(c.field, 1)

# The ground of round `n`: the pattern's row, with last round's broken ice under water.
static func ground_at(field: Dictionary, n: int) -> Array:
	var rows = field["rows"]
	var i = max(0, n - 1)
	if i >= rows.size():
		var loop = clampi(int(field.get("loop", 0)), 0, rows.size() - 1)
		i = loop + (i - loop) % (rows.size() - loop)
	var out = []
	for lane in range(LANES):
		var kind = KINDS.get(str(rows[i]).substr(lane, 1), "")
		if n > 1 and int(field["cracked"][lane]) == n - 1:
			kind = "flood"
		out.append(kind)
	return out

static func next_ground(c) -> Array:
	return ground_at(c.field, max(1, c.round_num) + 1)

static func round_start(c):
	var before = c.field["lanes"]
	var now = ground_at(c.field, c.round_num)
	c.field["lanes"] = now
	for lane in range(LANES):
		if now[lane] != before[lane] or (c.round_num == 1 and now[lane] != ""):
			c.fx.append({"t": "ground", "lane": lane, "kind": now[lane], "was": before[lane]})   # UI only
			c._log("The %s lane %s" % [PLACES[lane], {"": "is bare ground again", "fire": "catches fire", "ice": "freezes over", "flood": "floods"}[now[lane]]])

# The ground a unit fights on ("" outside a fight and on bare ground).
static func under(c, uid) -> String:
	for a in c.attacks:
		if a["attacker"] == uid or a["blocker"] == uid:
			return c.field["lanes"][int(a.get("lane", 0))]
	return ""

# How hard a strike of `power` lands on that ground.
static func strike(power: int, kind: String) -> int:
	if power <= 0:
		return power
	match kind:
		"fire":
			return power + (power + 1) / 2
		"ice":
			return (power + 1) / 2
	return power

# Puts attack entries in their lanes and in fighting order, left to right. An entry without a lane, or one too many
# for its lane, takes the first lane with room.
static func line_up(entries: Array) -> Array:
	var lanes = [[], [], []]
	var rest = []
	for e in entries:
		var lane = int(e.get("lane", -1))
		if lane >= 0 and lane < LANES and lanes[lane].size() < ROOM:
			lanes[lane].append(e)
		else:
			rest.append(e)
	for e in rest:
		var to = 0
		while to < LANES - 1 and lanes[to].size() >= ROOM:
			to += 1
		lanes[to].append(e)
	var out = []
	for lane in range(LANES):
		for e in lanes[lane]:
			e["lane"] = lane
			out.append(e)
	return out

# A pair has fought: fire burns whoever is still standing, ice breaks.
static func fought(c, a: Dictionary):
	var lane = int(a.get("lane", 0))
	match c.field["lanes"][lane]:
		"fire":
			for uid in [a["attacker"], a["blocker"]]:
				var u = c.find_unit(uid)
				if u != null and c.health_of(u) > 0 and not u["doomed"] and not u["spent"]:
					c.fx.append({"t": "ground_burn", "uid": uid, "lane": lane})   # UI only
					c.damage_unit(u, BURN, true)
		"ice":
			if int(c.field["cracked"][lane]) != c.round_num:
				c.field["cracked"][lane] = c.round_num
				c.fx.append({"t": "ground_crack", "lane": lane})   # UI only
				c._log("The ice in the %s lane breaks" % PLACES[lane])
