extends RefCounted
# Team Ultimates (2026-12-25, Thomas): two of your champions stand together and both are charged: they combine for one
# huge move. Built on Ultimates (src/engine/heroics.gd):
#  - The champion that leads the battle charges its Ultimate as always. Every other champion in the deck is a possible
#    PARTNER with a charge of its own, filled the way its own playstyle likes, but only while it is on your board (what
#    it has stays when it leaves). It needs less than an Ultimate does.
#  - Lead on the board with its Ultimate ready, partner on the board and full: the action
#    {"type": "ultimate", "player": p, "with": <partner>} lets the pair's move go instead of the plain Ultimate. It
#    spends both charges, so it is the same once a battle (twice with Encore).
#  - The move: one of the 21 pairs of playstyles, a twist from each champion's region (both of one land: its twist and
#    the "kin" bonus) and what the run's Ultimate upgrades add. A named duo (content kind duos) gives it its own name.
# Data: assets/heroics/team_ultimates.json. Combat only knows what a side's config brings, "team": {"lead",
# "partners": {<champion kind>: {"name", "card", "need", "charge", "how", "move"}}}, so a saved battle replays as it
# was; no "team" (or no "ultimate"), no Team Ultimates.
# players[p].team = {"lead": <champion kind>, "partners": the same entries plus "points", "told": the pairs that were
# ready after the last move (so the table says it once)}.
const Heroics = preload("res://src/engine/heroics.gd")
const PATH = "res://assets/heroics/team_ultimates.json"

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {"moves": []}
	return _data

# ---------- the move of a pair ----------
# The move two playstyles make, {} when there is none (both orders are the same pair).
static func style_move(a: String, b: String) -> Dictionary:
	for m in data()["moves"]:
		if (m["styles"][0] == a and m["styles"][1] == b) or (m["styles"][0] == b and m["styles"][1] == a):
			return m
	return {}

static func move_by_id(id: String) -> Dictionary:
	for m in data()["moves"]:
		if m["id"] == id:
			return m
	return {}

# The Team Ultimate of two champions (entries of db.champions): {id, name, text, effects, guard}. `held`: the upgrades
# the lead's Ultimate has gathered in this run.
static func move_for(db, lead: Dictionary, partner: Dictionary, held := []) -> Dictionary:
	var base = style_move(Heroics.style_of(lead), Heroics.style_of(partner))
	if base.is_empty():
		return {}
	var twists = Heroics.data()["twists"]
	var here = str(lead.get("region", ""))
	var there = str(partner.get("region", ""))
	var first = twists.get(here, twists[""])
	var second = twists.get(there, twists[""])
	var extra = [first, data()["kin"] if first == second else second]
	var out = {"id": base["id"], "name": pair_name(db, lead, partner, base["name"]), "text": base["text"],
		"effects": base["effects"].duplicate(true), "guard": int(data().get("guard", 0))}
	var after = []
	for e in extra:
		out["text"] += " " + e["text"]
		after.append_array(e["effects"].duplicate(true))
	var learned = Heroics.grown({"text": "", "effects": [], "need": 100}, held)
	after.append_array(learned["effects"])
	out["guard"] += int(learned.get("guard", 0))
	if not learned.get("grown", []).is_empty():
		out["text"] += " Plus %s." % ", ".join(learned["grown"])
	# A Rally comes last, so nobody can answer between the move's parts.
	out["effects"] = out["effects"].filter(func(e): return e["op"] != "rally") + after + out["effects"].filter(func(e): return e["op"] == "rally")
	return out

# A named duo (content kind duos with its two champions) calls its move by its own name.
static func pair_name(db, lead: Dictionary, partner: Dictionary, plain: String) -> String:
	for id in db.duos:
		var two = db.duos[id].get("champions", [])
		if typeof(two) == TYPE_ARRAY and two.size() == 2 and two.has(lead.get("id", "")) and two.has(partner.get("id", "")) \
				and lead.get("id", "") != partner.get("id", ""):
			return str(db.duos[id]["name"])
	return plain

# ---------- what a side brings ----------
# The "team" of a battle set-up: every champion in the deck but the lead's own kind, {} when it is the only one.
# `sworn`: the second champion of a run with two (src/adventure/pair_run.gd), who needs less charge ("pair_need").
static func config(db, lead: Dictionary, deck: Array, held := [], sworn := "") -> Dictionary:
	var own = db.champion_kind(str(lead.get("card", "")))
	if own == "":
		return {}
	var partners = {}
	for id in deck:
		var kind = db.champion_kind(str(id))
		if kind == "" or kind == own or partners.has(kind):
			continue
		var entry = partner_entry(db, lead, str(id))
		var move = move_for(db, lead, entry, held)
		if move.is_empty():
			continue
		var style = Heroics.data()["cores"][Heroics.style_of(entry)]
		partners[kind] = {"name": str(entry["name"]).get_slice(",", 0), "card": entry["card"], "need": int(data().get("pair_need" if sworn != "" and entry["id"] == sworn else "need", 60)),
			"charge": Heroics.ultimate_for(entry)["charge"], "how": style["how"], "move": move}
	return {} if partners.is_empty() else {"lead": own, "partners": partners}

