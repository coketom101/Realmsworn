extends RefCounted
# Realmsworn 2.0: the extra battle sound moments astralab gives a voice to (a unit buffed or weakened, a keyword
# gained, both sides of a fight struck, a unit left on 1 health, a big boost, a spell resolving, the attack token
# being used, a Nexus destroyed). Pure: it compares two BattleFx snapshots and names the sounds; main.gd plays them.
# The sounds themselves are made in code (Sound.MOMENT_NAMES).

const MAX_MOMENTS = 3   # at most this many extra sounds for one change, most telling first
const FLEX_AT = 3       # a single unit gaining this much Power or Health at once is a big boost
const OVERKILL_BY = 3   # a strike that leaves its target this far below 0 Health throws it off the table

# The extra sounds for the change from `before` to `after` (BattleFx.snapshot dictionaries).
# stack_before/stack_after: how many spells were waiting on the stack at each point. events: the new Combat.fx
# entries of the change (strikes carry the target's Health after the hit, so an overkill can be heard).
static func moments(before, after, stack_before = 0, stack_after = 0, events = []) -> Array:
	var out = []
	if before == null or after == null or before.is_empty() or after.is_empty():
		return out
	for e in events:
		if e is Dictionary and str(e.get("t", "")) == "strike" and e.has("dst") and int(e.get("hp", 0)) <= -OVERKILL_BY:
			out.append("overkill")
			break
	var bn = before.get("nexus", [0, 0])
	var an = after.get("nexus", [0, 0])
	for p in range(2):
		if int(bn[p]) > 0 and int(an[p]) <= 0:
			out.append("explode")
			break
	var hurt_sides = {}
	var sweat = false
	var flex = false
	var buff = false
	var debuff = false
	var keyword = false
	var bu = before.get("units", {})
	for uid in after.get("units", {}):
		var a = after["units"][uid]
		if not bu.has(uid):
			continue
		var b = bu[uid]
		if int(a["health"]) < int(b["health"]):
			hurt_sides[int(a["side"])] = true
			if int(a["health"]) == 1:
				sweat = true
		var dp = int(a["power"]) - int(b["power"])
		var dm = int(a["max"]) - int(b["max"])
		if dp >= FLEX_AT or dm >= FLEX_AT:
			flex = true
		elif dp > 0 or dm > 0:
			buff = true
		if dp < 0 or dm < 0:
			debuff = true
		for kw in a.get("kw", []):
			if not b.get("kw", []).has(kw):
				keyword = true
	if hurt_sides.size() == 2:
		out.append("clash")
	if sweat:
		out.append("sweat")
	if flex:
		out.append("flex")
	elif buff:
		out.append("buff")
	if debuff:
		out.append("debuff")
	if keyword:
		out.append("keyword")
	if stack_after < stack_before:
		out.append("resolve")
	var bt = before.get("token", [false, false])
	var at = after.get("token", [false, false])
	if int(before.get("round", 0)) == int(after.get("round", 0)):
		for p in range(2):
			if bt[p] and not at[p]:
				out.append("token")
				break
	return out.slice(0, MAX_MOMENTS)

# The first keyword a unit gained between two snapshots ("" for none), so the gain can sound like that keyword
# (main plays "kw:<id>", SoundMap gives every keyword its own sound).
static func gained_keyword(before, after) -> String:
	if before == null or after == null or before.is_empty() or after.is_empty():
		return ""
	var bu = before.get("units", {})
	for uid in after.get("units", {}):
		if not bu.has(uid):
			continue
		var had = bu[uid].get("kw", [])
		for kw in after["units"][uid].get("kw", []):
			if not had.has(kw):
				return str(kw)
	return ""