# Who a champion card belongs to, as an entry of db.champions. A champion that nobody plays by itself (a twin) fights
# like the lead it came with.
static func partner_entry(db, lead: Dictionary, card: String) -> Dictionary:
	var kind = db.champion_kind(card)
	for id in db.champions:
		if db.champion_kind(str(db.champions[id].get("card", ""))) == kind:
			return db.champions[id]
	var base = db.base_of(card)
	return {"id": "", "name": str(db.cards[base].get("name", "")), "card": base, "playstyle": Heroics.style_of(lead),
		"region": str(db.cards[base].get("region", lead.get("region", "")))}

# ---------- in a battle (called by Combat) ----------
static func setup(pl: Dictionary, side: Dictionary):
	var t = side.get("team", {})
	if not pl.has("ult") or typeof(t) != TYPE_DICTIONARY or t.get("partners", {}).is_empty():
		return
	pl["team"] = t.duplicate(true)
	pl["team"]["told"] = []
	for kind in pl["team"]["partners"]:
		pl["team"]["partners"][kind]["points"] = 0

# The unit of side p of a champion kind, null when it is not on the board.
static func on_board(c, p: int, kind: String) -> Variant:
	for u in c.players[p]["board"]:
		if c.is_champion(u) and not u.has("mask_of") and not u.has("reflector") and not u["doomed"] and c.db.champion_kind(u["card"]) == kind:
			return u
	return null

# An event of side p: points for each partner on the board. Nothing once the Ultimate is spent: there is nothing left
# to combine with.
static func charge(c, p: int, what: String, times := 1):
	var pl = c.players[p]
	if pl["ult"]["used"]:
		return
	for kind in pl["team"]["partners"]:
		var a = pl["team"]["partners"][kind]
		if int(a["points"]) >= int(a["need"]) or not a["charge"].has(what) or on_board(c, p, kind) == null:
			continue
		a["points"] = min(int(a["need"]), int(a["points"]) + int(a["charge"][what]) * times)
		if int(a["points"]) >= int(a["need"]):
			c.fx.append({"t": "partner_ready", "p": p, "card": a["card"], "name": a["name"]})
			c._log("P%d: %s is ready to team up" % [p, a["name"]])

# Every partner at full charge (the final round of a last stand).
static func fill(c, p: int):
	for kind in c.players[p].get("team", {}).get("partners", {}):
		var a = c.players[p]["team"]["partners"][kind]
		a["points"] = int(a["need"])

# The partners side p could let a Team Ultimate go with now, as far as charges and the board go (Combat.can_ultimate
# asks the rest).
static func ready(c, p: int) -> Array:
	var t = c.players[p].get("team", {})
	if t.is_empty() or not Heroics.ready(c, p) or on_board(c, p, t["lead"]) == null:
		return []
	return t["partners"].keys().filter(func(kind):
		var a = t["partners"][kind]
		return int(a["points"]) >= int(a["need"]) and on_board(c, p, kind) != null)

# After every move: a pair that has just become ready is called out.
static func tell(c, p: int):
	var t = c.players[p]["team"]
	var now = ready(c, p)
	for kind in now:
		if not t["told"].has(kind):
			c.fx.append({"t": "team_ready", "p": p, "with": t["partners"][kind]["card"], "name": t["partners"][kind]["move"]["name"],
				"pair": [on_board(c, p, t["lead"])["uid"], on_board(c, p, kind)["uid"]]})
	t["told"] = now

static func unleash(c, p: int, kind: String):
	var t = c.players[p]["team"]
	var a = t["partners"][kind]
	var pair = [on_board(c, p, t["lead"])["uid"], on_board(c, p, kind)["uid"]]
	a["points"] = 0
	c._count(p, "team_ultimates", 1)
	if c.tale != null:   # (for the run's story and the book of moves; no rule reads it)
		c.tale.teamed(c, p, a["move"], str(c.players[p]["ult"]["card"]), str(a["card"]))
	var move = a["move"].duplicate()
	move["with"] = a["card"]
	move["pair"] = pair
	Heroics.unleash(c, p, move)
